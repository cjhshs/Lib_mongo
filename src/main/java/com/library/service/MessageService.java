package com.library.service;

import com.library.db.dbConnect;
import com.library.model.Message;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoCursor;
import com.mongodb.client.MongoDatabase;
import com.mongodb.client.model.Filters;
import com.mongodb.client.result.UpdateResult;
import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Service layer for message CRUD operations on MongoDB.
 * Collection: 'messages'
 */
public class MessageService {

    private static final String COLLECTION_NAME = "messages";

    private MongoCollection<Document> getCollection() {
        MongoCollection<Document> col = dbConnect.getDatabase().getCollection(COLLECTION_NAME);
        try {
            col.createIndex(new Document("conversationKey", 1));
        } catch (Exception ignored) {}
        return col;
    }

    /**
     * Create a new message. Returns the inserted document ID.
     */
    public ObjectId create(Message message) {
        Document doc = message.toDocument();
        getCollection().insertOne(doc);
        return doc.getObjectId("_id");
    }

    /**
     * Get inbox messages for a user (messages received by them).
     */
    public List<Message> getInbox(String userId, String userType, int limit) {
        List<Message> messages = new ArrayList<>();
        Document query = new Document("receiverId", userId)
                .append("receiverType", userType);
        getCollection().find(query)
                .sort(new Document("createdAt", -1))
                .limit(limit)
                .into(new ArrayList<Document>())
                .forEach(doc -> messages.add(Message.fromDocument(doc)));
        return messages;
    }

    /**
     * Get sent messages for a user (messages sent by them).
     */
    public List<Message> getSent(String userId, String userType, int limit) {
        List<Message> messages = new ArrayList<>();
        Document query = new Document("senderId", userId)
                .append("senderType", userType);
        getCollection().find(query)
                .sort(new Document("createdAt", -1))
                .limit(limit)
                .into(new ArrayList<Document>())
                .forEach(doc -> messages.add(Message.fromDocument(doc)));
        return messages;
    }

    /**
     * Get unread message count for a user.
     * Any message that is not yet READ counts as unread, regardless of email delivery status.
     */
    public long getUnreadCount(String userId, String userType) {
        Document query = new Document("receiverId", userId)
                .append("receiverType", userType)
                .append("status", new Document("$ne", "READ"));
        return getCollection().countDocuments(query);
    }

    /**
     * Get a single message by ID. Validates that the user is sender or receiver.
     */
    public Message getById(String messageId, String userId) {
        Document query = new Document("_id", new ObjectId(messageId));
        Document doc = getCollection().find(query).first();
        if (doc == null) return null;
        Message m = Message.fromDocument(doc);
        boolean isReceiver = userId.equals(m.getReceiverId());
        boolean isSender = userId.equals(m.getSenderId());
        if (!isReceiver && !isSender) return null;
        return m;
    }

    /**
     * Mark a message as read.
     */
    public boolean markAsRead(String messageId, String userId) {
        Document query = new Document("_id", new ObjectId(messageId))
                .append("receiverId", userId);
        UpdateResult result = getCollection().updateOne(query,
                new Document("$set", new Document("status", "READ")));
        return result.getModifiedCount() > 0;
    }

    /**
     * Update message status.
     */
    public boolean updateStatus(String messageId, String status) {
        UpdateResult result = getCollection().updateOne(
                new Document("_id", new ObjectId(messageId)),
                new Document("$set", new Document("status", status)));
        return result.getModifiedCount() > 0;
    }

    /**
     * Update the email delivery status of a message (called after async email completes).
     */
    public boolean updateEmailStatus(String messageId, Message.EmailStatus emailStatus) {
        UpdateResult result = getCollection().updateOne(
                new Document("_id", new ObjectId(messageId)),
                new Document("$set", new Document("emailStatus", emailStatus.name())));
        return result.getModifiedCount() > 0;
    }

    /**
     * Delete a message (only if user is sender or receiver).
     */
    public boolean delete(String messageId, String userId) {
        Document query = new Document("_id", new ObjectId(messageId));
        Document doc = getCollection().find(query).first();
        if (doc == null) return false;
        String senderId = doc.getString("senderId");
        String receiverId = doc.getString("receiverId");
        if (!userId.equals(senderId) && !userId.equals(receiverId)) return false;
        return getCollection().deleteOne(query).getDeletedCount() > 0;
    }

    /**
     * Get all conversations for a user. Returns a map of conversationKey -> conversation summary.
     * Each conversation shows the other party, last message, subject, and unread count.
     */
    public List<Map<String, Object>> getConversations(String userId, String userType) {
        // Find all messages where user is sender or receiver
        Document query = new Document("$or", Arrays.asList(
                new Document("senderId", userId),
                new Document("receiverId", userId)
        ));

        MongoCollection<Document> col = getCollection();
        Map<String, Map<String, Object>> convMap = new LinkedHashMap<>();

        MongoCursor<Document> cursor = col.find(query)
                .sort(new Document("createdAt", -1))
                .iterator();

        while (cursor.hasNext()) {
            Document doc = cursor.next();
            String convKey = doc.getString("conversationKey");
            if (convKey == null) {
                // Fallback: generate from sender/receiver
                String senderId = doc.getString("senderId");
                String receiverId = doc.getString("receiverId");
                convKey = Message.buildConversationKey(senderId, receiverId);
            }

            if (convMap.containsKey(convKey)) {
                // Already have this conversation, but check for unread count
                Map<String, Object> conv = convMap.get(convKey);
                String receiverId = doc.getString("receiverId");
                String receiverType = doc.getString("receiverType");
                if (userId.equals(receiverId) && !"READ".equals(doc.getString("status"))) {
                    long count = (long) conv.get("unreadCount") + 1;
                    conv.put("unreadCount", count);
                }
                continue;
            }

            // New conversation - extract the OTHER party info
            String senderId = doc.getString("senderId");
            String senderType = doc.getString("senderType");
            String senderName = doc.getString("senderName");
            String senderEmail = doc.getString("senderEmail");
            String receiverId = doc.getString("receiverId");
            String receiverType = doc.getString("receiverType");
            String receiverName = doc.getString("receiverName");
            String receiverEmail = doc.getString("receiverEmail");

            String otherId, otherName, otherEmail, otherType;
            if (userId.equals(senderId)) {
                otherId = receiverId;
                otherName = receiverName;
                otherEmail = receiverEmail;
                otherType = receiverType;
            } else {
                otherId = senderId;
                otherName = senderName;
                otherEmail = senderEmail;
                otherType = senderType;
            }

            // Count unread for this conversation
            long unreadCount = col.countDocuments(new Document("$and", Arrays.asList(
                    new Document("conversationKey", convKey),
                    new Document("receiverId", userId),
                    new Document("status", new Document("$ne", "READ"))
            )));

            Map<String, Object> conv = new LinkedHashMap<>();
            conv.put("conversationKey", convKey);
            conv.put("otherId", otherId);
            conv.put("otherName", otherName != null ? otherName : otherId);
            conv.put("otherEmail", otherEmail != null ? otherEmail : "");
            conv.put("otherType", otherType);
            conv.put("subject", doc.getString("subject"));
            conv.put("lastMessage", doc.getString("body"));
            conv.put("lastSenderId", senderId);
            conv.put("createdAt", doc.getDate("createdAt"));
            conv.put("unreadCount", unreadCount);

            convMap.put(convKey, conv);
        }
        cursor.close();

        return new ArrayList<>(convMap.values());
    }

    /**
     * Get all messages in a conversation thread, ordered by date ascending.
     * Marks unread messages as read for the given user.
     */
    public List<Message> getThread(String conversationKey, String userId) {
        Document query = new Document("conversationKey", conversationKey);
        List<Message> messages = new ArrayList<>();

        getCollection().find(query)
                .sort(new Document("createdAt", 1))
                .into(new ArrayList<Document>())
                .forEach(doc -> {
                    Message m = Message.fromDocument(doc);
                    messages.add(m);
                });

        // Mark all unread messages in this thread as read for this user
        getCollection().updateMany(
                new Document("$and", Arrays.asList(
                        new Document("conversationKey", conversationKey),
                        new Document("receiverId", userId),
                        new Document("status", new Document("$ne", "READ"))
                )),
                new Document("$set", new Document("status", "READ"))
        );

        return messages;
    }

    /**
     * Backfill conversationKey for old messages that don't have one.
     * Safe to call multiple times (no-ops if all messages already have a key).
     */
    public void backfillConversationKeys() {
        MongoCollection<Document> col = getCollection();
        MongoCursor<Document> cursor = col.find(new Document("conversationKey", null)).iterator();
        int count = 0;
        while (cursor.hasNext()) {
            Document doc = cursor.next();
            String senderId = doc.getString("senderId");
            String receiverId = doc.getString("receiverId");
            if (senderId != null && receiverId != null) {
                String key = Message.buildConversationKey(senderId, receiverId);
                col.updateOne(
                        new Document("_id", doc.getObjectId("_id")),
                        new Document("$set", new Document("conversationKey", key))
                );
                count++;
            }
        }
        cursor.close();
        if (count > 0) {
            System.out.println("[MessageService] Backfilled conversationKey for " + count + " old messages");
        }
    }
}
