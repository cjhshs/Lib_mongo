package com.library.service;

import com.library.db.dbConnect;
import com.library.model.ChatMessage;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import com.mongodb.client.result.UpdateResult;
import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.ArrayList;
import java.util.Date;
import java.util.List;

/**
 * Service layer for chat CRUD operations on MongoDB.
 * Collections: 'conversations', 'chatmessages'
 */
public class ChatService {

    private MongoCollection<Document> getConversations() {
        return dbConnect.getDatabase().getCollection("conversations");
    }

    private MongoCollection<Document> getChatMessages() {
        return dbConnect.getDatabase().getCollection("chatmessages");
    }

    /**
     * Find or create a conversation between two participants.
     */
    public String findOrCreateConversation(String userId1, String userType1, String userName1,
                                           String userId2, String userType2, String userName2) {
        Document existing = getConversations().find(new Document("participants", userId1)).into(new ArrayList<Document>())
                .stream()
                .filter(d -> {
                    List<String> p = d.getList("participants", String.class);
                    return p != null && p.contains(userId2);
                })
                .findFirst()
                .orElse(null);

        if (existing != null) {
            return existing.getObjectId("_id").toHexString();
        }

        List<String> participants = new ArrayList<>();
        participants.add(userId1);
        participants.add(userId2);

        List<Document> participantInfo = new ArrayList<>();
        participantInfo.add(new Document("id", userId1).append("type", userType1).append("name", userName1));
        participantInfo.add(new Document("id", userId2).append("type", userType2).append("name", userName2));

        Document conv = new Document("participants", participants)
                .append("participantInfo", participantInfo)
                .append("lastMessage", "")
                .append("lastMessageAt", new Date())
                .append("createdAt", new Date());
        getConversations().insertOne(conv);
        return conv.getObjectId("_id").toHexString();
    }

    /**
     * Get all conversations for a user.
     */
    public List<Document> getConversationsForUser(String userId) {
        List<Document> conversations = new ArrayList<>();
        getConversations().find(new Document("participants", userId))
                .sort(new Document("lastMessageAt", -1))
                .into(new ArrayList<Document>())
                .forEach(d -> {
                    String convId = d.getObjectId("_id").toHexString();
                    long unread = getChatMessages().countDocuments(
                            new Document("conversationId", convId)
                                    .append("senderId", new Document("$ne", userId))
                                    .append("isRead", false));
                    d.append("unreadCount", unread);
                    if (d.getString("lastMessage") == null) d.append("lastMessage", "");
                    if (d.getString("lastMessageSender") == null) d.append("lastMessageSender", "");
                    conversations.add(d);
                });
        return conversations;
    }

    /**
     * Get messages for a conversation.
     */
    public List<ChatMessage> getMessages(String conversationId, int limit) {
        List<ChatMessage> messages = new ArrayList<>();
        getChatMessages().find(new Document("conversationId", conversationId))
                .sort(new Document("createdAt", -1))
                .limit(limit)
                .into(new ArrayList<Document>())
                .forEach(doc -> messages.add(0, ChatMessage.fromDocument(doc)));
        return messages;
    }

    /**
     * Save a chat message and update conversation.
     */
    public ChatMessage saveMessage(ChatMessage message) {
        Document doc = message.toDocument();
        getChatMessages().insertOne(doc);
        message.setId(doc.getObjectId("_id"));

        getConversations().updateOne(
                new Document("_id", new ObjectId(message.getConversationId())),
                new Document("$set", new Document("lastMessage", message.getContent())
                        .append("lastMessageAt", message.getCreatedAt())
                        .append("lastMessageSender", message.getSenderName()))
        );

        return message;
    }

    /**
     * Mark messages as read for a user in a conversation.
     */
    public int markAsRead(String conversationId, String userId) {
        UpdateResult result = getChatMessages().updateMany(
                new Document("conversationId", conversationId)
                        .append("senderId", new Document("$ne", userId))
                        .append("isRead", false),
                new Document("$set", new Document("isRead", true))
        );
        return (int) result.getModifiedCount();
    }

    /**
     * Get unread message count for a user.
     */
    public long getUnreadCount(String userId) {
        List<Document> convs = getConversations().find(new Document("participants", userId))
                .into(new ArrayList<Document>());
        long total = 0;
        for (Document conv : convs) {
            String convId = conv.getObjectId("_id").toHexString();
            total += getChatMessages().countDocuments(
                    new Document("conversationId", convId)
                            .append("senderId", new Document("$ne", userId))
                            .append("isRead", false));
        }
        return total;
    }

    /**
     * Get conversation by ID.
     */
    public Document getConversation(String conversationId) {
        return getConversations().find(new Document("_id", new ObjectId(conversationId))).first();
    }
}
