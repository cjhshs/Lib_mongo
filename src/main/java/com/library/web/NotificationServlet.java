package com.library.web;

import com.library.model.Notification;
import com.library.service.NotificationService;
import org.bson.types.ObjectId;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.io.PrintWriter;
import java.text.SimpleDateFormat;
import java.util.List;

/**
 * Servlet handling notification AJAX requests and page navigation.
 * Endpoints:
 *   GET  /notifications          - View notifications page
 *   GET  /notifications/count    - Get unread count (JSON)
 *   GET  /notifications/list     - Get notifications list (JSON)
 *   POST /notifications/read     - Mark notification as read
 *   POST /notifications/read-all - Mark all as read
 *   POST /notifications/delete   - Delete a notification
 */
@WebServlet(urlPatterns = {"/notifications", "/notifications/count", "/notifications/list",
        "/notifications/read", "/notifications/read-all", "/notifications/delete"})
public class NotificationServlet extends HttpServlet {

    private final NotificationService notificationService = new NotificationService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String path = request.getServletPath();

        boolean isUser = session != null && session.getAttribute("login") != null;
        boolean isAdmin = session != null && session.getAttribute("alogin") != null;

        if (!isUser && !isAdmin) {
            if ("/notifications/count".equals(path) || "/notifications/list".equals(path)) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                return;
            }
            response.sendRedirect(request.getContextPath() + "/index.jsp");
            return;
        }

        String userId;
        String userType;
        if (isAdmin) {
            userId = (String) session.getAttribute("alogin");
            userType = "admin";
        } else {
            userId = (String) session.getAttribute("stdid");
            userType = (String) session.getAttribute("userType");
            if (userType == null) userType = "student";
        }

        if ("/notifications/count".equals(path)) {
            long count = notificationService.getUnreadCount(userId, userType);
            response.setContentType("application/json");
            PrintWriter out = response.getWriter();
            out.print("{\"count\":" + count + "}");
            out.flush();
            return;
        }

        if ("/notifications/list".equals(path)) {
            String limitParam = request.getParameter("limit");
            int limit = 20;
            try {
                if (limitParam != null) limit = Integer.parseInt(limitParam);
            } catch (NumberFormatException ignored) {}

            List<Notification> notifications = notificationService.getNotificationsForUser(userId, userType, limit);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");

            response.setContentType("application/json");
            PrintWriter out = response.getWriter();
            out.print("[");
            for (int i = 0; i < notifications.size(); i++) {
                Notification n = notifications.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"id\":\"" + n.getId() + "\",");
                out.print("\"title\":\"" + escapeJson(n.getTitle()) + "\",");
                out.print("\"message\":\"" + escapeJson(n.getMessage()) + "\",");
                out.print("\"type\":\"" + n.getType() + "\",");
                out.print("\"status\":\"" + n.getStatus() + "\",");
                out.print("\"senderUserId\":\"" + escapeJson(n.getSenderUserId()) + "\",");
                out.print("\"senderType\":\"" + escapeJson(n.getSenderType()) + "\",");
                out.print("\"relatedId\":\"" + escapeJson(n.getRelatedId() != null ? n.getRelatedId() : "") + "\",");
                out.print("\"createdAt\":\"" + (n.getCreatedAt() != null ? sdf.format(n.getCreatedAt()) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        // Default: show notifications page
        if (isAdmin) {
            request.getRequestDispatcher("/admin/notifications.jsp").forward(request, response);
        } else {
            request.getRequestDispatcher("/notifications.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String path = request.getServletPath();

        boolean isUser = session != null && session.getAttribute("login") != null;
        boolean isAdmin = session != null && session.getAttribute("alogin") != null;

        if (!isUser && !isAdmin) {
            response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }

        String userId;
        String userType;
        if (isAdmin) {
            userId = (String) session.getAttribute("alogin");
            userType = "admin";
        } else {
            userId = (String) session.getAttribute("stdid");
            userType = (String) session.getAttribute("userType");
            if (userType == null) userType = "student";
        }

        response.setContentType("application/json");
        PrintWriter out = response.getWriter();

        if ("/notifications/read".equals(path)) {
            String notificationId = request.getParameter("id");
            if (notificationId == null || notificationId.isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Missing notification ID\"}");
                out.flush();
                return;
            }
            boolean success = notificationService.markAsRead(notificationId, userId);
            out.print("{\"success\":" + success + "}");
            out.flush();
            return;
        }

        if ("/notifications/read-all".equals(path)) {
            int count = notificationService.markAllAsRead(userId, userType);
            out.print("{\"success\":true,\"count\":" + count + "}");
            out.flush();
            return;
        }

        if ("/notifications/delete".equals(path)) {
            String notificationId = request.getParameter("id");
            if (notificationId == null || notificationId.isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Missing notification ID\"}");
                out.flush();
                return;
            }
            boolean success = notificationService.delete(notificationId, userId);
            out.print("{\"success\":" + success + "}");
            out.flush();
            return;
        }

        out.print("{\"success\":false,\"error\":\"Unknown action\"}");
        out.flush();
    }

    private String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t");
    }
}
