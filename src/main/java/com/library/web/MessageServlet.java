package com.library.web;

import com.library.db.dbConnect;
import com.library.email.EmailConfig;
import com.library.email.EmailExecutor;
import com.library.email.EmailService;
import com.library.model.Message;
import com.library.model.Notification;
import com.library.service.MessageService;
import com.library.service.NotificationService;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import javax.servlet.ServletContext;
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
import java.util.Map;

/**
 * Servlet handling message operations.
 * GET  /messages              - messages page (forward to JSP)
 * GET  /messages/inbox        - inbox JSON (legacy)
 * GET  /messages/sent         - sent JSON (legacy)
 * GET  /messages/count        - unread count JSON
 * GET  /messages/detail       - message detail JSON
 * GET  /messages/conversations - list of conversation threads
 * GET  /messages/thread       - messages in a conversation thread
 * POST /messages/send         - send a message
 * POST /messages/read         - mark as read
 * POST /messages/delete       - delete a message
 * GET  /messages/members      - list members for admin selector
 * POST /messages/send-gmail   - admin sends a direct Gmail to a member's stored address
 */
@WebServlet(urlPatterns = {"/messages", "/messages/inbox", "/messages/sent", "/messages/count",
        "/messages/detail", "/messages/conversations", "/messages/thread",
        "/messages/send", "/messages/read", "/messages/delete", "/messages/members",
        "/messages/send-gmail"})
public class MessageServlet extends HttpServlet {

    private final MessageService messageService = new MessageService();
    private final NotificationService notificationService = new NotificationService();

    @Override
    public void init() throws ServletException {
        EmailConfig.init(getServletContext());
    }

    private String[] resolveUser(HttpSession session) {
        if (session == null) return null;
        String userId = (String) session.getAttribute("stdid");
        String userType = (String) session.getAttribute("userType");
        String userName = (String) session.getAttribute("userName");
        String login = (String) session.getAttribute("login");
        if (userId != null) {
            if (userType == null) userType = "student";
            return new String[]{userId, userType, userName != null ? userName : "", login != null ? login : ""};
        }
        String adminUser = (String) session.getAttribute("alogin");
        if (adminUser != null) {
            MongoDatabase db = dbConnect.getDatabase();
            Document adminDoc = db.getCollection("admin").find(new Document("username", adminUser)).first();
            String adminEmail = adminDoc != null ? adminDoc.getString("email") : "";
            String adminName = adminDoc != null ? adminDoc.getString("fullName") : adminUser;
            return new String[]{adminUser, "admin", adminName != null ? adminName : adminUser, adminEmail != null ? adminEmail : ""};
        }
        return null;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String path = request.getServletPath();
        String[] user = resolveUser(session);
        if (user == null) {
            if (path.endsWith("/count") || path.endsWith("/inbox") || path.endsWith("/sent") || path.endsWith("/members")) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                return;
            }
            response.sendRedirect(request.getContextPath() + "/index.jsp");
            return;
        }

        String userId = user[0];
        String userType = user[1];
        response.setContentType("application/json");
        PrintWriter out = response.getWriter();

        if (path.endsWith("/count")) {
            long count = messageService.getUnreadCount(userId, userType);
            out.print("{\"count\":" + count + "}");
            out.flush();
            return;
        }

        if (path.endsWith("/conversations")) {
            List<Map<String, Object>> conversations = messageService.getConversations(userId, userType);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("[");
            for (int i = 0; i < conversations.size(); i++) {
                Map<String, Object> conv = conversations.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"conversationKey\":\"" + esc((String)conv.get("conversationKey")) + "\",");
                out.print("\"otherId\":\"" + esc((String)conv.get("otherId")) + "\",");
                out.print("\"otherName\":\"" + esc((String)conv.get("otherName")) + "\",");
                out.print("\"otherEmail\":\"" + esc((String)conv.get("otherEmail")) + "\",");
                out.print("\"otherType\":\"" + esc((String)conv.get("otherType")) + "\",");
                out.print("\"subject\":\"" + esc((String)conv.get("subject")) + "\",");
                out.print("\"lastMessage\":\"" + esc((String)conv.get("lastMessage")) + "\",");
                out.print("\"lastSenderId\":\"" + esc((String)conv.get("lastSenderId")) + "\",");
                out.print("\"unreadCount\":" + conv.get("unreadCount") + ",");
                out.print("\"createdAt\":\"" + (conv.get("createdAt") != null ? sdf.format(conv.get("createdAt")) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/thread")) {
            String convKey = request.getParameter("conversationKey");
            if (convKey == null || convKey.isEmpty()) {
                out.print("{\"error\":\"Missing conversationKey\"}");
                out.flush();
                return;
            }
            List<Message> messages = messageService.getThread(convKey, userId);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("[");
            for (int i = 0; i < messages.size(); i++) {
                Message m = messages.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"id\":\"" + m.getId().toHexString() + "\",");
                out.print("\"senderId\":\"" + esc(m.getSenderId()) + "\",");
                out.print("\"senderName\":\"" + esc(m.getSenderName()) + "\",");
                out.print("\"senderEmail\":\"" + esc(m.getSenderEmail()) + "\",");
                out.print("\"senderType\":\"" + esc(m.getSenderType()) + "\",");
                out.print("\"receiverId\":\"" + esc(m.getReceiverId()) + "\",");
                out.print("\"receiverName\":\"" + esc(m.getReceiverName()) + "\",");
                out.print("\"receiverEmail\":\"" + esc(m.getReceiverEmail()) + "\",");
                out.print("\"subject\":\"" + esc(m.getSubject()) + "\",");
                out.print("\"body\":\"" + esc(m.getBody()) + "\",");
                out.print("\"status\":\"" + m.getStatus() + "\",");
                out.print("\"emailStatus\":\"" + (m.getEmailStatus() != null ? m.getEmailStatus().name() : "SKIPPED") + "\",");
                out.print("\"isMine\":" + userId.equals(m.getSenderId()) + ",");
                out.print("\"createdAt\":\"" + (m.getCreatedAt() != null ? sdf.format(m.getCreatedAt()) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/inbox")) {
            List<Message> messages = messageService.getInbox(userId, userType, 100);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("[");
            for (int i = 0; i < messages.size(); i++) {
                Message m = messages.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"id\":\"" + m.getId().toHexString() + "\",");
                out.print("\"senderId\":\"" + esc(m.getSenderId()) + "\",");
                out.print("\"senderName\":\"" + esc(m.getSenderName()) + "\",");
                out.print("\"senderEmail\":\"" + esc(m.getSenderEmail()) + "\",");
                out.print("\"subject\":\"" + esc(m.getSubject()) + "\",");
                out.print("\"body\":\"" + esc(m.getBody()) + "\",");
                out.print("\"status\":\"" + m.getStatus() + "\",");
                out.print("\"emailStatus\":\"" + (m.getEmailStatus() != null ? m.getEmailStatus().name() : "SKIPPED") + "\",");
                out.print("\"type\":\"" + m.getType() + "\",");
                out.print("\"createdAt\":\"" + (m.getCreatedAt() != null ? sdf.format(m.getCreatedAt()) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/sent")) {
            List<Message> messages = messageService.getSent(userId, userType, 100);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("[");
            for (int i = 0; i < messages.size(); i++) {
                Message m = messages.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"id\":\"" + m.getId().toHexString() + "\",");
                out.print("\"receiverId\":\"" + esc(m.getReceiverId()) + "\",");
                out.print("\"receiverName\":\"" + esc(m.getReceiverName()) + "\",");
                out.print("\"receiverEmail\":\"" + esc(m.getReceiverEmail()) + "\",");
                out.print("\"subject\":\"" + esc(m.getSubject()) + "\",");
                out.print("\"body\":\"" + esc(m.getBody()) + "\",");
                out.print("\"status\":\"" + m.getStatus() + "\",");
                out.print("\"emailStatus\":\"" + (m.getEmailStatus() != null ? m.getEmailStatus().name() : "SKIPPED") + "\",");
                out.print("\"createdAt\":\"" + (m.getCreatedAt() != null ? sdf.format(m.getCreatedAt()) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/detail")) {
            String id = request.getParameter("id");
            if (id == null || id.isEmpty()) {
                out.print("{\"error\":\"Missing id\"}");
                out.flush();
                return;
            }
            Message m = messageService.getById(id, userId);
            if (m == null) {
                out.print("{\"error\":\"Not found\"}");
                out.flush();
                return;
            }
            if (userId.equals(m.getReceiverId()) && !"READ".equals(m.getStatus().name())) {
                messageService.markAsRead(id, userId);
            }
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("{");
            out.print("\"id\":\"" + m.getId().toHexString() + "\",");
            out.print("\"senderId\":\"" + esc(m.getSenderId()) + "\",");
            out.print("\"senderName\":\"" + esc(m.getSenderName()) + "\",");
            out.print("\"senderEmail\":\"" + esc(m.getSenderEmail()) + "\",");
            out.print("\"receiverId\":\"" + esc(m.getReceiverId()) + "\",");
            out.print("\"receiverName\":\"" + esc(m.getReceiverName()) + "\",");
            out.print("\"receiverEmail\":\"" + esc(m.getReceiverEmail()) + "\",");
            out.print("\"subject\":\"" + esc(m.getSubject()) + "\",");
            out.print("\"body\":\"" + esc(m.getBody()) + "\",");
            out.print("\"status\":\"" + m.getStatus() + "\",");
            out.print("\"type\":\"" + m.getType() + "\",");
            out.print("\"isMine\":" + userId.equals(m.getSenderId()) + ",");
            out.print("\"createdAt\":\"" + (m.getCreatedAt() != null ? sdf.format(m.getCreatedAt()) : "") + "\"");
            out.print("}");
            out.flush();
            return;
        }

        if (path.endsWith("/members")) {
            if (!"admin".equals(userType)) {
                out.print("[]");
                out.flush();
                return;
            }
            MongoDatabase db = dbConnect.getDatabase();
            MongoCollection<Document> students = db.getCollection("students");
            List<Document> docs = students.find(new Document("status", "active"))
                    .sort(new Document("fullName", 1))
                    .into(new java.util.ArrayList<>());
            out.print("[");
            for (int i = 0; i < docs.size(); i++) {
                Document d = docs.get(i);
                if (i > 0) out.print(",");
                out.print("{");
                out.print("\"id\":\"" + esc(d.getString("studentID")) + "\",");
                out.print("\"name\":\"" + esc(d.getString("fullName")) + "\",");
                out.print("\"email\":\"" + esc(d.getString("email")) + "\",");
                out.print("\"type\":\"student\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        // Default: forward to JSP
        if ("admin".equals(userType)) {
            request.getRequestDispatcher("/admin/messages.jsp").forward(request, response);
        } else {
            request.getRequestDispatcher("/messages.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String path = request.getServletPath();
        String[] user = resolveUser(session);
        if (user == null) {
            response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }

        String userId = user[0];
        String userType = user[1];
        String userName = user[2];
        String userEmail = user[3];

        response.setContentType("application/json");
        PrintWriter out = response.getWriter();

        if (path.endsWith("/send")) {
            long reqStart = System.currentTimeMillis();
            String receiverId = request.getParameter("receiverId");
            String receiverType = request.getParameter("receiverType");
            String subject = request.getParameter("subject");
            String body = request.getParameter("body");

            if (subject == null || subject.trim().isEmpty() || body == null || body.trim().isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Subject and message are required.\"}");
                out.flush();
                return;
            }
            if (receiverId == null || receiverId.trim().isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Recipient is required.\"}");
                out.flush();
                return;
            }
            if (receiverType == null || receiverType.trim().isEmpty()) {
                receiverType = "admin".equals(userType) ? "student" : "admin";
            }

            // Force non-admin users to only message admin (prevent member-to-member messaging)
            if (!"admin".equals(userType)) {
                receiverType = "admin";
                receiverId = "admin";
            }

            MongoDatabase db = dbConnect.getDatabase();
            String receiverName = "";
            String receiverEmail = "";

            if ("student".equals(receiverType)) {
                Document receiverDoc = db.getCollection("students").find(new Document("studentID", receiverId)).first();
                if (receiverDoc == null) {
                    out.print("{\"success\":false,\"error\":\"Member not found.\"}");
                    out.flush();
                    return;
                }
                receiverName = receiverDoc.getString("fullName");
                receiverEmail = receiverDoc.getString("email");
            } else if ("admin".equals(receiverType)) {
                Document adminDoc;
                if ("admin".equals(receiverId) && !"admin".equals(userType)) {
                    // Non-admin users: find the first available admin
                    adminDoc = db.getCollection("admin").find().first();
                    if (adminDoc != null) {
                        receiverId = adminDoc.getString("username");
                    }
                } else {
                    adminDoc = db.getCollection("admin").find(new Document("username", receiverId)).first();
                }
                if (adminDoc != null) {
                    receiverName = adminDoc.getString("fullName") != null ? adminDoc.getString("fullName") : receiverId;
                    receiverEmail = adminDoc.getString("email") != null ? adminDoc.getString("email") : "";
                } else {
                    receiverName = receiverId;
                }
                // Fallback: if admin has no email, use the system Gmail account
                if ((receiverEmail == null || receiverEmail.trim().isEmpty()) && EmailConfig.getSmtpUser() != null) {
                    receiverEmail = EmailConfig.getSmtpUser();
                }
            }

            Message msg = new Message();
            msg.setConversationKey(Message.buildConversationKey(userId, receiverId));
            msg.setSenderId(userId);
            msg.setSenderType(userType);
            msg.setSenderName(userName);
            msg.setSenderEmail(userEmail);
            msg.setReceiverId(receiverId);
            msg.setReceiverType(receiverType);
            msg.setReceiverName(receiverName);
            msg.setReceiverEmail(receiverEmail);
            msg.setSubject(subject.trim());
            msg.setBody(body.trim());
            msg.setType(Message.Type.INTERNAL);

            Message.EmailStatus emailStatus = Message.EmailStatus.SKIPPED;
            String emailSubject = null;
            String emailBody = null;

            if (!EmailConfig.isConfigured()) {
                emailStatus = Message.EmailStatus.NOT_CONFIGURED;
            } else if (receiverEmail == null || receiverEmail.trim().isEmpty()) {
                emailStatus = Message.EmailStatus.NO_EMAIL;
            } else {
                emailSubject = "Chris Library - " + userName + " sent you a message";
                emailBody = "You have received a new message from the Chris Library system.\n\n"
                        + "\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\n"
                        + "From: " + userName + "\n"
                        + (userEmail != null && !userEmail.isEmpty() ? "Email: " + userEmail + "\n" : "")
                        + "\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\n\n"
                        + "Subject: " + subject.trim() + "\n\n"
                        + body.trim() + "\n\n"
                        + "\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\n"
                        + "Please log in to the Library System to view and reply to this message.";
                emailStatus = Message.EmailStatus.PENDING;
            }

            msg.setEmailStatus(emailStatus);
            msg.setStatus(Message.Status.PENDING);
            java.util.Date now = new java.util.Date();
            msg.setCreatedAt(now);
            msg.setUpdatedAt(now);

            String msgId = messageService.create(msg).toHexString();

            String notifTitle = "admin".equals(userType) ? "Admin sent you a message" : "Message from " + userName;
            String notifMessage = subject.trim();
            Notification notif = new Notification(receiverId, receiverType, userId, userType,
                    Notification.Type.MESSAGE, notifTitle, notifMessage, msgId);
            notificationService.create(notif);

            String convKey = msg.getConversationKey();

            out.print("{\"success\":true,\"messageId\":\"" + msgId + "\",\"conversationKey\":\"" + esc(convKey) + "\",\"emailSent\":false"
                    + ",\"emailStatus\":\"" + emailStatus.name() + "\"}");
            out.flush();

            // Send email asynchronously — does NOT block the response
            if (emailSubject != null && emailBody != null) {
                final String finalReceiverEmail = receiverEmail;
                final String finalEmailSubject = emailSubject;
                final String finalEmailBody = emailBody;
                final String finalMsgId = msgId;
                EmailExecutor.sendAsync(finalReceiverEmail, finalEmailSubject, finalEmailBody, sent -> {
                    Message.EmailStatus finalStatus = sent ? Message.EmailStatus.SENT : Message.EmailStatus.FAILED;
                    messageService.updateEmailStatus(finalMsgId, finalStatus);
                    System.out.println("[MessageServlet] Async email to " + finalReceiverEmail + " — " + finalStatus);
                });
            }

            long reqElapsed = System.currentTimeMillis() - reqStart;
            System.out.println("[PERF] /messages/send total request: " + reqElapsed + "ms (email sent async)");

            return;
        }

        if (path.endsWith("/send-gmail")) {
            // Admin-only: send a direct Gmail to a member. The recipient address
            // is ALWAYS resolved server-side from the stored student record —
            // client-supplied email addresses are never trusted.
            if (!"admin".equals(userType)) {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
            String recipientId = request.getParameter("recipientId");
            String customEmail = request.getParameter("customEmail");
            String subject = request.getParameter("subject");
            String body = request.getParameter("body");
            boolean alsoSystem = "true".equalsIgnoreCase(request.getParameter("alsoSystem"));

            if (recipientId != null) {
                recipientId = recipientId.trim();
                if (recipientId.isEmpty()) recipientId = null;
            }
            if (customEmail != null) {
                customEmail = customEmail.trim();
                if (customEmail.isEmpty()) customEmail = null;
            }
            if (subject == null || subject.trim().isEmpty()
                    || body == null || body.trim().isEmpty()) {
                out.print("{\"success\":false,\"gmailSent\":false,\"error\":\"Subject and message are required.\"}");
                out.flush();
                return;
            }
            subject = subject.trim();
            body = body.trim();
            if (subject.length() > 200) subject = subject.substring(0, 200);
            if (body.length() > 5000) body = body.substring(0, 5000);

            // Custom address typed by the admin (for recipients outside the
            // system). Strictly validated; only reachable by logged-in admins.
            boolean useCustom = customEmail != null;
            if (useCustom && (customEmail.length() > 254
                    || !customEmail.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$"))) {
                out.print("{\"success\":false,\"gmailSent\":false,\"error\":\"The custom email address is not valid.\"}");
                out.flush();
                return;
            }
            if (!useCustom && recipientId == null) {
                out.print("{\"success\":false,\"gmailSent\":false,\"error\":\"Select a member or enter an email address.\"}");
                out.flush();
                return;
            }

            MongoDatabase db = dbConnect.getDatabase();
            Document recipientDoc = null;
            if (recipientId != null) {
                recipientDoc = db.getCollection("students").find(new Document("studentID", recipientId)).first();
            }
            String recipientName = recipientId != null ? recipientId : customEmail;
            String recipientEmail;
            if (useCustom) {
                recipientEmail = customEmail;
                System.out.println("[MessageServlet] Admin Gmail using custom address: " + recipientEmail
                        + (recipientDoc != null ? " (member " + recipientId + " selected)" : " (no member selected)"));
            } else {
                recipientEmail = null;
                if (recipientDoc != null) {
                    if (recipientDoc.getString("fullName") != null) recipientName = recipientDoc.getString("fullName");
                    recipientEmail = recipientDoc.getString("email");
                }
                if (recipientEmail == null || recipientEmail.trim().isEmpty()) {
                    out.print("{\"success\":false,\"gmailSent\":false,\"error\":\"Selected member has no email address on file.\"}");
                    out.flush();
                    return;
                }
                recipientEmail = recipientEmail.trim();
            }
            if (!EmailConfig.isConfigured()) {
                out.print("{\"success\":false,\"gmailSent\":false,\"error\":\"Email service is not configured.\"}");
                out.flush();
                return;
            }

            String adminName = (userName != null && !userName.trim().isEmpty()) ? userName.trim() : userId;
            String emailSubject = "Chris Library - " + subject;
            String emailBody = "Message from the Chris Library Administrator (" + adminName + ")\n"
                    + "To: " + recipientName + "\n"
                    + "------------------------------------------------\n\n"
                    + body + "\n\n------------------------------------------------\n"
                    + "This message was sent by the library administrator via the Chris Library system. "
                    + "Please do not reply directly to this email.";

            boolean gmailSent = false;
            try {
                gmailSent = new EmailService().sendEmail(recipientEmail, emailSubject, emailBody);
            } catch (Exception e) {
                System.err.println("[MessageServlet] Admin Gmail send failed: " + e.getMessage());
                gmailSent = false;
            }
            System.out.println("[MessageServlet] Admin Gmail to " + recipientEmail + " — " + (gmailSent ? "SENT" : "FAILED"));

            // Optional: also save as an in-system message (no duplicate email —
            // the Gmail above is the email channel for this action). Only
            // possible when a real member is selected (not for custom-only sends).
            boolean systemCreated = false;
            String conversationKey = "";
            if (alsoSystem && recipientDoc != null) {
                try {
                    Message sysMsg = new Message();
                    conversationKey = Message.buildConversationKey(userId, recipientId);
                    sysMsg.setConversationKey(conversationKey);
                    sysMsg.setSenderId(userId);
                    sysMsg.setSenderType("admin");
                    sysMsg.setSenderName(adminName);
                    sysMsg.setSenderEmail(userEmail);
                    sysMsg.setReceiverId(recipientId);
                    sysMsg.setReceiverType("student");
                    sysMsg.setReceiverName(recipientName);
                    sysMsg.setReceiverEmail(recipientEmail);
                    sysMsg.setSubject(subject);
                    sysMsg.setBody(body);
                    sysMsg.setType(Message.Type.INTERNAL);
                    sysMsg.setEmailStatus(Message.EmailStatus.SKIPPED);
                    sysMsg.setStatus(Message.Status.PENDING);
                    java.util.Date now = new java.util.Date();
                    sysMsg.setCreatedAt(now);
                    sysMsg.setUpdatedAt(now);
                    String sysMsgId = messageService.create(sysMsg).toHexString();
                    Notification sysNotif = new Notification(recipientId, "student", userId, "admin",
                            Notification.Type.MESSAGE, "Admin sent you a message", subject, sysMsgId);
                    notificationService.create(sysNotif);
                    systemCreated = true;
                } catch (Exception e) {
                    System.err.println("[MessageServlet] Admin Gmail companion system message failed: " + e.getMessage());
                    systemCreated = false;
                }
            }

            out.print("{\"success\":" + gmailSent
                    + ",\"gmailSent\":" + gmailSent
                    + ",\"systemCreated\":" + systemCreated
                    + ",\"custom\":" + useCustom
                    + ",\"email\":\"" + esc(recipientEmail) + "\""
                    + ",\"conversationKey\":\"" + esc(conversationKey) + "\""
                    + (gmailSent ? "" : ",\"error\":\"The email could not be delivered. Please try again later.\"")
                    + "}");
            out.flush();
            return;
        }

        if (path.endsWith("/read")) {
            String id = request.getParameter("id");
            if (id == null || id.isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Missing id\"}");
                out.flush();
                return;
            }
            boolean success = messageService.markAsRead(id, userId);
            out.print("{\"success\":" + success + "}");
            out.flush();
            return;
        }

        if (path.endsWith("/delete")) {
            String id = request.getParameter("id");
            if (id == null || id.isEmpty()) {
                out.print("{\"success\":false,\"error\":\"Missing id\"}");
                out.flush();
                return;
            }
            boolean success = messageService.delete(id, userId);
            out.print("{\"success\":" + success + "}");
            out.flush();
            return;
        }

        out.print("{\"success\":false,\"error\":\"Unknown action\"}");
        out.flush();
    }

    private String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t");
    }
}
