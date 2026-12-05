<%
    if (session.getAttribute("alogin") == null) {
        response.sendRedirect("../index.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Admin Messages</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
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
        .unread-dot { width:8px; height:8px; border-radius:50%; background:var(--bs-primary); position:absolute; top:8px; right:8px; }
        .conv-list-wrapper { max-height:520px; overflow-y:auto; }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <div class="d-flex align-items-center justify-content-between mb-4">
                <h4 class="header-line mb-0"><i class="bi bi-envelope me-2"></i>Messages</h4>
                <button class="btn btn-primary btn-sm" onclick="showCompose()">
                    <i class="bi bi-pencil-square me-1"></i>New Message
                </button>
            </div>

            <div id="conversationsView">
                <div class="card">
                    <div class="card-header"><i class="bi bi-chat-left-text me-2"></i>Conversations</div>
                    <div class="conv-list-wrapper">
                        <div id="convList"></div>
                    </div>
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
                        <i class="bi bi-pencil-square me-2"></i>Send Message to Member
                    </div>
                    <div class="card-body">
                        <div class="mb-3">
                            <label class="form-label fw-medium">Select Member</label>
                            <input type="text" class="form-control" id="memberSearchInput" placeholder="Search by name or ID..." oninput="filterMembers()" />
                            <div id="selectedMemberInfo" class="mt-1 text-muted small" style="display:none;"></div>
                            <div id="memberListContainer" class="border rounded mt-1" style="max-height:200px; overflow-y:auto; display:none;">
                                <div id="memberList"></div>
                            </div>
                        </div>
                        <div class="mb-3">
                            <label class="form-label fw-medium">Subject</label>
                            <input type="text" class="form-control" id="composeSubject" placeholder="e.g. Book Return Reminder" required />
                        </div>
                        <div class="mb-3">
                            <label class="form-label fw-medium">Message</label>
                            <textarea class="form-control" id="composeBody" rows="6" placeholder="Type your message..." required></textarea>
                        </div>
                        <div class="form-check mb-2">
                            <input class="form-check-input" type="checkbox" id="alsoSystemMessage" />
                            <label class="form-check-label" for="alsoSystemMessage">Also save as system message</label>
                        </div>
                        <div class="form-check mb-2">
                            <input class="form-check-input" type="checkbox" id="useCustomEmail" onchange="toggleCustomEmail()" />
                            <label class="form-check-label" for="useCustomEmail">Send to a different email address (not in the system)</label>
                        </div>
                        <div class="mb-3" id="customEmailWrap" style="display:none;">
                            <input type="email" class="form-control" id="customEmailInput" placeholder="name@example.com" oninput="updateGmailBtn()" />
                        </div>
                        <div class="d-flex gap-2 flex-wrap">
                            <button class="btn btn-primary" onclick="sendMessage()">
                                <i class="bi bi-send me-1"></i>Send System Message
                            </button>
                            <button class="btn btn-danger" id="sendGmailBtn" onclick="sendGmail()">
                                <i class="bi bi-envelope-at me-1"></i>Send Gmail
                            </button>
                            <button class="btn btn-outline-secondary" onclick="hideCompose()">Cancel</button>
                        </div>
                        <div id="gmailHint" class="form-text mt-1" style="display:none;">Selected member has no email on file.</div>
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
        var membersData = [];
        var selectedMemberId = '';
        var selectedMemberName = '';
        var selectedMemberEmail = '';
        var currentConvKey = '';
        var currentOtherName = '';
        var currentOtherId = '';
        var currentSubject = '';

        function showCompose() {
            document.getElementById('conversationsView').style.display = 'none';
            document.getElementById('threadView').style.display = 'none';
            document.getElementById('composePanel').style.display = '';
            document.getElementById('composeSubject').value = '';
            document.getElementById('composeBody').value = '';
            document.getElementById('sendResult').style.display = 'none';
            document.getElementById('selectedMemberInfo').style.display = 'none';
            document.getElementById('memberListContainer').style.display = 'none';
            document.getElementById('memberSearchInput').value = '';
            selectedMemberId = '';
            selectedMemberName = '';
            selectedMemberEmail = '';
            document.getElementById('alsoSystemMessage').checked = false;
            document.getElementById('useCustomEmail').checked = false;
            document.getElementById('customEmailInput').value = '';
            document.getElementById('customEmailWrap').style.display = 'none';
            updateGmailBtn();
            loadMembers();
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

        function loadMembers() {
            if (membersData.length > 0) {
                renderMemberList(membersData);
                return;
            }
            $.get('../messages/members', function(data) {
                membersData = data;
                renderMemberList(data);
            }, 'json');
        }

        function renderMemberList(members) {
            var html = '';
            members.forEach(function(m) {
                var isSelected = m.id === selectedMemberId;
                html += '<div class="member-list-item p-2 px-3' + (isSelected ? ' bg-primary bg-opacity-10' : '') + '" style="cursor:pointer; border-bottom:1px solid #f1f5f9;" onclick="selectMember(\'' + esc(m.id) + '\',\'' + esc(m.name) + '\',\'' + esc(m.email || '') + '\')">' +
                    '<div class="fw-medium" style="font-size:0.9rem;">' + escHtml(m.name) + '</div>' +
                    '<div class="text-muted" style="font-size:0.8rem;">' + escHtml(m.id) + (m.email ? ' &middot; ' + escHtml(m.email) : '') + '</div>' +
                    '</div>';
            });
            if (!members.length) html = '<div class="text-center text-muted py-3">No members found</div>';
            document.getElementById('memberList').innerHTML = html;
        }

        function filterMembers() {
            var q = document.getElementById('memberSearchInput').value.toLowerCase();
            document.getElementById('memberListContainer').style.display = '';
            if (!q) { renderMemberList(membersData); return; }
            var filtered = membersData.filter(function(m) {
                return (m.name && m.name.toLowerCase().indexOf(q) >= 0) ||
                       (m.id && m.id.toLowerCase().indexOf(q) >= 0) ||
                       (m.email && m.email.toLowerCase().indexOf(q) >= 0);
            });
            renderMemberList(filtered);
        }

        function selectMember(id, name, email) {
            selectedMemberId = id;
            selectedMemberName = name;
            selectedMemberEmail = email;
            document.getElementById('memberListContainer').style.display = 'none';
            document.getElementById('memberSearchInput').value = name;
            var info = document.getElementById('selectedMemberInfo');
            info.style.display = '';
            info.innerHTML = '<i class="bi bi-person me-1"></i>' + escHtml(name) +
                (email ? ' <span class="text-muted">&lt;' + escHtml(email) + '&gt;</span>' : '');
            renderMemberList(membersData);
            updateGmailBtn();
        }

        var sending = false;

        function sendMessage() {
            if (sending) return;
            var receiverId = selectedMemberId;
            var subject = document.getElementById('composeSubject').value.trim();
            var body = document.getElementById('composeBody').value.trim();
            if (!receiverId) {
                document.getElementById('sendResult').style.display = '';
                document.getElementById('sendResult').innerHTML = '<div class="alert alert-danger">Please select a member.</div>';
                return;
            }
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
            $.post('../messages/send', {
                receiverId: receiverId,
                receiverType: 'student',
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
                    var memberName = selectedMemberName;
                    var memberId = receiverId;
                    var subj = subject;
                    var convKey = resp.conversationKey;
                    setTimeout(function() {
                        hideCompose();
                        openThread(memberId, memberName, subj, convKey);
                    }, 500);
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

        var sendingGmail = false;

        function customEmailInUse() {
            return document.getElementById('useCustomEmail').checked;
        }

        function customEmailValid() {
            var v = document.getElementById('customEmailInput').value.trim();
            return /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v);
        }

        function toggleCustomEmail() {
            document.getElementById('customEmailWrap').style.display = customEmailInUse() ? '' : 'none';
            updateGmailBtn();
        }

        function updateGmailBtn() {
            var btn = document.getElementById('sendGmailBtn');
            var hint = document.getElementById('gmailHint');
            var hasStored = !!selectedMemberEmail;
            var customOn = customEmailInUse();
            var customTyped = customOn && document.getElementById('customEmailInput').value.trim() !== '';
            var customOk = customOn && customEmailValid();
            var ok = hasStored || customOk;
            if (btn) btn.disabled = !ok;
            if (hint) {
                if (customOn && customTyped && !customOk) {
                    hint.textContent = 'Enter a valid email address.';
                    hint.style.display = '';
                } else if (selectedMemberId && !hasStored && !customOk) {
                    hint.textContent = 'Selected member has no email on file.';
                    hint.style.display = '';
                } else {
                    hint.style.display = 'none';
                }
            }
        }

        function sendGmail() {
            if (sendingGmail) return;
            var el = document.getElementById('sendResult');
            var receiverId = selectedMemberId;
            var useCustom = customEmailInUse();
            var customVal = document.getElementById('customEmailInput').value.trim();
            var subject = document.getElementById('composeSubject').value.trim();
            var body = document.getElementById('composeBody').value.trim();
            if (!receiverId && !useCustom) {
                el.style.display = '';
                el.innerHTML = '<div class="alert alert-danger">Please select a member or enter an email address.</div>';
                return;
            }
            if (useCustom && !customEmailValid()) {
                el.style.display = '';
                el.innerHTML = '<div class="alert alert-danger">Enter a valid email address.</div>';
                return;
            }
            if (!useCustom && !selectedMemberEmail) {
                el.style.display = '';
                el.innerHTML = '<div class="alert alert-danger">Selected member has no email address on file.</div>';
                return;
            }
            if (!subject || !body) {
                el.style.display = '';
                el.innerHTML = '<div class="alert alert-danger">Subject and message are required.</div>';
                return;
            }
            sendingGmail = true;
            var btn = document.getElementById('sendGmailBtn');
            var origText = btn.innerHTML;
            btn.disabled = true;
            btn.innerHTML = '<span class="spinner-border spinner-border-sm me-1"></span>Sending...';
            $.post('../messages/send-gmail', {
                recipientId: receiverId,
                customEmail: useCustom ? customVal : '',
                subject: subject,
                body: body,
                alsoSystem: document.getElementById('alsoSystemMessage').checked ? 'true' : 'false'
            }, function(resp) {
                el.style.display = '';
                if (resp.gmailSent) {
                    var html = '<div class="alert alert-success"><i class="bi bi-envelope-check me-1"></i>Gmail sent to ' + escHtml(resp.email || selectedMemberEmail || customVal) + (resp.custom ? ' (custom address)' : '') + '.</div>';
                    if (resp.systemCreated) {
                        html += '<div class="alert alert-info"><i class="bi bi-chat-left-text me-1"></i>Also saved as a system message.</div>';
                    }
                    el.innerHTML = html;
                } else {
                    var err = '<div class="alert alert-danger">' + escHtml(resp.error || 'Failed to send Gmail.') + '</div>';
                    if (resp.systemCreated) {
                        err += '<div class="alert alert-info"><i class="bi bi-chat-left-text me-1"></i>System message was still saved.</div>';
                    }
                    el.innerHTML = err;
                }
            }, 'json').fail(function() {
                el.style.display = '';
                el.innerHTML = '<div class="alert alert-danger">Network error.</div>';
            }).always(function() {
                sendingGmail = false;
                btn.innerHTML = origText;
                updateGmailBtn();
            });
        }

        function loadConversations() {
            $.get('../messages/conversations', function(data) {
                var html = '';
                if (!data || !data.length) {
                    html = '<div class="card-body text-center py-5"><i class="bi bi-chat-left-text" style="font-size:3rem;color:#ccc;"></i><p class="mt-3 text-muted">No conversations yet.</p></div>';
                } else {
                    data.forEach(function(c) {
                        var initial = (c.otherName || c.otherId || '?').charAt(0).toUpperCase();
                        var unread = c.unreadCount > 0;
                        var isActive = c.conversationKey === currentConvKey;
                        html += '<div class="conv-item d-flex align-items-center p-3' + (isActive ? ' active' : '') + '" style="border-bottom:1px solid #f1f5f9;' + (unread ? 'background:#f0f7ff;' : '') + '" onclick="openThread(\'' + esc(c.otherId) + '\',\'' + esc(c.otherName) + '\',\'' + esc(c.subject) + '\',\'' + esc(c.conversationKey) + '\')">' +
                            '<div class="conv-avatar me-3">' + initial + '</div>' +
                            '<div class="flex-grow-1 min-width-0">' +
                            '<div class="d-flex justify-content-between align-items-center">' +
                            '<h6 class="mb-0 ' + (unread ? 'fw-bold text-dark' : 'fw-semibold text-muted') + '">' + escHtml(c.otherName || c.otherId) + '</h6>' +
                            '<small class="text-muted">' + escHtml(c.createdAt || '') + '</small>' +
                            '</div>' +
                            '<p class="mb-0 text-truncate small text-muted" style="max-width:400px;">' + escHtml(c.subject || '') + ' &mdash; ' + escHtml(c.lastMessage || '') + '</p>' +
                            '</div>' +
                            (unread ? '<span class="badge bg-primary rounded-pill ms-2">' + c.unreadCount + '</span>' : '') +
                            '</div>';
                    });
                }
                document.getElementById('convList').innerHTML = html;
            }, 'json');
        }

        function openThread(otherId, otherName, subject, convKey) {
            if (!convKey) {
                return;
            }
            currentConvKey = convKey;
            currentOtherName = otherName;
            currentOtherId = otherId;
            currentSubject = subject;

            document.getElementById('conversationsView').style.display = 'none';
            document.getElementById('composePanel').style.display = 'none';
            document.getElementById('threadView').style.display = '';
            document.getElementById('threadOtherName').textContent = otherName || otherId;
            document.getElementById('threadSubject').textContent = subject || '';
            document.getElementById('replyInput').value = '';

            $.get('../messages/thread', {conversationKey: convKey}, function(msgs) {
                renderThread(msgs);
            }, 'json');
        }

        function renderThread(msgs) {
            var container = document.getElementById('threadMessages');
            var html = '';
            if (!msgs || !msgs.length) {
                html = '<div class="text-center text-muted py-5">No messages in this conversation.</div>';
            } else {
                var lastSubject = '';
                msgs.forEach(function(m) {
                    if (m.subject && m.subject !== lastSubject) {
                        lastSubject = m.subject;
                        if (html === '') {
                            document.getElementById('threadSubject').textContent = m.subject;
                        }
                    }
                    var cls = m.isMine ? 'mine' : 'theirs';
                    var senderLabel = m.isMine ? 'You' : escHtml(m.senderName || m.senderId);
                    html += '<div class="thread-msg ' + cls + '">' +
                        '<div class="small mb-1 opacity-75">' + senderLabel + ' &middot; ' + escHtml(m.createdAt || '') + '</div>' +
                        '<div>' + escHtml(m.body) + '</div>' +
                        '</div>';
                });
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

            $.post('../messages/send', {
                receiverId: currentOtherId,
                receiverType: 'student',
                subject: currentSubject || 'Re: Conversation',
                body: body
            }, function(resp) {
                if (resp.success) {
                    document.getElementById('replyInput').value = '';
                    $.get('../messages/thread', {conversationKey: currentConvKey}, function(msgs) {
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

            document.getElementById('memberSearchInput').addEventListener('focus', function() {
                document.getElementById('memberListContainer').style.display = '';
            });
            document.addEventListener('click', function(e) {
                var container = document.getElementById('memberListContainer');
                var input = document.getElementById('memberSearchInput');
                if (container && input && !container.contains(e.target) && e.target !== input) {
                    container.style.display = 'none';
                }
            });
        });
    </script>
</body>
</html>
