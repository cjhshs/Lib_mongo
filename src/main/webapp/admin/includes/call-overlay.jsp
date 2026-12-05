<%@ page contentType="text/html;charset=UTF-8" %>
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/call.css?v=20261001-1" />

<!-- ═══ Incoming Call Overlay ═══ -->
<div id="incomingCallOverlay" class="call-overlay" style="display:none;">
    <div class="incoming-call-card">
        <div class="incoming-call-avatar" id="incomingAvatar">?</div>
        <div class="caller-name" id="incomingCallerName">...</div>
        <div class="call-type-label" id="incomingCallType">Voice Call</div>
        <div class="incoming-call-actions">
            <div>
                <button class="call-btn call-btn-decline" onclick="CallManager.declineCall()" title="Decline">
                    <i class="bi bi-phone-flip"></i>
                </button>
                <div class="call-btn-label">Decline</div>
            </div>
            <div>
                <button class="call-btn call-btn-accept" onclick="CallManager.acceptCall()" title="Accept">
                    <i class="bi bi-phone"></i>
                </button>
                <div class="call-btn-label">Accept</div>
            </div>
        </div>
    </div>
</div>

<!-- ═══ Active Call Overlay (Voice) ═══ -->
<div id="callOverlay" class="call-overlay" style="display:none;">
    <div class="call-screen" id="voiceCallScreen">
        <div class="incoming-call-avatar" id="callAvatar" style="width:72px;height:72px;font-size:1.8rem;">?</div>
        <div class="caller-name" id="callName">...</div>
        <div id="callState">Connecting...</div>
        <div id="callDuration">00:00</div>
        <div id="callStatusText" style="color:#ff9800;margin-bottom:16px;min-height:20px;"></div>
        <div class="call-controls">
            <div class="call-controls-item">
                <button class="call-btn call-btn-mute" id="btnMute" onclick="toggleMute()" title="Mute">
                    <i class="bi bi-mic"></i>
                </button>
                <div class="call-btn-label">Mute</div>
            </div>
            <div class="call-controls-item">
                <button class="call-btn call-btn-end" onclick="CallManager.endCall()" title="End Call">
                    <i class="bi bi-telephone-x"></i>
                </button>
                <div class="call-btn-label">End</div>
            </div>
            <div class="call-controls-item" id="cameraToggleWrap" style="display:none;">
                <button class="call-btn call-btn-camera" id="btnCamera" onclick="toggleCamera()" title="Camera">
                    <i class="bi bi-camera-video"></i>
                </button>
                <div class="call-btn-label">Camera</div>
            </div>
        </div>
    </div>
</div>

<!-- ═══ Video Call Overlay ═══ -->
<div id="activeCallOverlay" class="call-overlay" style="display:none;background:#000;">
    <div class="video-container">
        <video id="remoteVideo" autoplay playsinline style="display:none;"></video>
        <video id="localVideo" autoplay playsinline muted class="local-video" style="display:none;"></video>
    </div>
    <div style="position:absolute;bottom:24px;left:0;right:0;display:flex;flex-direction:column;align-items:center;">
        <div id="videoCallDuration" style="color:#fff;font-size:1.1rem;margin-bottom:12px;font-variant-numeric:tabular-nums;">00:00</div>
        <div class="call-controls">
            <div class="call-controls-item">
                <button class="call-btn call-btn-mute" id="btnMuteV" onclick="toggleMute()" title="Mute">
                    <i class="bi bi-mic"></i>
                </button>
                <div class="call-btn-label" style="color:#ccc;">Mute</div>
            </div>
            <div class="call-controls-item">
                <button class="call-btn call-btn-end" onclick="CallManager.endCall()" title="End Call">
                    <i class="bi bi-telephone-x"></i>
                </button>
                <div class="call-btn-label" style="color:#ccc;">End</div>
            </div>
            <div class="call-controls-item">
                <button class="call-btn call-btn-camera" id="btnCameraV" onclick="toggleCamera()" title="Camera">
                    <i class="bi bi-camera-video"></i>
                </button>
                <div class="call-btn-label" style="color:#ccc;">Camera</div>
            </div>
            <div class="call-controls-item" id="fullscreenToggleWrap">
                <button class="call-btn call-btn-fullscreen" id="btnFullscreen" onclick="toggleFullscreen()" title="Fullscreen">
                    <i class="bi bi-arrows-fullscreen"></i>
                </button>
                <div class="call-btn-label" style="color:#ccc;">Fullscreen</div>
            </div>
        </div>
    </div>
</div>

<script src="${pageContext.request.contextPath}/assets/js/call.js?v=20261001-1"></script>
<script>
    window.contextPath = '<%= request.getContextPath() %>';

    function toggleMute() {
        var muted = CallManager.toggleMute();
        var icons = document.querySelectorAll('#btnMute i, #btnMuteV i');
        icons.forEach(function(icon) {
            icon.className = muted ? 'bi bi-mic-mute' : 'bi bi-mic';
        });
        var btns = document.querySelectorAll('#btnMute, #btnMuteV');
        btns.forEach(function(btn) {
            btn.classList.toggle('active', muted);
        });
    }

    function toggleCamera() {
        var off = CallManager.toggleCamera();
        var icons = document.querySelectorAll('#btnCamera i, #btnCameraV i');
        icons.forEach(function(icon) {
            icon.className = off ? 'bi bi-camera-video-off' : 'bi bi-camera-video';
        });
        var btns = document.querySelectorAll('#btnCamera, #btnCameraV');
        btns.forEach(function(btn) {
            btn.classList.toggle('active', off);
        });
    }

    function toggleFullscreen() {
        var el = document.getElementById('activeCallOverlay');
        if (!el) return;
        if (document.fullscreenElement) {
            if (document.exitFullscreen) document.exitFullscreen();
        } else if (el.requestFullscreen) {
            el.requestFullscreen();
        } else if (el.webkitRequestFullscreen) {
            el.webkitRequestFullscreen();
        }
    }

    function updateFullscreenIcon() {
        var active = !!(document.fullscreenElement || document.webkitFullscreenElement);
        document.querySelectorAll('#btnFullscreen i').forEach(function(icon) {
            icon.className = active ? 'bi bi-fullscreen-exit' : 'bi bi-arrows-fullscreen';
        });
        var label = document.querySelector('#fullscreenToggleWrap .call-btn-label');
        if (label) label.textContent = active ? 'Exit Fullscreen' : 'Fullscreen';
    }
    document.addEventListener('fullscreenchange', updateFullscreenIcon);
    document.addEventListener('webkitfullscreenchange', updateFullscreenIcon);

    function initiateCall(receiverId, receiverType, callType, peerName) {
        CallManager.startCall(receiverId, receiverType, callType, peerName);
    }

    CallManager.onCallEnded(function() {
        if (document.fullscreenElement || document.webkitFullscreenElement) {
            try { if (document.exitFullscreen) document.exitFullscreen(); else if (document.webkitExitFullscreen) document.webkitExitFullscreen(); } catch (e) {}
        }
        var icons = document.querySelectorAll('#btnMute i, #btnMuteV i');
        icons.forEach(function(icon) { icon.className = 'bi bi-mic'; });
        var camIcons = document.querySelectorAll('#btnCamera i, #btnCameraV i');
        camIcons.forEach(function(icon) { icon.className = 'bi bi-camera-video'; });
        var btns = document.querySelectorAll('.call-btn-mute, .call-btn-camera');
        btns.forEach(function(btn) { btn.classList.remove('active'); });
    });
</script>
