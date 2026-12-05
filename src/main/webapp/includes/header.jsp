<%@ page import="com.library.service.NotificationService, com.library.service.MessageService, com.library.service.ChatService" %>
<%
    /* Detect the current page so the matching nav item gets the gold "active" accent.
       Routing is unchanged — this only decides which link carries the active class. */
    String currentPath = request.getServletPath();
    String currentPage = "index.jsp";
    if (currentPath != null) {
        int slash = currentPath.lastIndexOf('/');
        currentPage = currentPath.substring(slash + 1);
    }
    boolean isLoggedIn = session.getAttribute("login") != null;
    String userType = (String) session.getAttribute("userType");
    String typeLabel = "Student", typeBadge = "bg-primary text-white";
    if ("visitor".equals(userType)) { typeLabel = "Visitor"; typeBadge = "bg-warning text-dark"; }
    else if ("employee".equals(userType)) { typeLabel = "Employee"; typeBadge = "bg-info text-dark"; }
    boolean showBorrow = isLoggedIn && !"visitor".equals(userType);

    long unreadNotifCount = 0;
    long unreadMsgCount = 0;
    long unreadChatCount = 0;
    if (isLoggedIn) {
        try {
            String sid = (String) session.getAttribute("stdid");
            String utype = userType != null ? userType : "student";
            NotificationService ns = new NotificationService();
            unreadNotifCount = ns.getUnreadCount(sid, utype);
            MessageService ms = new MessageService();
            unreadMsgCount = ms.getUnreadCount(sid, utype);
            ChatService cs = new ChatService();
            unreadChatCount = cs.getUnreadCount(sid);
        } catch (Exception ignored) {}
    }
%>
<!-- Chris Library navbar: white, brand-focused, custom styled (see assets/css/style.css) -->
<nav class="navbar navbar-expand-lg navbar-light navbar-library sticky-top">
    <div class="container">
        <!-- Brand / logo as the main visual focus -->
        <a class="navbar-brand" href="index.jsp">
            <img src="assets/img/logo1.svg" height="48" width="119" alt="Chris Library" />
        </a>

        <!-- Mobile hamburger (Bootstrap 5): toggles #mainNav below the lg breakpoint.
             Keep data-bs-toggle / data-bs-target unchanged for responsiveness. -->
        <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#mainNav"
                aria-controls="mainNav" aria-expanded="false" aria-label="Toggle navigation">
            <span class="navbar-toggler-icon"></span>
        </button>

        <div class="collapse navbar-collapse" id="mainNav">
            <ul class="navbar-nav ms-auto mb-2 mb-lg-0 align-items-lg-center">
                <% if (isLoggedIn) { %>
                <li class="nav-item">
                    <a class="nav-link <%= "books.jsp".equals(currentPage) ? "active" : "" %>" href="books.jsp">Books</a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "dashboard.jsp".equals(currentPage) ? "active" : "" %>" href="dashboard.jsp">Dashboard</a>
                </li>
<%
    String profileImage = (String) session.getAttribute("profileImage");
%>
                <li class="nav-item">
                    <a class="nav-link position-relative nav-icon" href="notifications.jsp" title="Notifications">
                        <i class="bi bi-bell"></i>
                        <span class="badge rounded-pill bg-danger position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= unreadNotifCount <= 0 ? "display:none;" : "" %>" id="notifBadge">
                            <%= unreadNotifCount > 99 ? "99+" : String.valueOf(unreadNotifCount) %>
                        </span>
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link position-relative nav-icon" href="messages.jsp" title="Messages">
                        <i class="bi bi-envelope"></i>
                        <span class="badge rounded-pill bg-primary position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= unreadMsgCount <= 0 ? "display:none;" : "" %>" id="msgBadge">
                            <%= unreadMsgCount > 99 ? "99+" : String.valueOf(unreadMsgCount) %>
                        </span>
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link position-relative nav-icon" href="chat.jsp" title="Chat">
                        <i class="bi bi-chat-dots"></i>
                        <span class="badge rounded-pill bg-success position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= unreadChatCount <= 0 ? "display:none;" : "" %>" id="chatBadge">
                            <%= unreadChatCount > 99 ? "99+" : String.valueOf(unreadChatCount) %>
                        </span>
                    </a>
                </li>
                <li class="nav-item dropdown">
                    <a class="nav-link dropdown-toggle d-inline-flex align-items-center gap-1" href="#" id="accountDropdown" role="button"
                       data-bs-toggle="dropdown" aria-expanded="false">
                        <% if (profileImage != null && !profileImage.trim().isEmpty()) { %>
                            <img src="<%=profileImage%>" alt="Profile" class="user-avatar-nav me-1" />
                        <% } else { %>
                            <i class="bi bi-person-circle me-1"></i>
                        <% } %>
                        Account
                        <span class="badge <%=typeBadge%> ms-1"><%=typeLabel%></span>
                    </a>
                    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="accountDropdown">
                        <li><a class="dropdown-item" href="my-profile.jsp"><i class="bi bi-person me-2"></i>My Profile</a></li>
                        <li><a class="dropdown-item" href="change-password.jsp"><i class="bi bi-key me-2"></i>Change Password</a></li>
                        <li><hr class="dropdown-divider"></li>
                        <li><a class="dropdown-item" href="notifications.jsp"><i class="bi bi-bell me-2"></i>Notifications <span class="badge bg-danger ms-1" style="<%= unreadNotifCount <= 0 ? "display:none;" : "" %>"><%= unreadNotifCount > 99 ? "99+" : String.valueOf(unreadNotifCount) %></span></a></li>
                        <li><a class="dropdown-item" href="messages.jsp"><i class="bi bi-envelope me-2"></i>Messages</a></li>
                        <li><a class="dropdown-item" href="chat.jsp"><i class="bi bi-chat-dots me-2"></i>Chat <span class="badge bg-success ms-1" style="<%= unreadChatCount <= 0 ? "display:none;" : "" %>"><%= unreadChatCount > 99 ? "99+" : String.valueOf(unreadChatCount) %></span></a></li>
                    </ul>
                </li>
                <% if (showBorrow) { %>
                <li class="nav-item">
                    <a class="nav-link <%= "borrowBook.jsp".equals(currentPage) ? "active" : "" %>" href="borrowBook.jsp">Borrow</a>
                </li>
                <% } %>
                <li class="nav-item">
                    <a class="nav-link <%= "issued-books.jsp".equals(currentPage) ? "active" : "" %>" href="issued-books.jsp">Return</a>
                </li>
                <li class="nav-item ms-lg-2 mt-2 mt-lg-0">
                    <a class="btn nav-cta nav-cta-ghost w-100" href="logout.jsp"><i class="bi bi-box-arrow-right me-1"></i>Log Out</a>
                </li>
                <% } else { %>
                <li class="nav-item">
                    <a class="nav-link <%= "books.jsp".equals(currentPage) ? "active" : "" %>" href="books.jsp">Books</a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "index.jsp".equals(currentPage) ? "active" : "" %>" href="index.jsp">Home</a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "adminlogin.jsp".equals(currentPage) ? "active" : "" %>" href="adminlogin.jsp"><i class="bi bi-person-badge me-1"></i>Admin Login</a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "signup.jsp".equals(currentPage) ? "active" : "" %>" href="signup.jsp"><i class="bi bi-pencil-square me-1"></i>Sign Up</a>
                </li>
                <li class="nav-item ms-lg-2 mt-2 mt-lg-0">
                    <a class="btn nav-cta nav-cta-primary w-100" href="index.jsp"><i class="bi bi-box-arrow-in-right me-1"></i>Login</a>
                </li>
                <% } %>
            </ul>
        </div>
    </div>
</nav>
<script>
(function() {
    var pollTimer = setInterval(function() {
        if (typeof jQuery === 'undefined') return;
        clearInterval(pollTimer);
        var ctx = '<%= request.getContextPath() %>';
        function updateBadges() {
            jQuery.get(ctx + '/notifications/count', function(resp) {
                var badges = document.querySelectorAll('.badge.bg-danger');
                badges.forEach(function(badge) {
                    if (resp.count > 0) {
                        badge.textContent = resp.count > 99 ? '99+' : resp.count;
                        badge.style.display = '';
                    } else {
                        badge.style.display = 'none';
                    }
                });
            });
            jQuery.get(ctx + '/messages/count', function(resp) {
                var badges = document.querySelectorAll('.badge.bg-primary');
                badges.forEach(function(badge) {
                    if (resp.count > 0) {
                        badge.textContent = resp.count > 99 ? '99+' : resp.count;
                        badge.style.display = '';
                    } else {
                        badge.style.display = 'none';
                    }
                });
            });
            jQuery.get(ctx + '/chat/count', function(resp) {
                var badges = document.querySelectorAll('.badge.bg-success');
                badges.forEach(function(badge) {
                    if (resp.count > 0) {
                        badge.textContent = resp.count > 99 ? '99+' : resp.count;
                        badge.style.display = '';
                    } else {
                        badge.style.display = 'none';
                    }
                });
            });
        }
        setInterval(updateBadges, 15000);
    }, 100);
})();
</script>
<jsp:include page="call-overlay.jsp" />
<script>
    (function() {
        var stdid = '<%= session.getAttribute("stdid") != null ? session.getAttribute("stdid") : "" %>';
        var userType = '<%= session.getAttribute("userType") != null ? session.getAttribute("userType") : "" %>';
        var userName = '<%= session.getAttribute("userName") != null ? session.getAttribute("userName") : "" %>';
        if (stdid) {
            CallManager.init(stdid, userType, userName);
        }
    })();
</script>
<script>
(function() {
    var stdid = '<%= session.getAttribute("stdid") != null ? session.getAttribute("stdid") : "" %>';
    var userType = '<%= session.getAttribute("userType") != null ? session.getAttribute("userType") : "" %>';
    var userName = '<%= session.getAttribute("userName") != null ? session.getAttribute("userName") : "" %>';
    if (!stdid) return;
    var ctx = '<%= request.getContextPath() %>';
    var ws = null;
    var listeners = [];
    var pingTimer = null;
    var reconnectTimer = null;
    var shouldReconnect = true;

    window.LibraryChatSocket = {
        getSocket: function() { return ws; },
        connected: function() { return ws !== null && ws.readyState === WebSocket.OPEN; },
        whenReady: function(fn) {
            if (this.connected()) {
                fn();
                return;
            }
            if (ws && ws.readyState === WebSocket.CONNECTING) {
                ws.addEventListener('open', function one() {
                    ws.removeEventListener('open', one);
                    fn();
                });
                return;
            }
            var self = this;
            var t = setInterval(function() {
                if (self.connected()) {
                    clearInterval(t);
                    fn();
                }
            }, 500);
        },
        send: function(obj) {
            if (this.connected()) {
                ws.send(JSON.stringify(obj));
                return true;
            }
            return false;
        },
        onMessage: function(fn) {
            listeners.push(fn);
        },
        offMessage: function(fn) {
            var idx = listeners.indexOf(fn);
            if (idx >= 0) listeners.splice(idx, 1);
        },
        dispose: function() {
            shouldReconnect = false;
            if (pingTimer) { clearInterval(pingTimer); pingTimer = null; }
            if (reconnectTimer) { clearTimeout(reconnectTimer); reconnectTimer = null; }
            if (ws) { ws.onclose = null; try { ws.close(); } catch (e) {} ws = null; }
        }
    };

    function handleMessage(event) {
        var raw = event.data;
        var msg = null;
        try { msg = JSON.parse(raw); } catch (e) { return; }
        listeners.forEach(function(fn) {
            try { fn(msg, raw); } catch (e) {}
        });
    }

    function connect() {
        if (ws && (ws.readyState === WebSocket.CONNECTING || ws.readyState === WebSocket.OPEN)) return;
        var socket = null;
        try {
            var url = (location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + ctx + '/ws/chat/' +
                      encodeURIComponent(stdid) + '/' + encodeURIComponent(userType) + '/' + encodeURIComponent(userName);
            socket = new WebSocket(url);
        } catch (e) {
            socket = null;
        }
        if (!socket) { scheduleReconnect(); return; }
        ws = socket;
        socket.onmessage = handleMessage;
        socket.onclose = function() {
            if (ws !== socket) return;
            if (pingTimer) { clearInterval(pingTimer); pingTimer = null; }
            ws = null;
            if (shouldReconnect) scheduleReconnect();
        };
        socket.onerror = function() {
            if (ws !== socket) return;
            try { socket.close(); } catch (e) {}
        };
        socket.onopen = function() {
            if (ws !== socket) return;
            if (pingTimer) clearInterval(pingTimer);
            pingTimer = setInterval(function() {
                if (ws === socket && ws.readyState === WebSocket.OPEN) ws.send('ping');
            }, 25000);
        };
    }

    function scheduleReconnect() {
        if (shouldReconnect && !reconnectTimer) {
            reconnectTimer = setTimeout(function() {
                reconnectTimer = null;
                connect();
            }, 3000);
        }
    }

    connect();
    window.addEventListener('pagehide', function() {
        shouldReconnect = false;
        if (pingTimer) clearInterval(pingTimer);
        if (ws) { try { ws.close(); } catch (e) {} }
    });
    window.addEventListener('pageshow', function(e) {
        if (e.persisted) {
            shouldReconnect = true;
            connect();
        }
    });
})();
</script>