<%
    if (session.getAttribute("login") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Messages</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
    <style>
        .conv-item { cursor: pointer; transition: background 0.15s; }
        .conv-item:hover { background: #f0f4ff; }
        .conv-item.active { background: #e8eeff; border-left: 3px solid var(--bs-primary); }
        .conv-avatar { width:42px; height:42px; border-radius:50%; background:var(--bs-primary); color:#fff; display:flex; align-items:center; justify-content:center; font-weight:600; font-size:1rem; flex-shrink:0; }
        .thread-msg { max-width:75%; padding:12px 16px; border-radius:16px; margin-bottom:8px; line-height:1.5; word-wrap:break-word; }
        .thread-msg.mine { background:var(--bs-primary); color:#fff; margin-left:auto; border-bottom-right-radius:4px; }
        .thread-msg.theirs { background:#f1f5f9; color:#333; margin-right:auto; border-bottom-left-radius:4px; }
        .thread-container { display:flex; flex-direction:column; height:480px; }
        .thread-scroll { flex:1; overflow-y:auto; padding:16px; display:flex; flex-direction:column; gap:4px; }
        .thread-reply { border-top:1px solid #e2e8f0; padding:12px 16px; background:#fafbfc; }
        .conv-preview { max-width:400px; }
        @media (max-width:768px) {
            .thread-msg { max-width:92%; }
            .thread-scroll { padding:12px; }
            .conv-preview { max-width:100%; }
            .thread-container { height:calc(100vh - 320px); min-height:320px; }
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <div class="d-flex align-items-center justify-content-between mb-4">
                <h4 class="header-line mb-0"><i class="bi bi-envelope me-2"></i>Messages</h4>
                <button class="btn btn-primary btn-sm" onclick="showCompose()">
                    <i class="bi bi-pencil-square me-1"></i>Contact Admin
                </button>
            </div>

            <div id="conversationsView">
                <div class="card">
                    <div class="card-header"><i class="bi bi-chat-left-text me-2"></i>Conversations</div>
                    <div id="convList"></div>
                </div>
            </div>

            <div id="threadView" style="display:none;">
                <div class="card">
                    <div class="card-header d-flex justify-content-between align-items-center">
                        <div class="d-flex align-items-center">
                            <button class="btn btn-sm btn-outline-secondary me-2" onclick="backToConversations()"><i class="bi bi-arrow-left"></i></button>
                            <span id="threadOtherName" class="fw-semibold"></span>
                        </div>
                        <small class="text-muted" id="threadSubject"></small>
                    </div>
                    <div class="thread-container">
                        <div class="thread-scroll" id="threadMessages"></div>
                        <div class="thread-reply">
                            <div class="input-group">
                                <input type="text" class="form-control" id="replyInput" placeholder="Type a reply..." onkeydown="if(event.key==='Enter')sendReply()">
                                <button class="btn btn-primary" onclick="sendReply()"><i class="bi bi-send"></i></button>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <div id="composePanel" style="display:none;">
                <div class="card">
                    <div class="card-header">
                        <i class="bi bi-pencil-square me-2"></i>Contact Administrator
                    </div>
                    <div class="card-body">
                        <div class="mb-3">
                            <label class="form-label fw-medium">To: Library Administrator</label>
                            <input type="text" class="form-control" value="Library Admin" disabled />
                        </div>
                        <div class="mb-3">
                            <label class="form-label fw-medium">Subject</label>
                            <input type="text" class="form-control" id="composeSubject" placeholder="Enter subject" required />
                        </div>
                        <div class="mb-3">
                            <label class="form-label fw-medium">Message</label>
                            <textarea class="form-control" id="composeBody" rows="6" placeholder="Type your message..." required></textarea>
                        </div>
                        <div class="d-flex gap-2">
                            <button class="btn btn-primary" onclick="sendMessage()">
                                <i class="bi bi-send me-1"></i>Send
                            </button>
                            <button class="btn btn-outline-secondary" onclick="hideCompose()">Cancel</button>
                        </div>
                        <div id="sendResult" class="mt-3" style="display:none;"></div>
                    </div>
                </div>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        var currentConvKey = '';
        var currentOtherName = '';

        function showCompose() {
            document.getElementById('conversationsView').style.display = 'none';
            document.getElementById('threadView').style.display = 'none';
            document.getElementById('composePanel').style.display = '';
            document.getElementById('composeSubject').value = '';
            document.getElementById('composeBody').value = '';
            document.getElementById('sendResult').style.display = 'none';
        }

        function hideCompose() {
            document.getElementById('composePanel').style.display = 'none';
            document.getElementById('conversationsView').style.display = '';
            loadConversations();
        }

        function backToConversations() {
            document.getElementById('threadView').style.display = 'none';
            document.getElementById('conversationsView').style.display = '';
            document.getElementById('composePanel').style.display = 'none';
            currentConvKey = '';
            loadConversations();
        }

        var sending = false;

        function sendMessage() {
            if (sending) return;
            var subject = document.getElementById('composeSubject').value.trim();
            var body = document.getElementById('composeBody').value.trim();
            if (!subject || !body) {
                document.getElementById('sendResult').style.display = '';
                document.getElementById('sendResult').innerHTML = '<div class="alert alert-danger">Subject and message are required.</div>';
                return;
            }
            sending = true;
            var sendBtn = document.querySelector('#composePanel .btn-primary');
            var origText = sendBtn.innerHTML;
            sendBtn.disabled = true;
            sendBtn.innerHTML = '<span class="spinner-border spinner-border-sm me-1"></span>Sending...';
            $.post('messages/send', {
                receiverId: 'admin',
                receiverType: 'admin',
                subject: subject,
                body: body
            }, function(resp) {
                var el = document.getElementById('sendResult');
                el.style.display = '';
                if (resp.success) {
                    var emailNote = '';
                    if (resp.emailStatus === 'SENT') {
                        emailNote = ' <span class="text-success"><i class="bi bi-envelope-check me-1"></i>Email sent.</span>';
                    } else if (resp.emailStatus === 'PENDING') {
                        emailNote = ' <span class="text-info"><i class="bi bi-envelope-clock me-1"></i>Email sending.</span>';
                    } else if (resp.emailStatus === 'FAILED') {
                        emailNote = ' <span class="text-warning"><i class="bi bi-exclamation-triangle me-1"></i>Email failed.</span>';
                    } else if (resp.emailStatus === 'NO_EMAIL') {
                        emailNote = ' <span class="text-muted"><i class="bi bi-info-circle me-1"></i>No email on file.</span>';
                    } else if (resp.emailStatus === 'NOT_CONFIGURED') {
                        emailNote = ' <span class="text-muted"><i class="bi bi-info-circle me-1"></i>Email not configured.</span>';
                    }
                    el.innerHTML = '<div class="alert alert-success">Sent.' + emailNote + '</div>';
                    var convKey = resp.conversationKey;
                    setTimeout(function() { hideCompose(); openThread('admin', 'Library Admin', subject, convKey); }, 500);
                } else {
                    el.innerHTML = '<div class="alert alert-danger">' + (resp.error || 'Failed.') + '</div>';
                }
            }, 'json').fail(function() {
                document.getElementById('sendResult').innerHTML = '<div class="alert alert-danger">Network error.</div>';
            }).always(function() {
                sending = false;
                sendBtn.disabled = false;
                sendBtn.innerHTML = origText;
            });
        }

        function loadConversations() {
            $.get('messages/conversations', function(data) {
                var html = '';
                if (!data || !data.length) {
                    html = '<div class="card-body text-center py-5"><i class="bi bi-chat-left-text" style="font-size:3rem;color:#ccc;"></i><p class="mt-3 text-muted">No conversations yet. Click "Contact Admin" to start one.</p></div>';
                } else {
                    data.forEach(function(c) {
                        var initial = (c.otherName || c.otherId || 'A').charAt(0).toUpperCase();
                        var unread = c.unreadCount > 0;
                        html += '<div class="conv-item d-flex align-items-center p-3' + (c.conversationKey === currentConvKey ? ' active' : '') + '" style="border-bottom:1px solid #f1f5f9;' + (unread ? 'background:#f0f7ff;' : '') + '" onclick="openThread(\'' + esc(c.otherId) + '\',\'' + esc(c.otherName) + '\',\'' + esc(c.subject) + '\',\'' + esc(c.conversationKey) + '\')">' +
                            '<div class="conv-avatar me-3">' + initial + '</div>' +
                            '<div class="flex-grow-1">' +
                            '<div class="d-flex justify-content-between align-items-center">' +
                            '<h6 class="mb-0 ' + (unread ? 'fw-bold text-dark' : 'fw-semibold text-muted') + '">' + escHtml(c.otherName || c.otherId) + '</h6>' +
                            '<small class="text-muted">' + escHtml(c.createdAt || '') + '</small>' +
                            '</div>' +
                            '<p class="mb-0 text-truncate small text-muted conv-preview">' + escHtml(c.subject || '') + ' &mdash; ' + escHtml(c.lastMessage || '') + '</p>' +
                            '</div>' +
                            (unread ? '<span class="badge bg-primary rounded-pill ms-2">' + c.unreadCount + '</span>' : '') +
                            '</div>';
                    });
                }
                document.getElementById('convList').innerHTML = html;
            }, 'json');
        }

        function openThread(otherId, otherName, subject, convKey) {
            currentConvKey = convKey;
            currentOtherName = otherName;

            document.getElementById('conversationsView').style.display = 'none';
            document.getElementById('composePanel').style.display = 'none';
            document.getElementById('threadView').style.display = '';
            document.getElementById('threadOtherName').textContent = otherName || otherId;
            document.getElementById('threadSubject').textContent = subject || '';
            document.getElementById('replyInput').value = '';

            $.get('messages/thread', {conversationKey: convKey}, function(msgs) {
                renderThread(msgs);
            }, 'json');
        }

        function renderThread(msgs) {
            var container = document.getElementById('threadMessages');
            var html = '';
            if (!msgs || !msgs.length) {
                html = '<div class="text-center text-muted py-5">No messages in this conversation.</div>';
            } else {
                msgs.forEach(function(m) {
                    var cls = m.isMine ? 'mine' : 'theirs';
                    var senderLabel = m.isMine ? 'You' : (m.senderName || 'Admin');
                    html += '<div class="thread-msg ' + cls + '">' +
                        '<div class="small mb-1 opacity-75">' + senderLabel + ' &middot; ' + escHtml(m.createdAt || '') + '</div>' +
                        '<div>' + escHtml(m.body) + '</div>' +
                        '</div>';
                });
                document.getElementById('threadSubject').textContent = msgs[0].subject || '';
            }
            container.innerHTML = html;
            container.scrollTop = container.scrollHeight;
        }

        var replying = false;

        function sendReply() {
            if (replying) return;
            var body = document.getElementById('replyInput').value.trim();
            if (!body) return;

            replying = true;
            var replyBtn = document.querySelector('.thread-reply .btn-primary');
            var origHtml = replyBtn.innerHTML;
            replyBtn.disabled = true;
            replyBtn.innerHTML = '<span class="spinner-border spinner-border-sm"></span>';

            $.post('messages/send', {
                receiverId: 'admin',
                receiverType: 'admin',
                subject: document.getElementById('threadSubject').textContent || 'Re: Conversation',
                body: body
            }, function(resp) {
                if (resp.success) {
                    document.getElementById('replyInput').value = '';
                    $.get('messages/thread', {conversationKey: currentConvKey}, function(msgs) {
                        renderThread(msgs);
                    }, 'json');
                } else {
                    alert(resp.error || 'Failed to send reply.');
                }
            }, 'json').always(function() {
                replying = false;
                replyBtn.disabled = false;
                replyBtn.innerHTML = origHtml;
            });
        }

        function esc(s) { return s ? s.replace(/'/g, "\\'").replace(/"/g, '&quot;') : ''; }
        function escHtml(s) { return s ? s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;') : ''; }

        $(function() {
            loadConversations();
            setInterval(function() {
                if (document.getElementById('conversationsView').style.display !== 'none') {
                    loadConversations();
                }
            }, 5000);
        });
    </script>
</body>
</html>
