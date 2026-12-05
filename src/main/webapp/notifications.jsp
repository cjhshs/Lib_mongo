<%@ page import="com.library.service.NotificationService, com.library.model.Notification, java.util.List, java.text.SimpleDateFormat" %>
<%
    if (session.getAttribute("login") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    String userId = (String) session.getAttribute("stdid");
    String userType = (String) session.getAttribute("userType");
    if (userType == null) userType = "student";

    NotificationService ns = new NotificationService();
    List<Notification> notifications = ns.getNotificationsForUser(userId, userType, 100);
    long unreadCount = ns.getUnreadCount(userId, userType);
    SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Notifications</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <div class="d-flex align-items-center justify-content-between mb-4">
                <h4 class="header-line mb-0"><i class="bi bi-bell me-2"></i>Notifications</h4>
                <div>
                    <% if (unreadCount > 0) { %>
                    <button class="btn btn-outline-primary btn-sm" onclick="markAllRead()">
                        <i class="bi bi-check-all me-1"></i>Mark all as read
                    </button>
                    <% } %>
                </div>
            </div>

            <% if (notifications.isEmpty()) { %>
            <div class="card">
                <div class="card-body text-center py-5">
                    <i class="bi bi-bell-slash" style="font-size: 3rem; color: var(--cl-muted);"></i>
                    <p class="mt-3 text-muted">No notifications yet.</p>
                </div>
            </div>
            <% } else { %>
            <div class="card">
                <div class="list-group list-group-flush" id="notifList">
                    <% for (Notification n : notifications) { %>
                    <div class="list-group-item list-group-item-action d-flex align-items-start notif-item <%= "UNREAD".equals(n.getStatus().name()) ? "bg-light" : "" %>"
                         data-id="<%= n.getId() %>" data-type="<%= n.getType().name() %>" data-related="<%= n.getRelatedId() != null ? n.getRelatedId() : "" %>" onclick="handleNotifClick(this)">
                        <div class="me-3 mt-1">
                            <% if ("EMAIL".equals(n.getType().name())) { %>
                                <i class="bi bi-envelope-fill text-primary" style="font-size:1.2rem;"></i>
                            <% } else if ("MESSAGE".equals(n.getType().name())) { %>
                                <i class="bi bi-chat-left-text-fill text-info" style="font-size:1.2rem;"></i>
                            <% } else if ("CHAT".equals(n.getType().name())) { %>
                                <i class="bi bi-chat-dots-fill text-success" style="font-size:1.2rem;"></i>
                            <% } else if ("CALL".equals(n.getType().name())) { %>
                                <i class="bi bi-telephone-fill text-warning" style="font-size:1.2rem;"></i>
                            <% } else { %>
                                <i class="bi bi-info-circle-fill text-secondary" style="font-size:1.2rem;"></i>
                            <% } %>
                        </div>
                        <div class="flex-grow-1">
                            <div class="d-flex justify-content-between align-items-start">
                                <h6 class="mb-1 fw-semibold <%= "UNREAD".equals(n.getStatus().name()) ? "text-dark" : "text-muted" %>">
                                    <%= n.getTitle() %>
                                </h6>
                                <small class="text-muted ms-2" style="white-space:nowrap;"><%= n.getCreatedAt() != null ? sdf.format(n.getCreatedAt()) : "" %></small>
                            </div>
                            <p class="mb-1 <%= "UNREAD".equals(n.getStatus().name()) ? "text-dark" : "text-muted" %>" style="font-size:0.9rem;">
                                <%= n.getMessage() %>
                            </p>
                            <% if ("UNREAD".equals(n.getStatus().name())) { %>
                            <span class="badge bg-primary">New</span>
                            <% } %>
                        </div>
                    </div>
                    <% } %>
                </div>
            </div>
            <% } %>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        function handleNotifClick(el) {
            var id = el.getAttribute('data-id');
            var type = el.getAttribute('data-type') || '';
            var related = el.getAttribute('data-related') || '';
            if (el.classList.contains('bg-light')) {
                $.post('notifications/read', {id: id}, function(resp) {
                    if (resp.success) {
                        el.classList.remove('bg-light');
                        var badge = el.querySelector('.badge.bg-primary');
                        if (badge) badge.remove();
                        updateNotifBadge();
                        navigateNotif(type, related);
                    }
                }, 'json');
            } else {
                navigateNotif(type, related);
            }
        }

        function navigateNotif(type, related) {
            if (type === 'MESSAGE') { location.href = 'messages.jsp'; }
            else if (type === 'CHAT' || type === 'CALL') { location.href = 'chat.jsp'; }
            else if (type === 'SYSTEM' && related) { location.href = 'issued-books.jsp'; }
        }

        function markAllRead() {
            $.post('notifications/read-all', function(resp) {
                if (resp.success) {
                    $('.notif-item.bg-light').removeClass('bg-light');
                    $('.notif-item .badge.bg-primary').remove();
                    updateNotifBadge();
                }
            }, 'json');
        }

        function updateNotifBadge() {
            $.get('notifications/count', function(resp) {
                var badges = document.querySelectorAll('.badge.bg-danger');
                badges.forEach(function(badge) {
                    if (resp.count > 0) {
                        badge.textContent = resp.count > 99 ? '99+' : resp.count;
                        badge.style.display = '';
                    } else {
                        badge.style.display = 'none';
                    }
                });
            }, 'json');
        }
    </script>
</body>
</html>
