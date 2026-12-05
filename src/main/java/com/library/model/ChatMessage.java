package com.library.model;

import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.Date;

/**
 * Chat message model for real-time chat.
 * Maps to the 'chatmessages' MongoDB collection.
 */
public class ChatMessage {

    public enum MessageType {
        TEXT,
        SYSTEM
    }

    private ObjectId id;
    private String conversationId;
    private String senderId;
    private String senderType;
    private String senderName;
    private String content;
    private MessageType messageType;
    private boolean isRead;
    private Date createdAt;

    public ChatMessage() {
        this.messageType = MessageType.TEXT;
        this.isRead = false;
        this.createdAt = new Date();
    }

    public ChatMessage(String conversationId, String senderId, String senderType, String senderName, String content) {
        this();
        this.conversationId = conversationId;
        this.senderId = senderId;
        this.senderType = senderType;
        this.senderName = senderName;
        this.content = content;
    }

    public ObjectId getId() { return id; }
    public void setId(ObjectId id) { this.id = id; }

    public String getConversationId() { return conversationId; }
    public void setConversationId(String conversationId) { this.conversationId = conversationId; }

    public String getSenderId() { return senderId; }
    public void setSenderId(String senderId) { this.senderId = senderId; }

    public String getSenderType() { return senderType; }
    public void setSenderType(String senderType) { this.senderType = senderType; }

    public String getSenderName() { return senderName; }
    public void setSenderName(String senderName) { this.senderName = senderName; }

    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }

    public MessageType getMessageType() { return messageType; }
    public void setMessageType(MessageType messageType) { this.messageType = messageType; }

    public boolean isRead() { return isRead; }
    public void setRead(boolean read) { isRead = read; }

    public Date getCreatedAt() { return createdAt; }
    public void setCreatedAt(Date createdAt) { this.createdAt = createdAt; }

    public Document toDocument() {
        return new Document("conversationId", conversationId)
                .append("senderId", senderId)
                .append("senderType", senderType)
                .append("senderName", senderName)
                .append("content", content)
                .append("messageType", messageType.name())
                .append("isRead", isRead)
                .append("createdAt", createdAt);
    }

    public static ChatMessage fromDocument(Document doc) {
        if (doc == null) return null;
        ChatMessage m = new ChatMessage();
        m.id = doc.getObjectId("_id");
        m.conversationId = doc.getString("conversationId");
        m.senderId = doc.getString("senderId");
        m.senderType = doc.getString("senderType");
        m.senderName = doc.getString("senderName");
        m.content = doc.getString("content");
        m.messageType = MessageType.valueOf(doc.getString("messageType"));
        m.isRead = doc.getBoolean("isRead") != null && doc.getBoolean("isRead");
        m.createdAt = doc.getDate("createdAt");
        return m;
    }

    public String toJson() {
        return "{\"type\":\"message\"," +
                "\"id\":\"" + (id != null ? id.toHexString() : "") + "\"," +
                "\"conversationId\":\"" + esc(conversationId) + "\"," +
                "\"senderId\":\"" + esc(senderId) + "\"," +
                "\"senderName\":\"" + esc(senderName) + "\"," +
                "\"content\":\"" + esc(content) + "\"," +
                "\"messageType\":\"" + messageType.name() + "\"," +
                "\"createdAt\":\"" + (createdAt != null ? createdAt.getTime() : 0) + "\"}";
    }

    private static String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r");
    }
}
