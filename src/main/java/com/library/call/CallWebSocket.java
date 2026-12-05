package com.library.call;

import com.library.db.dbConnect;
import com.library.model.Call;
import com.library.model.Notification;
import com.library.service.CallService;
import com.library.service.NotificationService;
import com.mongodb.client.MongoDatabase;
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
 * WebSocket endpoint for WebRTC call signaling.
 * URL: /ws/call/{userId}/{userType}
 *
 * Handles:
 * - Call initiation (offer)
 * - Call accept/decline
 * - WebRTC signaling (SDP offer/answer, ICE candidates)
 * - Call end
 * - Online presence for call system
 */
@ServerEndpoint("/ws/call/{userId}/{userType}")
public class CallWebSocket {

    private static final Map<String, Session> userSessions = new ConcurrentHashMap<>();
    private static final CallService callService = new CallService();
    private static final NotificationService notificationService = new NotificationService();
    private static final ScheduledExecutorService pingExecutor = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "CallWS-Ping");
        t.setDaemon(true);
        return t;
    });
    private static final Map<String, ScheduledFuture<?>> callTimeouts = new ConcurrentHashMap<>();
    private static final long RING_TIMEOUT_SECONDS = 45;

    private String userId;
    private String userType;

    @OnOpen
    public void onOpen(Session session, @PathParam("userId") String userId,
                       @PathParam("userType") String userType) {
        this.userId = userId;
        this.userType = userType;
        session.setMaxIdleTimeout(60000);
        Session old = userSessions.put(userId, session);
        if (old != null && old != session && old.isOpen()) {
            try {
                old.close();
            } catch (IOException ignored) {}
        }
        System.out.println("[CallWS] Connected: " + userId + " (" + userType + ")");
        broadcastPresence();
    }

    @OnMessage
    public void onMessage(String message, Session session) {
        try {
            String type = extractJsonValue(message, "type");
            if (type == null) return;
            if ("ping".equals(type)) {
                try {
                    session.getBasicRemote().sendText("{\"type\":\"pong\"}");
                } catch (IOException ignored) {}
                return;
            }

            switch (type) {
                case "call-initiate":
                    handleCallInitiate(message);
                    break;
                case "call-accept":
                    handleCallAccept(message);
                    break;
                case "call-decline":
                    handleCallDecline(message);
                    break;
                case "call-end":
                    handleCallEnd(message);
                    break;
                case "offer":
                case "answer":
                case "ice-candidate":
                    handleSignaling(message);
                    break;
                case "call-busy":
                    handleCallBusy(message);
                    break;
                default:
                    System.out.println("[CallWS] Unknown type: " + type);
            }
        } catch (Exception e) {
            System.err.println("[CallWS] Error handling message: " + e.getMessage());
        }
    }

    /**
     * Caller initiates a call. Server creates call record and notifies recipient.
     */
    private void handleCallInitiate(String message) {
        String receiverId = extractJsonValue(message, "receiverId");
        String receiverType = extractJsonValue(message, "receiverType");
        String callType = extractJsonValue(message, "callType");

        if (receiverId == null || callType == null) return;

        // Check if receiver is already in a call
        if (callService.isInActiveCall(receiverId)) {
            String callerName = extractJsonValue(message, "callerName");
            sendToUser(userId, "{\"type\":\"call-busy\",\"receiverId\":\"" + esc(receiverId) + "\"}");
            return;
        }

        // Check if caller is already in a call
        if (callService.isInActiveCall(userId)) {
            sendToUser(userId, "{\"type\":\"call-error\",\"message\":\"You are already in a call\"}");
            return;
        }

        // Look up caller and receiver names
        String callerName = extractJsonValue(message, "callerName");
        String receiverName = lookupUserName(receiverId, receiverType);
        String callerAvatar = lookupProfileImage(userId, userType);

        // Create call record
        Call call = new Call();
        call.setCallerId(userId);
        call.setCallerType(userType);
        call.setCallerName(callerName != null ? callerName : userId);
        call.setReceiverId(receiverId);
        call.setReceiverType(receiverType != null ? receiverType : "student");
        call.setReceiverName(receiverName != null ? receiverName : receiverId);
        call.setCallType("video".equalsIgnoreCase(callType) ? Call.CallType.VIDEO : Call.CallType.VOICE);
        call.setStatus(Call.Status.RINGING);

        String callId = callService.createCall(call);

        scheduleRingTimeout(callId, userId, receiverId);

        // Notify recipient
        String signal = "{\"type\":\"call-incoming\","
                + "\"callId\":\"" + callId + "\","
                + "\"callerId\":\"" + esc(userId) + "\","
                + "\"callerType\":\"" + esc(userType) + "\","
                + "\"callerName\":\"" + esc(callerName) + "\","
                + "\"callerAvatar\":\"" + esc(callerAvatar != null ? callerAvatar : "") + "\","
                + "\"callType\":\"" + esc(callType) + "\"}";

        if (!sendToUser(receiverId, signal)) {
            // Receiver not online - mark as missed
            callService.updateStatus(callId, Call.Status.MISSED);
            sendToUser(userId, "{\"type\":\"call-missed\",\"callId\":\"" + callId + "\",\"reason\":\"User is offline\"}");
            return;
        }

        // Create notification for recipient
        String notifTitle = "Incoming " + callType + " call";
        String notifMessage = callerName + " is calling you";
        Notification notif = new Notification(receiverId, receiverType != null ? receiverType : "student",
                userId, userType, Notification.Type.CALL, notifTitle, notifMessage, callId);
        notificationService.create(notif);

        // Tell caller the call is ringing
        sendToUser(userId, "{\"type\":\"call-ringing\",\"callId\":\"" + callId + "\"}");

        System.out.println("[CALL] " + userId + " -> " + receiverId + " : CALL_REQUEST (" + callType + ")");
    }

    /**
     * Recipient accepts the call.
     */
    private void handleCallAccept(String message) {
        String callId = extractJsonValue(message, "callId");
        Call call = resolveReceiverCall(callId);
        if (call == null) return;
        if (!userId.equals(call.getReceiverId())) {
            System.err.println("[CallWS] Accept rejected: " + userId + " is not the receiver of call " + call.getCallId());
            return;
        }
        if (call.getStatus() != Call.Status.CALLING && call.getStatus() != Call.Status.RINGING) {
            return;
        }
        cancelRingTimeout(call.getCallId());

        callService.updateStatus(call.getCallId(), Call.Status.CONNECTING);

        // Tell caller that call was accepted
        String signal = "{\"type\":\"call-accepted\","
                + "\"callId\":\"" + call.getCallId() + "\","
                + "\"receiverId\":\"" + esc(call.getReceiverId()) + "\","
                + "\"receiverName\":\"" + esc(call.getReceiverName()) + "\"}";

        sendToUser(call.getCallerId(), signal);

        System.out.println("[CALL] " + call.getReceiverId() + " -> " + call.getCallerId() + " : CALL_ACCEPT");
    }

    /**
     * Recipient declines the call.
     */
    private void handleCallDecline(String message) {
        String callId = extractJsonValue(message, "callId");
        Call call = resolveReceiverCall(callId);
        if (call == null) return;
        if (!userId.equals(call.getReceiverId())) {
            System.err.println("[CallWS] Decline rejected: " + userId + " is not the receiver of call " + call.getCallId());
            return;
        }
        if (call.getStatus() != Call.Status.CALLING && call.getStatus() != Call.Status.RINGING) {
            return;
        }
        cancelRingTimeout(call.getCallId());

        callService.updateStatus(call.getCallId(), Call.Status.DECLINED);

        // Tell caller
        sendToUser(call.getCallerId(), "{\"type\":\"call-declined\",\"callId\":\"" + call.getCallId() + "\"}");

        System.out.println("[CALL] " + call.getReceiverId() + " -> " + call.getCallerId() + " : CALL_REJECT");
    }

    /**
     * Either party ends the call.
     *
     * Resolves the call from the message callId when possible, otherwise falls
     * back to the caller's active call. This guarantees that a caller can hang
     * up even if the "call-ringing" message was lost (callId still null), or if
     * the call record was somehow left in an active state.
     */
    private void handleCallEnd(String message) {
        String callId = extractJsonValue(message, "callId");
        Call call = resolveCallForUser(callId);
        if (call == null) {
            System.out.println("[CallWS] End requested for call " + callId + " but no active call found for " + userId);
            return;
        }
        if (!userId.equals(call.getCallerId()) && !userId.equals(call.getReceiverId())) {
            System.err.println("[CallWS] End rejected: " + userId + " is not a party of call " + call.getCallId());
            return;
        }
        String activeCallId = call.getCallId();
        cancelRingTimeout(activeCallId);

        callService.updateStatus(activeCallId, Call.Status.ENDED);

        // Notify both parties
        String signal = "{\"type\":\"call-ended\",\"callId\":\"" + activeCallId + "\"}";
        sendToUser(call.getCallerId(), signal);
        sendToUser(call.getReceiverId(), signal);

        System.out.println("[CALL] " + call.getCallerId() + " -> " + call.getReceiverId() + " : CALL_ENDED (by " + userId + ")");
    }

    /**
     * Either party reports busy (already in a call).
     */
    private void handleCallBusy(String message) {
        String callId = extractJsonValue(message, "callId");
        if (callId == null) return;

        Call call = callService.getByCallId(callId);
        if (call == null) return;
        if (!userId.equals(call.getReceiverId())) {
            return;
        }
        cancelRingTimeout(callId);

        callService.updateStatus(callId, Call.Status.FAILED);
        sendToUser(call.getCallerId(), "{\"type\":\"call-busy\",\"callId\":\"" + callId + "\"}");
    }

    /**
     * Schedule the unanswered-call timeout. If the call is still ringing when
     * it fires, it is marked MISSED and both parties are notified so their
     * UI cleans up (no permanently stuck ringing state).
     */
    private void scheduleRingTimeout(final String callId, final String callerId, final String receiverId) {
        cancelRingTimeout(callId);
        ScheduledFuture<?> f = pingExecutor.schedule(() -> {
            try {
                Call call = callService.getByCallId(callId);
                if (call == null) return;
                Call.Status st = call.getStatus();
                if (st == Call.Status.CALLING || st == Call.Status.RINGING) {
                    callService.updateStatus(callId, Call.Status.MISSED);
                    String missed = "{\"type\":\"call-missed\",\"callId\":\"" + callId + "\",\"reason\":\"No answer\"}";
                    sendToUser(callerId, missed);
                    sendToUser(receiverId, missed);
                    System.out.println("[CALL] " + callerId + " -> " + receiverId + " : CALL_MISSED (no answer, timeout)");
                }
            } catch (Exception e) {
                System.err.println("[CallWS] Ring timeout error for " + callId + ": " + e.getMessage());
            } finally {
                callTimeouts.remove(callId);
            }
        }, RING_TIMEOUT_SECONDS, TimeUnit.SECONDS);
        callTimeouts.put(callId, f);
    }

    private static void cancelRingTimeout(String callId) {
        if (callId == null) return;
        ScheduledFuture<?> f = callTimeouts.remove(callId);
        if (f != null) f.cancel(false);
    }

    /**
     * Forward WebRTC signaling (SDP offer/answer, ICE candidates) to the other party.
     */
    private void handleSignaling(String message) {
        String callId = extractJsonValue(message, "callId");
        String targetId = extractJsonValue(message, "targetId");

        if (callId == null || targetId == null) return;

        // Verify the sender is part of this call. Falls back to the active call
        // between the two parties when the callId is missing/stale (e.g. a lost
        // "call-ringing" message).
        Call call = resolveSignalingCall(callId, targetId);
        if (call == null) {
            System.out.println("[CallWS] Signaling dropped: no active call for " + userId + " -> " + targetId);
            return;
        }

        if (!userId.equals(call.getCallerId()) && !userId.equals(call.getReceiverId())) {
            System.err.println("[CallWS] Unauthorized signaling attempt by " + userId + " for call " + call.getCallId());
            return;
        }

        // Forward to target with sender info
        String type = extractJsonValue(message, "type");
        String forward;

        if ("ice-candidate".equals(type)) {
            String candidate = extractJsonValue(message, "candidate");
            String sdpMid = extractJsonValue(message, "sdpMid");
            String sdpMLineIndex = extractJsonValue(message, "sdpMLineIndex");

            forward = "{\"type\":\"ice-candidate\","
                    + "\"callId\":\"" + call.getCallId() + "\","
                    + "\"senderId\":\"" + esc(userId) + "\","
                    + "\"candidate\":\"" + esc(candidate != null ? candidate : "") + "\","
                    + "\"sdpMid\":\"" + esc(sdpMid != null ? sdpMid : "") + "\","
                    + "\"sdpMLineIndex\":" + (sdpMLineIndex != null ? sdpMLineIndex : "0") + "}";
        } else {
            String sdp = extractJsonValue(message, "sdp");
            forward = "{\"type\":\"" + type + "\","
                    + "\"callId\":\"" + call.getCallId() + "\","
                    + "\"senderId\":\"" + esc(userId) + "\","
                    + "\"sdp\":\"" + esc(sdp != null ? sdp : "") + "\"}";
        }

        sendToUser(targetId, forward);
        System.out.println("[CALL] " + userId + " -> " + targetId + " : " + type.toUpperCase());
    }

    private Call lookupCall(String callId) {
        if (callId == null || callId.isEmpty() || "null".equals(callId)) return null;
        return callService.getByCallId(callId);
    }

    /**
     * Resolve a call for a message sender: prefer the callId, otherwise use the
     * sender's active call. Used by end requests so a hang-up always lands on
     * the correct, currently-active call.
     */
    private Call resolveCallForUser(String callId) {
        Call call = lookupCall(callId);
        if (call != null) return call;
        return callService.getActiveCall(userId);
    }

    /**
     * Resolve a call for a signaling forward: prefer the callId, otherwise use
     * the active call shared by the sender and the target.
     */
    private Call resolveSignalingCall(String callId, String targetId) {
        Call call = lookupCall(callId);
        if (call != null) return call;
        if (targetId != null) return callService.getActiveCallBetween(userId, targetId);
        return callService.getActiveCall(userId);
    }

    /**
     * Resolve the call a receiver is accepting/declining: prefer the callId,
     * otherwise the active call in which this user is the receiver.
     */
    private Call resolveReceiverCall(String callId) {
        Call call = lookupCall(callId);
        if (call != null) return call;
        Call active = callService.getActiveCall(userId);
        return (active != null && userId.equals(active.getReceiverId())) ? active : null;
    }

    /**
     * Send a message to a specific user.
     * Returns true if the user was online and received the message.
     */
    private boolean sendToUser(String targetUserId, String message) {
        Session session = userSessions.get(targetUserId);
        if (session != null) {
            if (session.isOpen()) {
                try {
                    session.getBasicRemote().sendText(message);
                    return true;
                } catch (IOException e) {
                    System.err.println("[CallWS] Failed to send to " + targetUserId + ": " + e.getMessage());
                    userSessions.remove(targetUserId, session);
                    broadcastPresence();
                }
            } else {
                userSessions.remove(targetUserId, session);
                broadcastPresence();
            }
        }
        return false;
    }

    /**
     * Broadcast online presence to all connected users.
     */
    private void broadcastPresence() {
        Set<String> online = new HashSet<>(userSessions.keySet());
        String presence = "{\"type\":\"presence\",\"online\":[";
        boolean first = true;
        for (String uid : online) {
            if (!first) presence += ",";
            presence += "\"" + uid + "\"";
            first = false;
        }
        presence += "]}";

        for (Session s : userSessions.values()) {
            try {
                if (s.isOpen()) s.getBasicRemote().sendText(presence);
            } catch (IOException ignored) {}
        }
    }

    @OnClose
    public void onClose(Session session) {
        if (userId != null && userSessions.remove(userId, session)) {
            // Check if user has an active call and end it
            Call activeCall = callService.getActiveCall(userId);
            if (activeCall != null) {
                callService.updateStatus(activeCall.getCallId(), Call.Status.ENDED);
                String otherId = userId.equals(activeCall.getCallerId())
                        ? activeCall.getReceiverId() : activeCall.getCallerId();
                sendToUser(otherId, "{\"type\":\"call-ended\",\"callId\":\"" + activeCall.getCallId() + "\"}");
            }

            broadcastPresence();
            System.out.println("[CallWS] Disconnected: " + userId);
        }
    }

    @OnError
    public void onError(Session session, Throwable error) {
        System.err.println("[CallWS] Error for " + userId + ": " + error.getMessage());
        if (userId != null && userSessions.remove(userId, session)) {
            Call activeCall = callService.getActiveCall(userId);
            if (activeCall != null) {
                callService.updateStatus(activeCall.getCallId(), Call.Status.ENDED);
                String otherId = userId.equals(activeCall.getCallerId())
                        ? activeCall.getReceiverId() : activeCall.getCallerId();
                sendToUser(otherId, "{\"type\":\"call-ended\",\"callId\":\"" + activeCall.getCallId() + "\"}");
            }
            broadcastPresence();
        }
    }

    public static boolean isUserOnline(String userId) {
        if (userId == null) return false;
        Session s = userSessions.get(userId);
        return s != null && s.isOpen();
    }

    // ── Helpers ──────────────────────────────────────────────

    private String lookupUserName(String userId, String userType) {
        try {
            MongoDatabase db = dbConnect.getDatabase();
            if ("admin".equals(userType)) {
                Document doc = db.getCollection("admin").find(new Document("username", userId)).first();
                return doc != null ? doc.getString("fullName") : userId;
            } else {
                Document doc = db.getCollection("students").find(new Document("studentID", userId)).first();
                return doc != null ? doc.getString("fullName") : userId;
            }
        } catch (Exception e) {
            return userId;
        }
    }

    private String lookupProfileImage(String userId, String userType) {
        try {
            MongoDatabase db = dbConnect.getDatabase();
            if ("admin".equals(userType)) {
                Document doc = db.getCollection("admin").find(new Document("username", userId)).first();
                if (doc != null) return strOrNull(doc.getString("profileImage"));
            } else {
                Document doc = db.getCollection("students").find(new Document("studentID", userId)).first();
                if (doc != null) return strOrNull(doc.getString("profileImage"));
            }
        } catch (Exception ignored) {}
        return null;
    }

    private String strOrNull(String s) {
        return (s != null && !s.trim().isEmpty()) ? s : null;
    }

    /**
     * Extract a JSON value for the given key. Handles quoted strings with
     * backslash escapes (so embedded quotes and CRLF inside SDP/message
     * bodies survive the round trip) as well as unquoted primitives such
     * as numbers (e.g. "sdpMLineIndex":1) and booleans.
     */
    private static String extractJsonValue(String json, String key) {
        String search = "\"" + key + "\":\"";
        int start = json.indexOf(search);
        if (start >= 0) {
            start += search.length();
            StringBuilder sb = new StringBuilder();
            boolean escaped = false;
            for (int i = start; i < json.length(); i++) {
                char c = json.charAt(i);
                if (escaped) {
                    switch (c) {
                        case 'n': sb.append('\n'); break;
                        case 'r': sb.append('\r'); break;
                        case 't': sb.append('\t'); break;
                        case 'b': sb.append('\b'); break;
                        case 'f': sb.append('\f'); break;
                        case '/': sb.append('/'); break;
                        case '"': sb.append('"'); break;
                        case '\\': sb.append('\\'); break;
                        case 'u':
                            if (i + 4 < json.length()) {
                                try {
                                    sb.append((char) Integer.parseInt(json.substring(i + 1, i + 5), 16));
                                    i += 4;
                                } catch (NumberFormatException nfe) {
                                    sb.append(c);
                                }
                            } else {
                                sb.append(c);
                            }
                            break;
                        default: sb.append(c); break;
                    }
                    escaped = false;
                } else if (c == '\\') {
                    escaped = true;
                } else if (c == '"') {
                    return sb.toString();
                } else {
                    sb.append(c);
                }
            }
            return null;
        }
        String rawSearch = "\"" + key + "\":";
        int rs = json.indexOf(rawSearch);
        if (rs < 0) return null;
        rs += rawSearch.length();
        int end = rs;
        while (end < json.length()) {
            char c = json.charAt(end);
            if (c == ',' || c == '}' || c == ']' || Character.isWhitespace(c)) break;
            end++;
        }
        if (end <= rs) return null;
        return json.substring(rs, end);
    }

    private static String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r");
    }
}
