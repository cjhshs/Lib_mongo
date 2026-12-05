package com.library.chat;

import com.library.model.ChatMessage;
import com.library.service.ChatService;
import com.library.service.NotificationService;
import com.library.model.Notification;
import com.library.email.EmailConfig;
import com.library.email.EmailService;
import com.mongodb.client.MongoDatabase;
import com.library.db.dbConnect;
import org.bson.Document;

import javax.websocket.*;
import javax.websocket.server.PathParam;
import javax.websocket.server.ServerEndpoint;
import java.io.IOException;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;

/**
 * WebSocket endpoint for real-time chat.
 * URL: /ws/chat/{userId}/{userType}/{userName}
 */
@ServerEndpoint("/ws/chat/{userId}/{userType}/{userName}")
public class ChatWebSocket {

    private static final Map<String, Set<Session>> userSessions = new ConcurrentHashMap<>();

    /**
     * Grace period before a user is marked offline after their last socket closes.
     * Absorbing short gaps (e.g. page navigation) keeps a logged-in user ONLINE
     * while moving between Dashboard, Chat, Profile, Notifications, etc.
     */
    private static final long OFFLINE_GRACE_SECONDS = 20;
    private static final ScheduledExecutorService presenceExecutor = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "ChatWS-Presence");
        t.setDaemon(true);
        return t;
    });
    private static final Map<String, ScheduledFuture<?>> offlineTimers = new ConcurrentHashMap<>();
    private static final ChatService chatService = new ChatService();
    private static final NotificationService notificationService = new NotificationService();

    private String userId;
    private String userType;
    private String userName;

    @OnOpen
    public void onOpen(Session session, @PathParam("userId") String userId,
                       @PathParam("userType") String userType,
                       @PathParam("userName") String userName) {
        this.userId = userId;
        this.userType = userType;
        this.userName = userName;
        session.setMaxIdleTimeout(60000);
        cancelOfflineTimer(userId);
        userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        broadcastOnlineStatus(userId, true);
        System.out.println("Chat connected: " + userId + " (" + userName + ")");
    }

    @OnMessage
    public void onMessage(String message, Session session) {
        try {
            if (message.startsWith("{\"type\":\"ping\"")) {
                try {
                    session.getBasicRemote().sendText("{\"type\":\"pong\"}");
                } catch (IOException ignored) {}
                return;
            }
            if (message.startsWith("{\"type\":\"join\"")) {
                return;
            }
            if (message.startsWith("{\"type\":\"typing\"")) {
                handleTyping(message);
                return;
            }
            if (message.startsWith("{\"type\":\"read\"")) {
                handleRead(message);
                return;
            }
            handleMessage(message);
        } catch (Exception e) {
            System.err.println("Chat message error: " + e.getMessage());
        }
    }

    private void handleMessage(String message) {
        int convIdx = message.indexOf("\"conversationId\":\"");
        int contentIdx = message.indexOf("\"content\":\"");
        if (convIdx < 0 || contentIdx < 0) return;

        String conversationId = extractJsonValue(message, "conversationId");
        String content = extractJsonValue(message, "content");

        if (conversationId == null || content == null || content.trim().isEmpty()) return;

        Document conv = chatService.getConversation(conversationId);
        if (conv == null) return;

        List<String> participants = conv.getList("participants", String.class);
        if (participants == null || !participants.contains(userId)) return;

        ChatMessage chatMsg = new ChatMessage(conversationId, userId, userType, userName, content.trim());
        chatMsg = chatService.saveMessage(chatMsg);

        String jsonMsg = chatMsg.toJson();
        for (String participantId : participants) {
            sendToUser(participantId, jsonMsg);
        }

        List<Document> participantInfo = conv.getList("participantInfo", Document.class);
        if (participantInfo != null) {
            for (Document p : participantInfo) {
                String pId = p.getString("id");
                if (pId != null && !pId.equals(userId)) {
                    String notifTitle = userName + " sent a chat message";
                    Notification notif = new Notification(pId, p.getString("type"), userId, userType,
                            Notification.Type.CHAT, notifTitle, content.length() > 100 ? content.substring(0, 100) + "..." : content,
                            conversationId);
                    notificationService.create(notif);
                }
            }
        }

        sendChatEmail(conv, content);
    }

    /**
     * Send an email notification of a chat message to the receiver's email (e.g. Gmail),
     * so they get it even when they are not on the chat page. Runs in a background thread.
     */
    private void sendChatEmail(Document conv, String content) {
        if (!EmailConfig.isConfigured()) {
            System.out.println("Chat email skipped: email service not configured");
            return;
        }
        List<Document> participantInfo = conv.getList("participantInfo", Document.class);
        if (participantInfo == null) return;

        for (Document p : participantInfo) {
            String pId = p.getString("id");
            if (pId == null || pId.equals(userId)) continue;
            final String receiverId = pId;

            Thread t = new Thread(() -> {
                try {
                    String receiverEmail = findEmail(receiverId, p.getString("type"));
                    if (receiverEmail == null || receiverEmail.isEmpty()) {
                        System.out.println("Chat email skipped for " + receiverId + ": no email address on file");
                        return;
                    }
                    EmailService emailService = new EmailService();
                    String emailSubject = "Chris Library - " + userName + " sent you a chat message";
                    String emailBody = "You have received a new chat message from the Chris Library system.\n\n"
                            + "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n"
                            + "From: " + userName + "\n"
                            + "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n"
                            + content + "\n\n"
                            + "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n"
                            + "Please log in to the Library System to view and reply.";
                    boolean sent = emailService.sendEmail(receiverEmail, emailSubject, emailBody);
                    if (sent) {
                        System.out.println("Chat email sent to " + receiverEmail + " for user " + receiverId);
                    } else {
                        System.err.println("Chat email delivery failed to " + receiverEmail + " for user " + receiverId);
                    }
                } catch (Exception e) {
                    System.err.println("Failed to email chat message to " + receiverId + ": " + e.getMessage());
                }
            });
            t.setDaemon(true);
            t.start();
        }
    }

    private String findEmail(String participantId, String participantType) {
        try {
            MongoDatabase db = dbConnect.getDatabase();
            if ("admin".equals(participantType)) {
                Document a = db.getCollection("admin").find(new Document("username", participantId)).first();
                return a != null ? a.getString("email") : null;
            }
            // All member account types (student, visitor, employee) live in the
            // students collection with the email saved at registration.
            Document s = db.getCollection("students").find(new Document("studentID", participantId)).first();
            return s != null ? s.getString("email") : null;
        } catch (Exception e) {
            System.err.println("Email lookup failed for " + participantId + ": " + e.getMessage());
        }
        return null;
    }

    private void handleTyping(String message) {
        String conversationId = extractJsonValue(message, "conversationId");
        if (conversationId == null) return;

        Document conv = chatService.getConversation(conversationId);
        if (conv == null) return;

        List<String> participants = conv.getList("participants", String.class);
        if (participants == null) return;

        String typingMsg = "{\"type\":\"typing\",\"conversationId\":\"" + conversationId + "\",\"userId\":\"" + userId + "\",\"userName\":\"" + userName + "\"}";
        for (String participantId : participants) {
            if (!participantId.equals(userId)) {
                sendToUser(participantId, typingMsg);
            }
        }
    }

    private void handleRead(String message) {
        String conversationId = extractJsonValue(message, "conversationId");
        if (conversationId == null) return;

        chatService.markAsRead(conversationId, userId);

        Document conv = chatService.getConversation(conversationId);
        if (conv == null) return;

        List<String> participants = conv.getList("participants", String.class);
        if (participants == null) return;

        String readMsg = "{\"type\":\"read\",\"conversationId\":\"" + conversationId + "\",\"userId\":\"" + userId + "\"}";
        for (String participantId : participants) {
            if (!participantId.equals(userId)) {
                sendToUser(participantId, readMsg);
            }
        }
    }

    private static void broadcastOnlineStatus(String statusUserId, boolean online) {
        String statusMsg = "{\"type\":\"status\",\"userId\":\"" + statusUserId + "\",\"online\":" + online + "}";
        for (Map.Entry<String, Set<Session>> entry : new HashMap<>(userSessions).entrySet()) {
            if (!entry.getKey().equals(statusUserId)) {
                for (Session s : entry.getValue()) {
                    try {
                        if (s.isOpen()) s.getBasicRemote().sendText(statusMsg);
                    } catch (IOException ignored) {}
                }
            }
        }
    }

    /**
     * Mark a user offline after the grace period only if they have not reconnected
     * (e.g. they navigated to a new page and their new presence socket opened).
     */
    private static void scheduleOfflineStatus(String userId) {
        if (userId == null) return;
        cancelOfflineTimer(userId);
        ScheduledFuture<?> f = presenceExecutor.schedule(() -> {
            offlineTimers.remove(userId);
            Set<Session> sessions = userSessions.get(userId);
            if (sessions == null || sessions.isEmpty()) {
                broadcastOnlineStatus(userId, false);
            }
        }, OFFLINE_GRACE_SECONDS, TimeUnit.SECONDS);
        offlineTimers.put(userId, f);
    }

    private static void cancelOfflineTimer(String userId) {
        if (userId == null) return;
        ScheduledFuture<?> f = offlineTimers.remove(userId);
        if (f != null) f.cancel(false);
    }

    /**
     * Immediately mark a user offline (explicit logout), closing any lingering
     * sockets and cancelling any pending offline-delay timer.
     */
    public static void forceOfflineNow(String userId) {
        if (userId == null || userId.isEmpty()) return;
        cancelOfflineTimer(userId);
        Set<Session> sessions = userSessions.remove(userId);
        if (sessions != null) {
            for (Session s : sessions) {
                try {
                    if (s.isOpen()) s.close();
                } catch (IOException ignored) {}
            }
        }
        broadcastOnlineStatus(userId, false);
    }

    private void sendToUser(String targetUserId, String message) {
        Set<Session> sessions = userSessions.get(targetUserId);
        if (sessions != null) {
            Iterator<Session> it = sessions.iterator();
            while (it.hasNext()) {
                Session s = it.next();
                try {
                    if (s.isOpen()) {
                        s.getBasicRemote().sendText(message);
                    } else {
                        it.remove();
                    }
                } catch (IOException ignored) {
                    it.remove();
                }
            }
            if (sessions.isEmpty()) {
                userSessions.remove(targetUserId);
            }
        }
    }

    @OnClose
    public void onClose(Session session) {
        Set<Session> sessions = userSessions.get(userId);
        if (sessions != null) {
            sessions.remove(session);
            if (sessions.isEmpty()) {
                userSessions.remove(userId);
                scheduleOfflineStatus(userId);
            }
        }
        System.out.println("Chat disconnected: " + userId);
    }

    @OnError
    public void onError(Session session, Throwable error) {
        System.err.println("Chat error for " + userId + ": " + error.getMessage());
        if (userId != null) {
            Set<Session> sessions = userSessions.get(userId);
            if (sessions != null) {
                sessions.remove(session);
                if (sessions.isEmpty()) {
                    userSessions.remove(userId);
                    scheduleOfflineStatus(userId);
                }
            }
        }
    }

    public static boolean isUserOnline(String userId) {
        Set<Session> sessions = userSessions.get(userId);
        return sessions != null && !sessions.isEmpty();
    }

    public static Set<String> getOnlineUsers() {
        return new HashSet<>(userSessions.keySet());
    }

    private static String extractJsonValue(String json, String key) {
        String search = "\"" + key + "\":\"";
        int start = json.indexOf(search);
        if (start < 0) return null;
        start += search.length();
        int end = json.indexOf("\"", start);
        if (end < 0) return null;
        String value = json.substring(start, end);
        return value.replace("\\\"", "\"").replace("\\n", "\n").replace("\\\\", "\\");
    }
}
