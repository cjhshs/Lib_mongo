/**
 * Chris Library - Voice/Video Call System
 * WebRTC signaling client + peer connection management.
 *
 * Lifecycle states:
 *   idle       - no call activity
 *   calling    - caller requesting a call / ringing the remote party
 *   ringing    - an incoming call is being offered (receiver side)
 *   connecting - media + WebRTC negotiation in progress
 *   connected  - media flowing; call is live
 *   ending     - local user initiated hang up
 *   ended      - call is over, cleanup pending/done
 */
var CallManager = (function() {
    var ws = null;
    var pc = null;
    var localStream = null;
    var remoteStream = null;
    var currentCall = null;
    var callTimer = null;
    var callSeconds = 0;
    var isMuted = false;
    var isCameraOff = false;
    var myUserId = '';
    var myUserType = '';
    var myUserName = '';
    var pingInterval = null;
    var callType = null;
    var callState = 'idle';
    var pendingCandidates = [];
    var wasEverConnected = false;
    var reconnectTimer = null;
    var mediaRequestPending = false;
    var mediaWaiters = [];
    var localTracksAttached = false;

    function escAttr(s) {
        return s ? String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;') : '';
    }

    var ICE_SERVERS = [
        { urls: 'stun:stun.l.google.com:19302' },
        { urls: 'stun:stun1.l.google.com:19302' },
        { urls: 'stun:stun2.l.google.com:19302' }
    ];

    var ST = {
        IDLE: 'idle',
        CALLING: 'calling',
        RINGING: 'ringing',
        CONNECTING: 'connecting',
        CONNECTED: 'connected',
        ENDING: 'ending',
        ENDED: 'ended'
    };

    var onStateChange = null;
    var onIncomingCall = null;
    var onCallEnded = null;

    function log() {
        var args = ['[Call]'].concat(Array.prototype.slice.call(arguments));
        console.log.apply(console, args);
    }

    function init(userId, userType, userName) {
        myUserId = userId;
        myUserType = userType || 'student';
        myUserName = userName || userId;
        log('Init:', userId, '(' + myUserType + ')');
        connectSignaling();
    }

    function contextPath() {
        if (window.contextPath) return window.contextPath;
        // Derive from the current URL so there is no hard-coded context path:
        // works for /Library (localhost or ngrok) and for root deployments.
        var segs = (window.location.pathname || '').split('/');
        var first = segs[1] || '';
        if (!first || first.indexOf('.') !== -1) return '';
        return '/' + first;
    }

    // ── Signaling / WebSocket ──────────────────────────

    function connectSignaling() {
        if (ws && (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)) return;

        var protocol = location.protocol === 'https:' ? 'wss:' : 'ws:';
        var url = protocol + '//' + location.host + contextPath() +
            '/ws/call/' + encodeURIComponent(myUserId) + '/' + encodeURIComponent(myUserType);

        log('Signaling URL:', url);
        var socket;
        try {
            socket = new WebSocket(url);
        } catch (err) {
            console.error('[Call] Could not open signaling socket:', err);
            scheduleReconnect();
            return;
        }
        ws = socket;

        socket.onopen = function() {
            if (ws !== socket) return;
            log('Signaling connected');
            startPing();
        };

        socket.onmessage = function(evt) {
            if (ws !== socket) return;
            var msg;
            try {
                msg = JSON.parse(evt.data);
            } catch (err) {
                console.error('[Call] Ignoring unparseable message:', evt.data);
                return;
            }
            if (msg.type === 'pong') return;
            log('Received:', msg.type);
            handleSignalingMessage(msg);
        };

        socket.onclose = function() {
            if (ws !== socket) return;
            ws = null;
            log('Signaling disconnected');
            stopPing();
            if (callState !== ST.IDLE) {
                log('Signaling closed during a call, cleaning up');
                cleanupCall();
            }
            scheduleReconnect();
        };

        socket.onerror = function() {
            if (ws !== socket) return;
            console.error('[Call] Signaling error');
        };
    }

    function scheduleReconnect() {
        if (reconnectTimer) return;
        reconnectTimer = setTimeout(function() {
            reconnectTimer = null;
            connectSignaling();
        }, 3000);
    }

    function startPing() {
        stopPing();
        pingInterval = setInterval(function() {
            if (ws && ws.readyState === WebSocket.OPEN) {
                try { ws.send(JSON.stringify({ type: 'ping' })); } catch (err) {}
            }
        }, 25000);
    }

    function stopPing() {
        if (pingInterval) {
            clearInterval(pingInterval);
            pingInterval = null;
        }
    }

    function safeSend(message) {
        if (ws && ws.readyState === WebSocket.OPEN) {
            try {
                ws.send(message);
                return true;
            } catch (err) {
                console.error('[Call] Failed to send message:', err);
            }
        }
        return false;
    }

    function handleSignalingMessage(msg) {
        switch (msg.type) {
            case 'call-incoming': handleIncomingCall(msg); break;
            case 'call-ringing': handleCallRinging(msg); break;
            case 'call-accepted': handleCallAccepted(msg); break;
            case 'call-declined': handleCallDeclined(msg); break;
            case 'call-ended': handleCallEnded(msg); break;
            case 'call-missed': handleCallMissed(msg); break;
            case 'call-busy': handleCallBusy(msg); break;
            case 'call-error': handleCallError(msg); break;
            case 'offer': handleOffer(msg); break;
            case 'answer': handleAnswer(msg); break;
            case 'ice-candidate': handleIceCandidate(msg); break;
            case 'presence': handlePresence(msg); break;
            default: log('Unknown message type:', msg.type);
        }
    }

    function getRemoteId() {
        if (!currentCall) return null;
        return currentCall.isCaller ? currentCall.receiverId : currentCall.callerId;
    }

    function isCallActive() {
        return callState === ST.CALLING || callState === ST.RINGING ||
            callState === ST.CONNECTING || callState === ST.CONNECTED;
    }

    // Ignore signaling events that belong to a different (previous) call so a
    // stale late message can never interfere with a newly started call.
    function belongsToCurrentCall(msg) {
        if (!msg || !currentCall) return false;
        if (msg.callId && currentCall.callId && msg.callId !== currentCall.callId) return false;
        return true;
    }

    // ── State machine ──────────────────────────────────

    function setState(state, text) {
        if (callState === ST.ENDED && state !== ST.IDLE) return;
        callState = state;
        if (text) {
            var el = document.getElementById('callState');
            if (el) el.textContent = text;
        }
        if (onStateChange) onStateChange(state.toUpperCase(), text || state.toUpperCase());
    }

    // ── Public API ─────────────────────────────────────

    function startCall(receiverId, receiverType, type, peerName) {
        if (callState !== ST.IDLE) {
            log('startCall ignored, state=' + callState);
            return;
        }
        if (!receiverId) {
            log('startCall ignored, no receiver');
            return;
        }
        if (!ws || ws.readyState !== WebSocket.OPEN) {
            log('WebSocket not connected, cannot start call');
            showCallError('Not connected to server. Please wait and try again.');
            return;
        }

        callType = type === 'video' ? 'video' : 'voice';
        currentCall = {
            callId: null,
            callerId: myUserId,
            callerType: myUserType,
            callerName: myUserName,
            receiverId: receiverId,
            receiverType: receiverType,
            peerName: peerName || receiverId,
            callType: callType,
            isCaller: true
        };
        setState(ST.CALLING, 'Calling...');
        showCallUI(callType, 'outgoing');

        log('[CALL DEBUG] Starting ' + callType + ' call to', receiverId);
        log('[CALL DEBUG] Sending CALL_REQUEST...');

        var msg = JSON.stringify({
            type: 'call-initiate',
            receiverId: receiverId,
            receiverType: receiverType,
            callType: callType,
            callerName: myUserName
        });
        if (!safeSend(msg)) {
            showCallError('Connection to the server was lost while starting the call. Please try again.');
            cleanupCall();
            return;
        }
        log('[CALL DEBUG] CALL_REQUEST sent to', receiverId);

        requestMedia(callType);
    }

    function acceptCall() {
        log('[CALL DEBUG] ACCEPT BUTTON CLICKED');
        if (!currentCall || callState !== ST.RINGING) {
            log('acceptCall ignored, state=' + callState);
            return;
        }
        log('[CALL DEBUG] Current incoming call:', currentCall.callId);
        log('[CALL DEBUG] Caller ID:', currentCall.callerId);
        log('[CALL DEBUG] Current user ID:', myUserId);
        log('[CALL DEBUG] Call type:', currentCall.callType);
        log('[CALL DEBUG] Accepting call...');

        var type = currentCall.callType;

        setState(ST.CONNECTING, 'Connecting...');
        hideIncomingCallUI();
        if (type === 'video') {
            showActiveCallUI();
        } else {
            showCallUI(type, 'active');
        }

        log('[CALL DEBUG] Sending CALL_ACCEPT...');
        var msg = JSON.stringify({ type: 'call-accept', callId: currentCall.callId });
        if (!safeSend(msg)) {
            showCallError('Connection to the server was lost while accepting the call.');
            cleanupCall();
            return;
        }
        log('[CALL DEBUG] CALL_ACCEPT sent');

        requestMedia(type);
    }

    function declineCall() {
        if (!currentCall || (callState !== ST.RINGING && callState !== ST.CONNECTING)) {
            log('declineCall ignored, state=' + callState);
            return;
        }
        log('Declining call', currentCall.callId);
        safeSend(JSON.stringify({ type: 'call-decline', callId: currentCall.callId }));
        cleanupCall();
    }

    function endCall() {
        if (callState === ST.IDLE || callState === ST.ENDING || callState === ST.ENDED) {
            log('endCall ignored, state=' + callState);
            return;
        }
        log('Ending call', currentCall ? currentCall.callId : null);
        setState(ST.ENDING, 'Ending...');

        if (currentCall) {
            safeSend(JSON.stringify({ type: 'call-end', callId: currentCall.callId }));
        }
        cleanupCall();
    }

    function toggleMute() {
        if (!localStream) return false;
        isMuted = !isMuted;
        try {
            localStream.getAudioTracks().forEach(function(track) { track.enabled = !isMuted; });
        } catch (e) {}
        log('Mute:', isMuted ? 'on' : 'off');
        return isMuted;
    }

    function toggleCamera() {
        if (!localStream) return false;
        isCameraOff = !isCameraOff;
        try {
            localStream.getVideoTracks().forEach(function(track) { track.enabled = !isCameraOff; });
        } catch (e) {}
        log('Camera:', isCameraOff ? 'off' : 'on');
        return isCameraOff;
    }

    function getOnlineUsers() {
        if (ws && ws.readyState === WebSocket.OPEN) {
            safeSend(JSON.stringify({ type: 'get-online' }));
        }
    }

    // ── Call signaling handlers ────────────────────────

    function handleIncomingCall(msg) {
        if (callState !== ST.IDLE || !msg.callId || !msg.callerId) {
            log('Incoming call ignored, state=' + callState);
            return;
        }
        log('Incoming ' + msg.callType + ' call from', msg.callerId);
        callType = msg.callType === 'video' ? 'video' : 'voice';
        currentCall = {
            callId: msg.callId,
            callerId: msg.callerId,
            callerType: msg.callerType,
            callerName: msg.callerName,
            callType: callType,
            receiverId: myUserId,
            receiverType: myUserType,
            isCaller: false
        };
        setState(ST.RINGING, 'Incoming call...');
        showIncomingCallUI(msg);
        playRingtone();
        if (onIncomingCall) onIncomingCall(currentCall);
    }

    function handleCallRinging(msg) {
        if (callState !== ST.CALLING || !currentCall || !belongsToCurrentCall(msg)) {
            log('call-ringing ignored, state=' + callState);
            return;
        }
        if (msg.callId) currentCall.callId = msg.callId;
        log('Remote is ringing, callId:', currentCall.callId);
        setState(ST.CALLING, 'Ringing...');
    }

    function handleCallAccepted(msg) {
        if (callState !== ST.CALLING || !currentCall || !belongsToCurrentCall(msg)) {
            log('call-accepted ignored, state=' + callState);
            return;
        }
        if (msg.callId) currentCall.callId = msg.callId;
        log('[CALL DEBUG] CALL_ACCEPT received');
        setState(ST.CONNECTING, 'Connecting...');
        createPeerConnection();
        waitForMedia(30000).then(function() {
            if (callState !== ST.CONNECTING || !currentCall || !belongsToCurrentCall(msg)) {
                log('Call changed while waiting for media (caller)');
                return;
            }
            attachMediaToPeerConnection();
            createOffer();
        });
    }

    function handleCallDeclined(msg) {
        if (callState !== ST.CALLING || !belongsToCurrentCall(msg)) return;
        log('Call declined');
        setState(ST.ENDED, 'Call declined');
        showCallStatus('Call declined');
        setTimeout(function() { if (callState === ST.ENDED) cleanupCall(); }, 1200);
    }

    function handleCallEnded(msg) {
        if (callState === ST.IDLE || !belongsToCurrentCall(msg)) return;
        log('Remote party ended the call');
        setState(ST.ENDED, 'Call ended');
        showCallStatus('Call ended');
        setTimeout(function() { if (callState === ST.ENDED) cleanupCall(); }, 800);
    }

    function handleCallMissed(msg) {
        if ((callState !== ST.CALLING && callState !== ST.RINGING) || !belongsToCurrentCall(msg)) return;
        log('Call missed');
        setState(ST.ENDED, 'Missed call');
        showCallStatus(msg.reason === 'User is offline' ? 'User is offline' : 'Call was not answered');
        setTimeout(function() { if (callState === ST.ENDED) cleanupCall(); }, 1200);
    }

    function handleCallBusy(msg) {
        if (callState !== ST.CALLING || !belongsToCurrentCall(msg)) return;
        log('User is busy');
        setState(ST.ENDED, 'User is busy');
        showCallStatus('User is already in a call');
        setTimeout(function() { if (callState === ST.ENDED) cleanupCall(); }, 1200);
    }

    function handleCallError(msg) {
        if (!isCallActive() || !belongsToCurrentCall(msg)) return;
        log('Call error:', msg.message);
        setState(ST.ENDED, msg.message || 'Call failed');
        showCallStatus(msg.message || 'Call failed');
        setTimeout(function() { if (callState === ST.ENDED) cleanupCall(); }, 1500);
    }

    // ── WebRTC ─────────────────────────────────────────

    function createPeerConnection() {
        log('[CALL DEBUG] Creating peer connection...');
        if (pc) {
            try { pc.close(); } catch (e) {}
            pc = null;
        }
        pc = new RTCPeerConnection({ iceServers: ICE_SERVERS });

        pc.onicecandidate = function(event) {
            if (!event.candidate) return;
            var targetId = getRemoteId();
            if (targetId && ws && ws.readyState === WebSocket.OPEN) {
                log('[CALL DEBUG] ICE candidate sent');
                safeSend(JSON.stringify({
                    type: 'ice-candidate',
                    callId: currentCall ? currentCall.callId : null,
                    targetId: targetId,
                    candidate: event.candidate.candidate,
                    sdpMid: event.candidate.sdpMid,
                    sdpMLineIndex: event.candidate.sdpMLineIndex
                }));
            }
        };

        pc.ontrack = function(event) {
            log('Remote track received');
            if (event.streams && event.streams[0]) {
                remoteStream = event.streams[0];
                showRemoteStream(event.streams[0]);
            }
        };

        pc.oniceconnectionstatechange = function() {
            var state = pc.iceConnectionState;
            log('ICE connection state:', state);
            if (state === 'connected' || state === 'completed') {
                wasEverConnected = true;
                setState(ST.CONNECTED, 'Connected');
                startCallTimer();
                hideIncomingCallUI();
                showConnectedUI();
            } else if (state === 'failed') {
                log('ICE connection failed');
                if (wasEverConnected) {
                    showCallStatus('Connection lost - reconnecting...');
                    try { if (pc && pc.restartIce) pc.restartIce(); } catch (e) {}
                } else {
                    setState(ST.CONNECTING, 'Connection failed - press End to retry');
                    showCallStatus('Connection failed - press End to hang up');
                    try { if (pc && pc.restartIce) pc.restartIce(); } catch (e) {}
                }
            } else if (state === 'disconnected') {
                log('ICE connection disconnected');
                if (wasEverConnected) {
                    showCallStatus('Connection lost - reconnecting...');
                    try { if (pc && pc.restartIce) pc.restartIce(); } catch (e) {}
                } else {
                    showCallStatus('Connection lost');
                }
            } else if (state === 'closed') {
                log('ICE connection closed');
            }
        };

        pc.onconnectionstatechange = function() {
            log('Peer connection state:', pc.connectionState, '| signalingState:', pc.signalingState);
        };

        localTracksAttached = false;
        attachMediaToPeerConnection();
        log('[CALL DEBUG] Peer connection created');
    }

    function createOffer() {
        if (!pc) return;
        var targetId = getRemoteId();
        log('[CALL DEBUG] Creating offer for', targetId);
        pc.createOffer()
            .then(function(offer) { return pc.setLocalDescription(offer); })
            .then(function() {
                safeSend(JSON.stringify({
                    type: 'offer',
                    callId: currentCall ? currentCall.callId : null,
                    targetId: targetId,
                    sdp: pc.localDescription.sdp
                }));
                log('[CALL DEBUG] OFFER sent to', targetId);
            })
            .catch(function(err) { console.error('[Call] Error creating offer:', err); });
    }

    function handleOffer(msg) {
        if (!currentCall || (callState !== ST.RINGING && callState !== ST.CONNECTING) || !belongsToCurrentCall(msg)) {
            log('Offer ignored, state=' + callState);
            return;
        }
        log('[CALL DEBUG] Received OFFER from', msg.senderId);
        if (!pc) {
            log('[CALL DEBUG] Creating peer connection...');
            createPeerConnection();
            log('[CALL DEBUG] Peer connection created');
        }

        var desc = new RTCSessionDescription({ type: 'offer', sdp: msg.sdp });
        pc.setRemoteDescription(desc)
            .then(function() {
                log('[CALL DEBUG] Remote description set (offer)');
                flushPendingCandidates();
                return waitForMedia(30000);
            })
            .then(function() {
                if (!pc || callState === ST.IDLE || !currentCall) return;
                log('[CALL DEBUG] Creating answer...');
                attachMediaToPeerConnection();
                return pc.createAnswer();
            })
            .then(function(answer) { return pc.setLocalDescription(answer); })
            .then(function() {
                log('[CALL DEBUG] Answer created');
                log('[CALL DEBUG] Answer sent');
                safeSend(JSON.stringify({
                    type: 'answer',
                    callId: currentCall ? currentCall.callId : null,
                    targetId: msg.senderId,
                    sdp: pc.localDescription.sdp
                }));
            })
            .catch(function(err) { console.error('[Call] Error handling offer:', err); });
    }

    function handleAnswer(msg) {
        if (!pc || !belongsToCurrentCall(msg)) {
            log('Answer ignored (no peer connection or stale call)');
            return;
        }
        log('[CALL DEBUG] Received ANSWER from', msg.senderId);
        var desc = new RTCSessionDescription({ type: 'answer', sdp: msg.sdp });
        pc.setRemoteDescription(desc)
            .then(function() {
                log('Remote description set (answer)');
                flushPendingCandidates();
            })
            .catch(function(err) { console.error('[Call] Error handling answer:', err); });
    }

    function handleIceCandidate(msg) {
        if (!msg.candidate) return;
        log('[CALL DEBUG] ICE candidate received');
        if (!isCallActive() || !belongsToCurrentCall(msg)) {
            log('ICE candidate ignored, state=' + callState);
            return;
        }
        if (!pc) {
            log('ICE candidate ignored (no peer connection yet)');
            return;
        }
        if (!pc.remoteDescription) {
            pendingCandidates.push(msg);
            log('Queued ICE candidate until remote description is set (' + pendingCandidates.length + ' queued)');
            return;
        }
        addIceCandidate(msg);
    }

    function addIceCandidate(msg) {
        try {
            var candidate = new RTCIceCandidate({
                candidate: msg.candidate,
                sdpMid: msg.sdpMid,
                sdpMLineIndex: msg.sdpMLineIndex
            });
            pc.addIceCandidate(candidate)
                .then(function() { log('ICE candidate added'); })
                .catch(function(err) { console.error('[Call] Error adding ICE candidate:', err); });
        } catch (err) {
            console.error('[Call] Error creating ICE candidate:', err);
        }
    }

    function flushPendingCandidates() {
        if (!pendingCandidates.length) return;
        var queued = pendingCandidates;
        pendingCandidates = [];
        queued.forEach(function(m) { addIceCandidate(m); });
        log('Flushed ' + queued.length + ' queued ICE candidate(s)');
    }

    // ── Media management ──────────────────────────────

    // Signaling-only mode skips camera/microphone so the full
    // CALL_REQUEST -> CALL_ACCEPT -> OFFER/ANSWER -> ICE -> CALL_ENDED
    // flow can be tested without media devices (or with two accounts on
    // the same machine). Enable via ?signaling-only=1 in the URL, or by
    // setting window.CALL_SIGNALING_ONLY / window.CALL_NO_MEDIA = true.
    function signalingOnly() {
        return (typeof window !== 'undefined' &&
            (window.CALL_SIGNALING_ONLY === true || window.CALL_SIGNALING_ONLY === 'true' ||
             window.CALL_NO_MEDIA === true || window.CALL_NO_MEDIA === 'true')) ||
            (typeof location !== 'undefined' && /(?:signaling-only|no-media)=1/.test(location.search || ''));
    }

    function requestMedia(type) {
        var callRef = currentCall;
        mediaRequestPending = true;
        log('[CALL DEBUG] Requesting media...');
        if (signalingOnly()) {
            log('[CALL DEBUG] Signaling-only mode, skipping media acquisition');
            mediaRequestPending = false;
            settleMedia(false, null);
            return;
        }
        if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
            console.error('[Call] getUserMedia is unavailable (camera/microphone require HTTPS).');
            mediaRequestPending = false;
            if (isCallActive() && currentCall && currentCall === callRef) {
                showCallError('Could not access your ' + (type === 'video' ? 'camera/microphone' : 'microphone') +
                    ' (getUserMedia unavailable - HTTPS required). Continuing the call without your media.');
            }
            settleMedia(false, null);
            return;
        }
        navigator.mediaDevices.getUserMedia({
                audio: { echoCancellation: true, noiseSuppression: true },
                video: type === 'video'
                    ? { width: { ideal: 1280, max: 1280 }, height: { ideal: 720, max: 720 }, frameRate: { ideal: 24, max: 30 } }
                    : false
            })
            .then(function(stream) {
                mediaRequestPending = false;
                if (!currentCall || currentCall !== callRef || !isCallActive()) {
                    log('[Call] Media acquired after call changed, discarding');
                    stream.getTracks().forEach(function(t) { try { t.stop(); } catch (e) {} });
                    settleMedia(false, null);
                    return;
                }
                log('[CALL DEBUG] getUserMedia succeeded');
                localStream = stream;
                if (type === 'video') showLocalVideo(stream);
                attachMediaToPeerConnection();
                settleMedia(true, stream);
            })
            .catch(function(err) {
                mediaRequestPending = false;
                var errName = (err && err.name) || 'unknown';
                var errMsg = (err && err.message) || String(err);
                console.error('[Call] getUserMedia error:', err);
                log('[CALL DEBUG] getUserMedia FAILED: name=' + errName + ', message=' + errMsg);
                localStream = null;
                if (isCallActive() && currentCall && currentCall === callRef) {
                    showCallError('Could not access your ' + (type === 'video' ? 'camera/microphone' : 'microphone') +
                        ' (' + errName + '). Continuing the call without your media.');
                }
                settleMedia(false, null);
            });
    }

    function settleMedia(success, value) {
        log('[CALL DEBUG] Media settled:', success ? 'available' : 'unavailable');
        mediaRequestPending = false;
        var waiters = mediaWaiters;
        mediaWaiters = [];
        waiters.forEach(function(waiter) {
            try { waiter(success, value); } catch (e) {}
        });
    }

    function waitForMedia(timeoutMs) {
        timeoutMs = timeoutMs || 30000;
        return new Promise(function(resolve) {
            if (!mediaRequestPending) {
                resolve(localStream);
                return;
            }
            var settled = false;
            function onMedia() {
                if (settled) return;
                settled = true;
                clearTimeout(timer);
                resolve(localStream);
            }
            var timer = setTimeout(function() {
                if (settled) return;
                settled = true;
                var i = mediaWaiters.indexOf(onMedia);
                if (i >= 0) mediaWaiters.splice(i, 1);
                log('[CALL DEBUG] Media wait timed out (' + timeoutMs + 'ms), continuing without media');
                resolve(localStream);
            }, timeoutMs);
            mediaWaiters.push(onMedia);
        });
    }

    function attachMediaToPeerConnection() {
        if (!pc || !localStream || localTracksAttached) return;
        log('[CALL DEBUG] Attaching local media to peer connection');
        localStream.getTracks().forEach(function(track) {
            try { pc.addTrack(track, localStream); } catch (e) { console.error('[Call] Error adding track:', e); }
        });
        localTracksAttached = true;
    }

    function handlePresence(msg) {
        if (typeof window.updateOnlineStatus === 'function') {
            window.updateOnlineStatus(msg);
        }
    }

    // ── UI Helpers ─────────────────────────────────────

    function showConnectedUI() {
        if (callType === 'video') {
            hideCallUI();
            showActiveCallUI();
        } else {
            hideActiveCallUI();
            showCallUI(callType, 'active');
        }
    }

    function showCallUI(type, direction) {
        var el = document.getElementById('callOverlay');
        if (el) el.style.display = 'flex';
        var peer = (currentCall && (currentCall.peerName || currentCall.callerName)) || '...';
        var nameEl = document.getElementById('callName');
        if (nameEl) nameEl.textContent = peer;
        var avatarEl = document.getElementById('callAvatar');
        if (avatarEl) avatarEl.textContent = (peer.charAt(0) || '?').toUpperCase();
        var cameraWrap = document.getElementById('cameraToggleWrap');
        if (cameraWrap) {
            cameraWrap.style.display = type === 'video' ? 'flex' : 'none';
        }
    }

    function hideCallUI() {
        var el = document.getElementById('callOverlay');
        if (el) el.style.display = 'none';
    }

    function showIncomingCallUI(msg) {
        var el = document.getElementById('incomingCallOverlay');
        if (el) {
            el.style.display = 'flex';
            var peer = msg.callerName || msg.callerId || '...';
            var nameEl = el.querySelector('.caller-name');
            if (nameEl) nameEl.textContent = peer;
            var avatarEl = document.getElementById('incomingAvatar');
            if (avatarEl) {
                if (msg.callerAvatar) {
                    avatarEl.innerHTML = '<img src="' + escAttr(msg.callerAvatar) + '" alt="" class="incoming-avatar-img" onerror="this.parentNode.textContent=\'' + (peer.charAt(0) || '?').toUpperCase() + '\';" />';
                } else {
                    avatarEl.textContent = (peer.charAt(0) || '?').toUpperCase();
                }
            }
            var typeEl = el.querySelector('.call-type-label');
            if (typeEl) typeEl.textContent = msg.callType === 'video' ? 'Video Call' : 'Voice Call';
        }
    }

    function hideIncomingCallUI() {
        var el = document.getElementById('incomingCallOverlay');
        if (el) el.style.display = 'none';
    }

    function showActiveCallUI() {
        var el = document.getElementById('activeCallOverlay');
        if (el) el.style.display = 'flex';
    }

    function hideActiveCallUI() {
        var el = document.getElementById('activeCallOverlay');
        if (el) el.style.display = 'none';
    }

    function showCallStatus(text) {
        var el = document.getElementById('callStatusText');
        if (el) el.textContent = text;
        log('Status:', text);
    }

    function showCallError(text) {
        console.error('[Call]', text);
        alert(text);
    }

    function showLocalVideo(stream) {
        var el = document.getElementById('localVideo');
        if (el) {
            el.srcObject = stream;
            el.style.display = 'block';
        }
    }

    function showRemoteStream(stream) {
        var el = document.getElementById('remoteVideo');
        if (el) {
            el.srcObject = stream;
            el.style.display = 'block';
        }
    }

    function startCallTimer() {
        stopCallTimer();
        callSeconds = 0;
        callTimer = setInterval(function() {
            callSeconds++;
            var m = Math.floor(callSeconds / 60);
            var s = callSeconds % 60;
            var time = (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
            var el1 = document.getElementById('callDuration');
            if (el1) el1.textContent = time;
            var el2 = document.getElementById('videoCallDuration');
            if (el2) el2.textContent = time;
        }, 1000);
    }

    function stopCallTimer() {
        if (callTimer) {
            clearInterval(callTimer);
            callTimer = null;
        }
    }

    function playRingtone() {
        // Optional: play a ringtone sound
    }

    function clearVideos() {
        ['localVideo', 'remoteVideo'].forEach(function(id) {
            var el = document.getElementById(id);
            if (el) {
                el.srcObject = null;
                el.style.display = 'none';
            }
        });
    }

    function resetButtonIcons() {
        var icons = document.querySelectorAll('#btnMute i, #btnMuteV i');
        icons.forEach(function(icon) { icon.className = 'bi bi-mic'; });
        var camIcons = document.querySelectorAll('#btnCamera i, #btnCameraV i');
        camIcons.forEach(function(icon) { icon.className = 'bi bi-camera-video'; });
        var btns = document.querySelectorAll('.call-btn-mute, .call-btn-camera');
        btns.forEach(function(btn) { btn.classList.remove('active'); });
    }

    function cleanupCall() {
        log('Cleaning up call');
        stopCallTimer();

        if (pc) {
            try {
                pc.onicecandidate = null;
                pc.ontrack = null;
                pc.oniceconnectionstatechange = null;
                pc.onconnectionstatechange = null;
                pc.close();
            } catch (e) {}
            pc = null;
        }

        if (localStream) {
            localStream.getTracks().forEach(function(t) { try { t.stop(); } catch (e) {} });
            localStream = null;
        }
        if (remoteStream) {
            remoteStream.getTracks().forEach(function(t) { try { t.stop(); } catch (e) {} });
            remoteStream = null;
        }

        isMuted = false;
        isCameraOff = false;
        callSeconds = 0;
        callType = null;
        currentCall = null;
        pendingCandidates = [];
        wasEverConnected = false;
        mediaRequestPending = false;
        mediaWaiters = [];
        localTracksAttached = false;

        ['callOverlay', 'incomingCallOverlay', 'activeCallOverlay'].forEach(function(id) {
            var el = document.getElementById(id);
            if (el) el.style.display = 'none';
        });
        clearVideos();
        resetButtonIcons();

        if (onCallEnded) onCallEnded();
        callState = ST.IDLE;
        log('Cleanup complete, state=idle');
    }

    return {
        init: init,
        startCall: startCall,
        acceptCall: acceptCall,
        declineCall: declineCall,
        endCall: endCall,
        toggleMute: toggleMute,
        toggleCamera: toggleCamera,
        onStateChange: function(fn) { onStateChange = fn; },
        onIncomingCall: function(fn) { onIncomingCall = fn; },
        onCallEnded: function(fn) { onCallEnded = fn; },
        getCurrentCall: function() { return currentCall; },
        getCallState: function() { return callState; }
    };
})();