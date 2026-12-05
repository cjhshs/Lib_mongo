<%@ page import="com.library.service.NotificationService, com.library.service.MessageService, com.library.service.ChatService, com.library.db.dbConnect, org.bson.Document, com.mongodb.client.MongoDatabase" %>
<%
    /* Highlight the active admin page with the gold accent (routing unchanged). */
    String currentPath = request.getServletPath();
    String currentPage = "dashboard.jsp";
    if (currentPath != null) {
        int slash = currentPath.lastIndexOf('/');
        currentPage = currentPath.substring(slash + 1);
    }

    long adminUnreadNotifCount = 0;
    long adminUnreadMsgCount = 0;
    long adminUnreadChatCount = 0;
    if (session.getAttribute("alogin") != null) {
        try {
            String adminUsername = (String) session.getAttribute("alogin");
            NotificationService ns = new NotificationService();
            adminUnreadNotifCount = ns.getUnreadCount(adminUsername, "admin");
            MessageService ms = new MessageService();
            adminUnreadMsgCount = ms.getUnreadCount(adminUsername, "admin");
            ChatService cs = new ChatService();
            adminUnreadChatCount = cs.getUnreadCount(adminUsername);
        } catch (Exception ignored) {}
    }
%>
<!-- Admin navbar: same shared white/brand style as the student site (assets/css/style.css) -->
<nav class="navbar navbar-expand-lg navbar-light navbar-library sticky-top px-4 py-3">
    <div class="container">
        <!-- Brand / logo as the main visual focus -->
        <a class="navbar-brand" href="dashboard.jsp" >
            <img class="img-fluid" src="../assets/img/logo1.svg" height="48" width="119" alt="Chris Library" />
            <span class="brand-tag">Admin</span>
        </a>

        <!-- Mobile hamburger (Bootstrap 5): toggles #adminNav below the lg breakpoint -->
        <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#adminNav"
                aria-controls="adminNav" aria-expanded="false" aria-label="Toggle navigation">
            <span class="navbar-toggler-icon"></span>
        </button>

        <div class="collapse navbar-collapse" id="adminNav">
            <ul class="navbar-nav ms-auto mb-2 mb-lg-0 align-items-lg-center">
                <!-- First 6 items shown directly in the navbar on lg+ -->
                <li class="nav-item">
                    <a class="nav-link <%= "dashboard.jsp".equals(currentPage) ? "active" : "" %>" href="dashboard.jsp"><i class="bi bi-speedometer2 me-1"></i>Dashboard</a>
                </li>
                <li class="nav-item dropdown">
                    <a class="nav-link dropdown-toggle" href="#" id="catDropdown" role="button" data-bs-toggle="dropdown" aria-expanded="false">
                        <i class="bi bi-tags me-1"></i>Categories
                    </a>
                    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="catDropdown">
                        <li><a class="dropdown-item" href="add-category.jsp">Add Category</a></li>
                        <li><a class="dropdown-item" href="manage-categories.jsp">Manage Categories</a></li>
                    </ul>
                </li>
                <li class="nav-item dropdown">
                    <a class="nav-link dropdown-toggle" href="#" id="authDropdown" role="button" data-bs-toggle="dropdown" aria-expanded="false">
                        <i class="bi bi-person-lines-fill me-1"></i>Authors
                    </a>
                    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="authDropdown">
                        <li><a class="dropdown-item" href="add-author.jsp">Add Author</a></li>
                        <li><a class="dropdown-item" href="manage-authors.jsp">Manage Authors</a></li>
                    </ul>
                </li>
                <li class="nav-item dropdown">
                    <a class="nav-link dropdown-toggle" href="#" id="bookDropdown" role="button" data-bs-toggle="dropdown" aria-expanded="false">
                        <i class="bi bi-book me-1"></i>Books
                    </a>
                    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="bookDropdown">
                        <li><a class="dropdown-item" href="add-book.jsp">Add Book</a></li>
                        <li><a class="dropdown-item" href="manage-books.jsp">Manage Books</a></li>
                    </ul>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "borrow-requests.jsp".equals(currentPage) ? "active" : "" %>" href="borrow-requests.jsp"><i class="bi bi-inbox me-1"></i>Requests</a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <%= "issued-list.jsp".equals(currentPage) ? "active" : "" %>" href="issued-list.jsp"><i class="bi bi-collection me-1"></i>Loans</a>
                </li>

                <!-- Overflow items: shown in the mobile hamburger, hidden on lg+ (they live in the "More" menu) -->
                <li class="nav-item d-lg-none">
                    <a class="nav-link <%= "inventory.jsp".equals(currentPage) ? "active" : "" %>" href="inventory.jsp"><i class="bi bi-boxes me-1"></i>Inventory</a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link <%= "manage-users.jsp".equals(currentPage) || "edit-user.jsp".equals(currentPage) ? "active" : "" %>" href="manage-users.jsp"><i class="bi bi-people me-1"></i>Users</a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link <%= "loanHistory.jsp".equals(currentPage) ? "active" : "" %>" href="loanHistory.jsp">Reports</a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link <%= "fines.jsp".equals(currentPage) ? "active" : "" %>" href="fines.jsp">Fines</a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link" href="notifications.jsp"><i class="bi bi-bell me-1"></i>Notifications <span class="badge bg-danger ms-1" style="<%= adminUnreadNotifCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadNotifCount > 99 ? "99+" : String.valueOf(adminUnreadNotifCount) %></span></a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link" href="messages.jsp"><i class="bi bi-envelope me-1"></i>Messages <span class="badge bg-primary ms-1" style="<%= adminUnreadMsgCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadMsgCount > 99 ? "99+" : String.valueOf(adminUnreadMsgCount) %></span></a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link" href="chat.jsp"><i class="bi bi-chat-dots me-1"></i>Chat <span class="badge bg-success ms-1" style="<%= adminUnreadChatCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadChatCount > 99 ? "99+" : String.valueOf(adminUnreadChatCount) %></span></a>
                </li>
                <li class="nav-item d-lg-none">
                    <a class="nav-link <%= "change-password.jsp".equals(currentPage) ? "active" : "" %>" href="change-password.jsp"><i class="bi bi-key me-1"></i>Settings</a>
                </li>
                <li class="nav-item d-lg-none mt-2">
                    <a class="btn nav-cta nav-cta-ghost w-100" href="logout.jsp"><i class="bi bi-box-arrow-right me-1"></i>Log Out</a>
                </li>
            </ul>
        </div>

        <!-- "More" hamburger: appears only on lg+ and holds the overflow links -->
        <div class="d-none d-lg-flex align-items-center ms-lg-2">
            <a class="nav-link nav-icon position-relative me-2" href="notifications.jsp" title="Notifications">
                <i class="bi bi-bell"></i>
                <span class="badge rounded-pill bg-danger position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= adminUnreadNotifCount <= 0 ? "display:none;" : "" %>">
                    <%= adminUnreadNotifCount > 99 ? "99+" : String.valueOf(adminUnreadNotifCount) %>
                </span>
            </a>
            <a class="nav-link nav-icon position-relative me-2" href="messages.jsp" title="Messages">
                <i class="bi bi-envelope"></i>
                <span class="badge rounded-pill bg-primary position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= adminUnreadMsgCount <= 0 ? "display:none;" : "" %>">
                    <%= adminUnreadMsgCount > 99 ? "99+" : String.valueOf(adminUnreadMsgCount) %>
                </span>
            </a>
            <a class="nav-link nav-icon position-relative me-2" href="chat.jsp" title="Chat">
                <i class="bi bi-chat-dots"></i>
                <span class="badge rounded-pill bg-success position-absolute top-0 start-100 translate-middle" style="font-size:0.6rem; padding:0.2em 0.45em;<%= adminUnreadChatCount <= 0 ? "display:none;" : "" %>">
                    <%= adminUnreadChatCount > 99 ? "99+" : String.valueOf(adminUnreadChatCount) %>
                </span>
            </a>
            <div class="dropdown">
                <button class="btn nav-cta nav-cta-ghost dropdown-toggle" type="button" id="moreDropdown"
                        data-bs-toggle="dropdown" aria-expanded="false" title="More options" aria-label="More options">
                    <i class="bi bi-list fs-5"></i>
                </button>
                <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="moreDropdown">
                    <li><a class="dropdown-item <%= "inventory.jsp".equals(currentPage) ? "active" : "" %>" href="inventory.jsp"><i class="bi bi-boxes me-2"></i>Inventory</a></li>
                    <li><a class="dropdown-item <%= "manage-users.jsp".equals(currentPage) || "edit-user.jsp".equals(currentPage) ? "active" : "" %>" href="manage-users.jsp"><i class="bi bi-people me-2"></i>Users</a></li>
                    <li><a class="dropdown-item <%= "loanHistory.jsp".equals(currentPage) ? "active" : "" %>" href="loanHistory.jsp"><i class="bi bi-clock-history me-2"></i>Reports</a></li>
                    <li><a class="dropdown-item <%= "fines.jsp".equals(currentPage) ? "active" : "" %>" href="fines.jsp"><i class="bi bi-cash-coin me-2"></i>Fines</a></li>
                    <li><a class="dropdown-item" href="notifications.jsp"><i class="bi bi-bell me-2"></i>Notifications <span class="badge bg-danger ms-1" style="<%= adminUnreadNotifCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadNotifCount > 99 ? "99+" : String.valueOf(adminUnreadNotifCount) %></span></a></li>
                    <li><a class="dropdown-item" href="messages.jsp"><i class="bi bi-envelope me-2"></i>Messages <span class="badge bg-primary ms-1" style="<%= adminUnreadMsgCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadMsgCount > 99 ? "99+" : String.valueOf(adminUnreadMsgCount) %></span></a></li>
                    <li><a class="dropdown-item" href="chat.jsp"><i class="bi bi-chat-dots me-2"></i>Chat <span class="badge bg-success ms-1" style="<%= adminUnreadChatCount <= 0 ? "display:none;" : "" %>"><%= adminUnreadChatCount > 99 ? "99+" : String.valueOf(adminUnreadChatCount) %></span></a></li>
                    <li><hr class="dropdown-divider" /></li>
                    <li><a class="dropdown-item" href="change-password.jsp"><i class="bi bi-key me-2"></i>Settings</a></li>
                    <li><a class="dropdown-item text-danger" href="logout.jsp"><i class="bi bi-box-arrow-right me-2"></i>Log Out</a></li>
                </ul>
            </div>
        </div>
    </div>
</nav>
<script>
(function() {
    var pollTimer = setInterval(function() {
        if (typeof jQuery === 'undefined') return;
        clearInterval(pollTimer);
        function updateBadges() {
            jQuery.get('../notifications/count', function(resp) {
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
            jQuery.get('../messages/count', function(resp) {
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
            jQuery.get('../chat/count', function(resp) {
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
        var adminUser = '<%= session.getAttribute("alogin") != null ? session.getAttribute("alogin") : "" %>';
        if (adminUser) {
            CallManager.init(adminUser, 'admin', adminUser);
        }
    })();
</script>
<%
    String adminLogin = (String) session.getAttribute("alogin");
    String adminWsName = adminLogin != null ? adminLogin : "";
    if (!adminWsName.isEmpty()) {
        try {
            MongoDatabase aDb = dbConnect.getDatabase();
            Document aDoc = aDb.getCollection("admin").find(new Document("username", adminLogin)).first();
            String full = aDoc != null ? aDoc.getString("fullName") : null;
            if (full != null && !full.trim().isEmpty()) adminWsName = full;
        } catch (Exception ignored) {}
    }
%>
<script>
(function() {
    var adminLogin = '<%= adminLogin != null ? adminLogin : "" %>';
    if (!adminLogin) return;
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
            if (this.connected()) { fn(); return; }
            if (ws && ws.readyState === WebSocket.CONNECTING) {
                ws.addEventListener('open', function one() {
                    ws.removeEventListener('open', one);
                    fn();
                });
                return;
            }
            var self = this;
            var t = setInterval(function() {
                if (self.connected()) { clearInterval(t); fn(); }
            }, 500);
        },
        send: function(obj) {
            if (this.connected()) { ws.send(JSON.stringify(obj)); return true; }
            return false;
        },
        onMessage: function(fn) { listeners.push(fn); },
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
                      encodeURIComponent(adminLogin) + '/' + encodeURIComponent('admin') + '/' + encodeURIComponent('<%= adminWsName %>');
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