<%@ page import="com.library.service.ChatService, com.library.db.dbConnect, org.bson.Document, com.mongodb.client.MongoDatabase" %>
<%
    if (session.getAttribute("alogin") == null) {
        response.sendRedirect("../index.jsp");
        return;
    }
    String adminUsername = (String) session.getAttribute("alogin");
    MongoDatabase db = com.library.db.dbConnect.getDatabase();
    Document adminDoc = db.getCollection("admin").find(new Document("username", adminUsername)).first();
    String adminName = adminDoc != null && adminDoc.getString("fullName") != null ? adminDoc.getString("fullName") : adminUsername;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Admin Chat</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
    <style>
        .chat-container { display:flex; height:calc(100vh - 180px); min-height:400px; border:1px solid var(--cl-border); border-radius:0.75rem; overflow:hidden; background:#fff; }
        .chat-sidebar { width:300px; border-right:1px solid var(--cl-border); display:flex; flex-direction:column; flex-shrink:0; }
        .chat-sidebar-header { padding:1rem; border-bottom:1px solid var(--cl-border); display:flex; justify-content:space-between; align-items:center; }
        .chat-list { flex:1; overflow-y:auto; }
        .chat-list-item { padding:0.75rem 1rem; cursor:pointer; border-bottom:1px solid #f1f5f9; transition:background 0.15s; display:flex; align-items:center; gap:0.75rem; }
        .chat-list-item:hover, .chat-list-item.active { background:var(--cl-primary-soft); }
        .chat-list-item .avatar { width:36px; height:36px; border-radius:50%; background:var(--cl-primary); color:#fff; display:flex; align-items:center; justify-content:center; font-weight:600; font-size:0.85rem; flex-shrink:0; }
        .chat-list-item .info { flex:1; min-width:0; }
        .chat-list-item .name { font-weight:600; font-size:0.9rem; color:var(--cl-ink); }
        .chat-list-item .preview { font-size:0.8rem; color:var(--cl-muted); white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
        .chat-list-item .time { font-size:0.7rem; color:var(--cl-muted); white-space:nowrap; }
        .online-dot { width:8px; height:8px; border-radius:50%; background:#22c55e; display:inline-block; margin-left:4px; }
        .offline-dot { width:8px; height:8px; border-radius:50%; background:#94a3b8; display:inline-block; margin-left:4px; }
        .unread-badge { background:var(--cl-primary); color:#fff; border-radius:50rem; font-size:0.65rem; padding:0.15em 0.45em; font-weight:600; }
        .chat-main { flex:1; display:flex; flex-direction:column; min-width:0; }
        #chatWindow { min-height:0; }
        .chat-header { padding:0.75rem 1rem; border-bottom:1px solid var(--cl-border); display:flex; align-items:center; gap:0.75rem; }
        .chat-header .partner-info { flex:1; min-width:0; }
        .chat-header .partner-info strong { display:block; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; }
        .chat-header .partner-info .small { overflow:hidden; text-overflow:ellipsis; white-space:nowrap; }
        .chat-list-item .name { overflow:hidden; text-overflow:ellipsis; white-space:nowrap; }
        .chat-messages { flex:1; overflow-y:auto; min-height:0; padding:1rem; display:flex; flex-direction:column; gap:0.5rem; }
        .chat-bubble { max-width:70%; padding:0.6rem 1rem; border-radius:1rem; font-size:0.9rem; line-height:1.4; word-wrap:break-word; }
        .chat-bubble.sent { align-self:flex-end; background:var(--cl-primary); color:#fff; border-bottom-right-radius:0.25rem; }
        .chat-bubble.received { align-self:flex-start; background:#f1f5f9; color:var(--cl-ink); border-bottom-left-radius:0.25rem; }
        .chat-bubble .time { font-size:0.65rem; opacity:0.7; margin-top:0.25rem; text-align:right; }
        .chat-input { padding:0.75rem 1rem; border-top:1px solid var(--cl-border); display:flex; gap:0.5rem; }
        .chat-input input { flex:1; border:1px solid var(--cl-border); border-radius:0.5rem; padding:0.5rem 0.75rem; font-size:0.9rem; outline:none; }
        .chat-input input:focus { border-color:var(--cl-primary); }
        .chat-input button { background:var(--cl-primary); color:#fff; border:none; border-radius:0.5rem; padding:0.5rem 1rem; cursor:pointer; }
        .chat-input button:hover { background:var(--cl-primary-hover); }
        .typing-indicator { font-size:0.8rem; color:var(--cl-muted); font-style:italic; padding:0 1rem 0.5rem; }
        .new-msg-btn { position:sticky; bottom:0.5rem; align-self:center; background:#fff; border:1px solid var(--cl-primary); color:var(--cl-primary); border-radius:50rem; font-size:0.8rem; padding:0.35rem 0.9rem; box-shadow:0 4px 12px rgba(15,23,42,0.12); z-index:5; cursor:pointer; }
        .new-msg-btn:hover { background:var(--cl-primary); color:#fff; }
        .no-chat-selected { flex:1; display:flex; align-items:center; justify-content:center; color:var(--cl-muted); flex-direction:column; gap:0.5rem; }
        .member-search { padding:0.5rem 1rem; border-bottom:1px solid var(--cl-border); }
        .member-search input { width:100%; border:1px solid var(--cl-border); border-radius:0.5rem; padding:0.4rem 0.75rem; font-size:0.85rem; outline:none; }
        @media (max-width:768px) {
            .chat-sidebar { width:100%; }
            .chat-main { display:none; }
            .chat-main.mobile-show { display:flex; position:fixed; inset:0; z-index:1050; background:#fff; }
            .chat-container { height:calc(100vh - 120px); }
            .chat-bubble { max-width:86%; }
            .chat-input input { min-width:0; }
            .chat-input button { padding:0.5rem 0.75rem; }
        }
        @media (max-width:420px) {
            .chat-bubble { max-width:92%; }
            .chat-input { padding:0.6rem 0.6rem; }
            .chat-list-item { padding:0.6rem 0.75rem; }
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-3"><i class="bi bi-chat-dots me-2"></i>Chat</h4>
            <div class="chat-container">
                <div class="chat-sidebar">
                    <div class="chat-sidebar-header">
                        <strong>Conversations</strong>
                        <button class="btn btn-sm btn-outline-primary" onclick="showNewChat()" title="New Chat"><i class="bi bi-plus-lg"></i></button>
                    </div>
                    <div class="member-search" id="memberSearchPanel" style="display:none;">
                        <input type="text" id="memberSearchInput" placeholder="Search members..." oninput="filterMembers()" />
                    </div>
                    <div id="newChatPanel" style="display:none;">
                        <div class="chat-list" id="memberList" style="max-height:250px; overflow-y:auto;"></div>
                    </div>
                    <div class="chat-list" id="conversationList"></div>
                </div>
                <div class="chat-main" id="chatMain">
                    <div class="no-chat-selected" id="noChatPlaceholder">
                        <i class="bi bi-chat-dots" style="font-size:3rem;"></i>
                        <p>Select a conversation or start a new chat</p>
                    </div>
                    <div id="chatWindow" style="display:none; flex:1; flex-direction:column;">
                        <div class="chat-header">
                            <button class="btn btn-sm d-md-none" onclick="closeMobileChat()"><i class="bi bi-arrow-left"></i></button>
                            <div class="partner-info">
                                <strong id="chatPartnerName"></strong>
                                <div id="chatPartnerStatus" class="small text-muted"></div>
                            </div>
                            <div id="chatCallButtons" style="display:none; gap:6px;">
                                <button class="btn-call btn-call-voice" onclick="startCallFromChat('voice')" title="Voice Call">
                                    <i class="bi bi-telephone"></i>
                                </button>
                                <button class="btn-call btn-call-video" onclick="startCallFromChat('video')" title="Video Call">
                                    <i class="bi bi-camera-video"></i>
                                </button>
                            </div>
                        </div>
                        <div class="chat-messages" id="chatMessages">
                            <button id="newMsgBtn" type="button" class="new-msg-btn" style="display:none;" onclick="scrollToBottom();hideNewMsgBtn();">
                                <i class="bi bi-arrow-down me-1"></i>New message
                            </button>
                        </div>
                        <div class="typing-indicator" id="typingIndicator" style="display:none;"></div>
                        <div class="chat-input">
                            <input type="text" id="chatInput" placeholder="Type a message..." onkeydown="if(event.key==='Enter')sendMessage()" />
                            <button onclick="sendMessage()"><i class="bi bi-send"></i></button>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        var currentUserId = '<%= adminUsername %>';
        var currentUserType = 'admin';
        var currentUserName = '<%= adminName %>';
        var currentConvId = null;
        var currentChatOtherId = '';
        var currentChatOtherType = '';
        var onlineUsers = new Set();
        var typingTimeout = null;
        var autoOpenedLatest = false;
        var convReloadTimer = null;
        var renderedMsgIds = {};

        $(function() { connectWebSocket(); loadConversations(); });

        function connectWebSocket() {
            if (typeof LibraryChatSocket === 'undefined' || !LibraryChatSocket) return;
            registerSocketHandler();
            LibraryChatSocket.whenReady(function() {
                loadOnlineUsers();
                loadConversations();
                syncOpenConversationMessages();
            });
        }

        function registerSocketHandler() {
            var handler = null;
            registerSocketHandler = function() {
                if (!handler) {
                    handler = function(msg, raw) {
                        if (!msg || msg.type === 'pong') return;
                        if (msg.type === 'message') handleIncomingMessage(msg);
                        else if (msg.type === 'typing') showTyping(msg);
                        else if (msg.type === 'status') updateOnlineStatus(msg);
                        else if (msg.type === 'read') handleReadReceipt(msg);
                    };
                    LibraryChatSocket.onMessage(handler);
                }
            };
            registerSocketHandler();
        }

        function sendWs(obj) {
            return LibraryChatSocket.send(obj);
        }

        function handleIncomingMessage(msg) {
            console.debug('[CHAT DEBUG] Incoming message from ' + msg.senderId + ' for conv ' + msg.conversationId + ' | current conv ' + currentConvId);
            var isCurrent = !!currentConvId && msg.conversationId === currentConvId;
            if (isCurrent && !isRendered(msg.id)) {
                var isMine = msg.senderId === currentUserId;
                console.debug('[CHAT DEBUG] Rendering incoming message (isMine=' + isMine + ')');
                appendBubble(msg, isMine);
                if (isMine || wasNearBottom()) {
                    scrollToBottom();
                    hideNewMsgBtn();
                } else {
                    showNewMsgBtn();
                }
                if (!isMine) {
                    sendWs({type:'read', conversationId: currentConvId});
                }
            }
            scheduleConversationsReload();
            refreshChatBadge();
        }

        function scheduleConversationsReload() {
            if (convReloadTimer) clearTimeout(convReloadTimer);
            convReloadTimer = setTimeout(function() { loadConversations(); }, 300);
        }

        function refreshChatBadge() {
            $.get('../chat/count', function(resp) {
                document.querySelectorAll('.badge.bg-success').forEach(function(badge) {
                    if (resp.count > 0) {
                        badge.textContent = resp.count > 99 ? '99+' : resp.count;
                        badge.style.display = '';
                    } else {
                        badge.style.display = 'none';
                    }
                });
            }, 'json');
        }

        function syncOpenConversationMessages() {
            if (!currentConvId) return;
            $.get('../chat/messages', {conversationId: currentConvId}, function(msgs) {
                var el = document.getElementById('chatMessages');
                if (!el) return;
                var near = wasNearBottom();
                var rendered = 0;
                msgs.forEach(function(m) {
                    if (!isRendered(m.id)) {
                        appendBubble(m, m.senderId === currentUserId);
                        rendered++;
                    }
                });
                if (rendered > 0) {
                    if (near) { scrollToBottom(); hideNewMsgBtn(); }
                    else { showNewMsgBtn(); }
                }
            }, 'json');
        }

        function wasNearBottom() {
            var el = document.getElementById('chatMessages');
            if (!el) return true;
            return el.scrollHeight - el.scrollTop - el.clientHeight < 80;
        }

        function showNewMsgBtn() {
            var btn = document.getElementById('newMsgBtn');
            if (btn) btn.style.display = 'flex';
        }

        function hideNewMsgBtn() {
            var btn = document.getElementById('newMsgBtn');
            if (btn) btn.style.display = 'none';
        }

        function markRendered(id) { if (id) renderedMsgIds[id] = true; }
        function isRendered(id) { return !!id && !!renderedMsgIds[id]; }

        function showTyping(data) {
            if (data.conversationId === currentConvId && data.userId !== currentUserId) {
                var el = document.getElementById('typingIndicator');
                el.style.display = '';
                el.textContent = data.userName + ' is typing...';
                clearTimeout(typingTimeout);
                typingTimeout = setTimeout(function() { el.style.display = 'none'; }, 2000);
            }
        }

        function updateOnlineStatus(data) {
            if (data.online) onlineUsers.add(data.userId); else onlineUsers.delete(data.userId);
            var dot = document.getElementById('status-' + data.userId);
            if (dot) { dot.className = data.online ? 'online-dot' : 'offline-dot'; }
            if (data.userId === currentChatOtherId) {
                document.getElementById('chatPartnerStatus').innerHTML = data.online ?
                    '<span class="text-success">Online</span>' : '<span class="text-muted">Offline</span>';
            }
        }

        function loadOnlineUsers() {
            $.get('../chat/online', function(ids) {
                ids.forEach(function(uid) { onlineUsers.add(String(uid)); });
                loadConversations();
            }, 'json');
        }

        function handleReadReceipt(data) {
            if (data.conversationId === currentConvId) {
                document.querySelectorAll('.chat-bubble.sent .read-mark').forEach(function(el) { el.textContent = 'Read'; });
            }
        }

        function loadConversations() {
            $.get('../chat/conversations', function(convs) {
                var html = '';
                convs.forEach(function(c) {
                    var initials = c.otherName ? c.otherName.charAt(0).toUpperCase() : '?';
                    var activeClass = c.id === currentConvId ? ' active' : '';
                    html += '<div class="chat-list-item' + activeClass + '" onclick="openConversation(\'' + c.id + '\',\'' +
                        esc(c.otherId) + '\',\'' + esc(c.otherName) + '\',\'' + esc(c.otherType) + '\')">' +
                        '<div class="avatar">' + escHtml(initials) + '</div>' +
                        '<div class="info"><div class="name">' + escHtml(c.otherName) +
                        (c.online ? ' <span id="status-' + escHtml(c.otherId) + '" class="online-dot"></span>' : ' <span id="status-' + escHtml(c.otherId) + '" class="offline-dot"></span>') +
                        '</div><div class="preview">' + escHtml(c.lastMessage || 'No messages yet') + '</div></div>' +
                        '<div><div class="time">' + escHtml(c.lastMessageAt || '') + '</div>';
                    if (c.unreadCount > 0) html += '<div class="unread-badge mt-1">' + c.unreadCount + '</div>';
                    html += '</div></div>';
                });
                if (!convs.length) html = '<div class="text-center text-muted py-4">No conversations yet</div>';
                document.getElementById('conversationList').innerHTML = html;
                if (!autoOpenedLatest) {
                    autoOpenedLatest = true;
                    if (!currentConvId && convs.length > 0) {
                        var top = convs[0];
                        openConversation(top.id, top.otherId, top.otherName, top.otherType);
                    }
                }
            }, 'json');
        }

        function openConversation(convId, otherId, otherName, otherType) {
            currentConvId = convId;
            currentChatOtherId = otherId;
            currentChatOtherType = otherType;
            document.getElementById('noChatPlaceholder').style.display = 'none';
            var cw = document.getElementById('chatWindow');
            cw.style.display = 'flex';
            document.getElementById('chatPartnerName').textContent = otherName;
            document.getElementById('chatPartnerStatus').innerHTML = onlineUsers.has(otherId) ?
                '<span class="text-success">Online</span>' : '<span class="text-muted">Offline</span>';
            document.getElementById('chatCallButtons').style.display = 'flex';
            document.getElementById('chatMessages').innerHTML = '<button id="newMsgBtn" type="button" class="new-msg-btn" style="display:none;" onclick="scrollToBottom();hideNewMsgBtn();"><i class="bi bi-arrow-down me-1"></i>New message</button>';
            document.getElementById('memberSearchPanel').style.display = 'none';
            document.getElementById('newChatPanel').style.display = 'none';

            $.get('../chat/messages', {conversationId: convId}, function(msgs) {
                msgs.forEach(function(m) { appendBubble(m, m.senderId === currentUserId); });
                scrollToBottom();
                loadConversations();
                if (window.innerWidth < 769) document.getElementById('chatMain').classList.add('mobile-show');
            }, 'json');
        }

        function appendBubble(msg, isMine) {
            if (isRendered(msg.id)) {
                console.debug('[CHAT DEBUG] Skipping duplicate message id=' + msg.id);
                return;
            }
            var div = document.createElement('div');
            div.className = 'chat-bubble ' + (isMine ? 'sent' : 'received');
            var time = msg.createdAt ? new Date(parseInt(msg.createdAt)).toLocaleTimeString([], {hour:'2-digit', minute:'2-digit'}) : '';
            div.innerHTML = (isMine ? '' : '<div class="fw-semibold small mb-1">' + escHtml(msg.senderName) + '</div>') +
                '<div>' + escHtml(msg.content) + '</div>' +
                '<div class="time">' + time + (isMine ? ' <span class="read-mark"></span>' : '') + '</div>';
            document.getElementById('chatMessages').appendChild(div);
            markRendered(msg.id);
        }

        function sendMessage() {
            var input = document.getElementById('chatInput');
            var content = input.value.trim();
            if (!content || !currentConvId) return;
            sendWs({type:'message', conversationId: currentConvId, content: content});
            input.value = '';
        }

        function startCallFromChat(callType) {
            if (!currentChatOtherId) return;
            initiateCall(currentChatOtherId, currentChatOtherType, callType);
        }

        function scrollToBottom() {
            var el = document.getElementById('chatMessages');
            el.scrollTop = el.scrollHeight;
        }

        function showNewChat() {
            document.getElementById('memberSearchPanel').style.display = '';
            document.getElementById('newChatPanel').style.display = '';
            document.getElementById('conversationList').style.display = 'none';
            loadMembers();
        }

        function loadMembers() {
            $.get('../chat/members', function(members) {
                renderMembers(members);
            }, 'json');
        }

        function renderMembers(members) {
            var html = '';
            members.forEach(function(m) {
                html += '<div class="chat-list-item" onclick="startChat(\'' + esc(m.id) + '\',\'' + esc(m.type) + '\',\'' + esc(m.name) + '\')">' +
                    '<div class="avatar">' + m.name.charAt(0).toUpperCase() + '</div>' +
                    '<div class="info"><div class="name">' + esc(m.name) +
                    (m.online ? ' <span class="online-dot"></span>' : ' <span class="offline-dot"></span>') +
                    '</div><div class="preview">' + m.type + '</div></div></div>';
            });
            if (!members.length) html = '<div class="text-center text-muted py-3">No members found</div>';
            document.getElementById('memberList').innerHTML = html;
        }

        var memberFilterTimer = null;
        function filterMembers() {
            if (memberFilterTimer) clearTimeout(memberFilterTimer);
            memberFilterTimer = setTimeout(function() {
                var q = document.getElementById('memberSearchInput').value.toLowerCase();
                $.get('../chat/members', function(members) {
                    var filtered = members.filter(function(m) { return m.name.toLowerCase().indexOf(q) >= 0 || m.id.toLowerCase().indexOf(q) >= 0; });
                    renderMembers(filtered);
                }, 'json');
            }, 350);
        }

        function startChat(otherId, otherType, otherName) {
            $.post('../chat/conversation', {otherId: otherId, otherType: otherType, otherName: otherName}, function(resp) {
                if (resp.conversationId) {
                    document.getElementById('memberSearchPanel').style.display = 'none';
                    document.getElementById('newChatPanel').style.display = 'none';
                    document.getElementById('conversationList').style.display = '';
                    openConversation(resp.conversationId, otherId, otherName, otherType);
                    loadConversations();
                }
            }, 'json');
        }

        function closeMobileChat() {
            document.getElementById('chatMain').classList.remove('mobile-show');
        }

        document.getElementById('chatInput').addEventListener('input', function() {
            if (currentConvId) {
                sendWs({type:'typing', conversationId: currentConvId});
            }
        });

        var msgScrollEl = document.getElementById('chatMessages');
        if (msgScrollEl) {
            msgScrollEl.addEventListener('scroll', function() {
                if (wasNearBottom()) hideNewMsgBtn();
            });
        }

        function esc(s) { return s ? s.replace(/'/g, "\\'").replace(/"/g, '&quot;') : ''; }
        function escHtml(s) { return s ? s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;') : ''; }
    </script>
</body>
</html>
