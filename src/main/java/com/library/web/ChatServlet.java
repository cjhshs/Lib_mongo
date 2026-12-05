package com.library.web;

import com.library.chat.ChatWebSocket;
import com.library.db.dbConnect;
import com.library.model.ChatMessage;
import com.library.service.ChatService;
import com.library.service.MessageService;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.io.PrintWriter;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Servlet for chat REST API endpoints.
 * GET  /chat                    - chat page
 * GET  /chat/conversations      - list conversations JSON
 * GET  /chat/messages           - messages for conversation JSON
 * POST /chat/conversation       - create/get conversation with another user
 * GET  /chat/members            - list all members for starting chat
 * GET  /chat/online             - get online user IDs
 * GET  /chat/count              - unread chat count
 */
@WebServlet(urlPatterns = {"/chat", "/chat/conversations", "/chat/messages", "/chat/conversation",
        "/chat/members", "/chat/online", "/chat/count"})
public class ChatServlet extends HttpServlet {

    private final ChatService chatService = new ChatService();
    private final MessageService messageService = new MessageService();

    private String[] resolveUser(HttpSession session) {
        if (session == null) return null;
        String userId = (String) session.getAttribute("stdid");
        String userType = (String) session.getAttribute("userType");
        String userName = (String) session.getAttribute("userName");
        if (userId != null) {
            if (userType == null) userType = "student";
            return new String[]{userId, userType, userName != null ? userName : ""};
        }
        String adminUser = (String) session.getAttribute("alogin");
        if (adminUser != null) {
            MongoDatabase db = dbConnect.getDatabase();
            Document adminDoc = db.getCollection("admin").find(new Document("username", adminUser)).first();
            String adminName = adminDoc != null && adminDoc.getString("fullName") != null ? adminDoc.getString("fullName") : adminUser;
            return new String[]{adminUser, "admin", adminName};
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
            if (path.endsWith("/online") || path.endsWith("/count")) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                return;
            }
            response.sendRedirect(request.getContextPath() + "/index.jsp");
            return;
        }

        String userId = user[0];
        String userType = user[1];
        String userName = user[2];
        response.setContentType("application/json");
        PrintWriter out = response.getWriter();

        if (path.endsWith("/online")) {
            Set<String> online = ChatWebSocket.getOnlineUsers();
            out.print("[");
            boolean first = true;
            for (String uid : online) {
                if (!first) out.print(",");
                out.print("\"" + uid + "\"");
                first = false;
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/count")) {
            long count = chatService.getUnreadCount(userId);
            out.print("{\"count\":" + count + "}");
            out.flush();
            return;
        }

        if (path.endsWith("/conversations")) {
            List<Document> convs = chatService.getConversationsForUser(userId);
            SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");
            out.print("[");
            for (int i = 0; i < convs.size(); i++) {
                Document conv = convs.get(i);
                if (i > 0) out.print(",");

                List<Document> pInfo = conv.getList("participantInfo", Document.class);
                String otherName = "Unknown";
                String otherId = "";
                String otherType = "";
                if (pInfo != null) {
                    for (Document p : pInfo) {
                        if (!userId.equals(p.getString("id"))) {
                            otherName = p.getString("name");
                            otherId = p.getString("id");
                            otherType = p.getString("type");
                            break;
                        }
                    }
                }

                out.print("{");
                out.print("\"id\":\"" + conv.getObjectId("_id").toHexString() + "\",");
                out.print("\"otherId\":\"" + esc(otherId) + "\",");
                out.print("\"otherName\":\"" + esc(otherName) + "\",");
                out.print("\"otherType\":\"" + esc(otherType) + "\",");
                out.print("\"lastMessage\":\"" + esc(conv.getString("lastMessage") != null ? conv.getString("lastMessage") : "") + "\",");
                out.print("\"lastMessageBy\":\"" + esc(conv.getString("lastMessageSender") != null ? conv.getString("lastMessageSender") : "") + "\",");
                out.print("\"unreadCount\":" + (conv.getLong("unreadCount") != null ? conv.getLong("unreadCount") : 0) + ",");
                out.print("\"online\":" + ChatWebSocket.isUserOnline(otherId) + ",");
                Date lastMsgAt = conv.getDate("lastMessageAt");
                out.print("\"lastMessageAt\":\"" + (lastMsgAt != null ? sdf.format(lastMsgAt) : "") + "\"");
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/messages")) {
            String convId = request.getParameter("conversationId");
            if (convId == null || convId.isEmpty()) {
                out.print("[]");
                out.flush();
                return;
            }
            chatService.markAsRead(convId, userId);
            List<ChatMessage> messages = chatService.getMessages(convId, 200);
            out.print("[");
            for (int i = 0; i < messages.size(); i++) {
                if (i > 0) out.print(",");
                out.print(messages.get(i).toJson());
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/members")) {
            MongoDatabase db = dbConnect.getDatabase();
            Set<String> onlineUsers = ChatWebSocket.getOnlineUsers();

            out.print("[");

            List<Document> students = db.getCollection("students").find(new Document("status", "active"))
                    .sort(new Document("fullName", 1)).into(new java.util.ArrayList<>());
            List<Document> admins = db.getCollection("admin").find().into(new java.util.ArrayList<>());

            boolean first = true;
            for (Document s : students) {
                if (userId.equals(s.getString("studentID"))) continue;
                if (!first) out.print(",");
                first = false;
                String sid = s.getString("studentID");
                out.print("{\"id\":\"" + esc(sid) + "\",");
                out.print("\"name\":\"" + esc(s.getString("fullName")) + "\",");
                out.print("\"type\":\"student\",");
                out.print("\"online\":" + onlineUsers.contains(sid) + "}");
            }
            for (Document a : admins) {
                String aUser = a.getString("username");
                if (userId.equals(aUser)) continue;
                if (!first) out.print(",");
                first = false;
                String aName = a.getString("fullName") != null ? a.getString("fullName") : aUser;
                out.print("{\"id\":\"" + esc(aUser) + "\",");
                out.print("\"name\":\"" + esc(aName) + "\",");
                out.print("\"type\":\"admin\",");
                out.print("\"online\":" + onlineUsers.contains(aUser) + "}");
            }

            out.print("]");
            out.flush();
            return;
        }

        if ("admin".equals(userType)) {
            request.getRequestDispatcher("/admin/chat.jsp").forward(request, response);
        } else {
            request.getRequestDispatcher("/chat.jsp").forward(request, response);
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

        response.setContentType("application/json");
        PrintWriter out = response.getWriter();

        if (path.endsWith("/conversation")) {
            String otherId = request.getParameter("otherId");
            String otherType = request.getParameter("otherType");
            String otherName = request.getParameter("otherName");

            if (otherId == null || otherId.isEmpty()) {
                out.print("{\"error\":\"Missing otherId\"}");
                out.flush();
                return;
            }

            MongoDatabase db = dbConnect.getDatabase();
            if (otherName == null || otherName.isEmpty()) {
                if ("student".equals(otherType)) {
                    Document s = db.getCollection("students").find(new Document("studentID", otherId)).first();
                    otherName = s != null ? s.getString("fullName") : otherId;
                } else {
                    Document a = db.getCollection("admin").find(new Document("username", otherId)).first();
                    otherName = a != null && a.getString("fullName") != null ? a.getString("fullName") : otherId;
                }
            }

            String convId = chatService.findOrCreateConversation(userId, userType, userName, otherId, otherType, otherName);
            out.print("{\"conversationId\":\"" + convId + "\"}");
            out.flush();
            return;
        }

        out.print("{\"error\":\"Unknown action\"}");
        out.flush();
    }

    private String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r");
    }
}
