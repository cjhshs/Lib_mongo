package com.library.model;

import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.Date;

/**
 * Message model for the messaging system.
 * Maps to the 'messages' MongoDB collection.
 */
public class Message {

    public enum Type {
        EMAIL,
        INTERNAL
    }

    public enum Status {
        PENDING,
        SENT,
        FAILED,
        READ
    }

    public enum EmailStatus {
        NOT_CONFIGURED,
        NO_EMAIL,
        PENDING,
        SENT,
        FAILED,
        SKIPPED
    }

    private ObjectId id;
    private String conversationKey;
    private String senderId;
    private String senderType;
    private String senderName;
    private String senderEmail;
    private String receiverId;
    private String receiverType;
    private String receiverName;
    private String receiverEmail;
    private String subject;
    private String body;
    private Type type;
    private Status status;
    private EmailStatus emailStatus;
    private Date createdAt;
    private Date updatedAt;

    /**
     * Generate a conversation key that is the same regardless of who sends.
     * Always: smallerId:largerId (alphabetically sorted).
     */
    public static String buildConversationKey(String userId1, String userId2) {
        if (userId1.compareTo(userId2) <= 0) {
            return userId1 + ":" + userId2;
        }
        return userId2 + ":" + userId1;
    }

    public Message() {
        this.status = Status.PENDING;
        this.type = Type.INTERNAL;
        this.createdAt = new Date();
        this.updatedAt = new Date();
    }

    public ObjectId getId() { return id; }
    public void setId(ObjectId id) { this.id = id; }

    public String getConversationKey() { return conversationKey; }
    public void setConversationKey(String conversationKey) { this.conversationKey = conversationKey; }

    public String getSenderId() { return senderId; }
    public void setSenderId(String senderId) { this.senderId = senderId; }

    public String getSenderType() { return senderType; }
    public void setSenderType(String senderType) { this.senderType = senderType; }

    public String getSenderName() { return senderName; }
    public void setSenderName(String senderName) { this.senderName = senderName; }

    public String getSenderEmail() { return senderEmail; }
    public void setSenderEmail(String senderEmail) { this.senderEmail = senderEmail; }

    public String getReceiverId() { return receiverId; }
    public void setReceiverId(String receiverId) { this.receiverId = receiverId; }

    public String getReceiverType() { return receiverType; }
    public void setReceiverType(String receiverType) { this.receiverType = receiverType; }

    public String getReceiverName() { return receiverName; }
    public void setReceiverName(String receiverName) { this.receiverName = receiverName; }

    public String getReceiverEmail() { return receiverEmail; }
    public void setReceiverEmail(String receiverEmail) { this.receiverEmail = receiverEmail; }

    public String getSubject() { return subject; }
    public void setSubject(String subject) { this.subject = subject; }

    public String getBody() { return body; }
    public void setBody(String body) { this.body = body; }

    public Type getType() { return type; }
    public void setType(Type type) { this.type = type; }

    public Status getStatus() { return status; }
    public void setStatus(Status status) { this.status = status; }

    public EmailStatus getEmailStatus() { return emailStatus; }
    public void setEmailStatus(EmailStatus emailStatus) { this.emailStatus = emailStatus; }

    public Date getCreatedAt() { return createdAt; }
    public void setCreatedAt(Date createdAt) { this.createdAt = createdAt; }

    public Date getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Date updatedAt) { this.updatedAt = updatedAt; }

    public Document toDocument() {
        Document doc = new Document("conversationKey", conversationKey)
                .append("senderId", senderId)
                .append("senderType", senderType)
                .append("senderName", senderName)
                .append("senderEmail", senderEmail)
                .append("receiverId", receiverId)
                .append("receiverType", receiverType)
                .append("receiverName", receiverName)
                .append("receiverEmail", receiverEmail)
                .append("subject", subject)
                .append("body", body)
                .append("type", type.name())
                .append("status", status.name())
                .append("emailStatus", emailStatus != null ? emailStatus.name() : EmailStatus.SKIPPED.name())
                .append("createdAt", createdAt)
                .append("updatedAt", updatedAt);
        return doc;
    }

    public static Message fromDocument(Document doc) {
        if (doc == null) return null;
        Message m = new Message();
        m.id = doc.getObjectId("_id");
        m.conversationKey = doc.getString("conversationKey");
        m.senderId = doc.getString("senderId");
        m.senderType = doc.getString("senderType");
        m.senderName = doc.getString("senderName");
        m.senderEmail = doc.getString("senderEmail");
        m.receiverId = doc.getString("receiverId");
        m.receiverType = doc.getString("receiverType");
        m.receiverName = doc.getString("receiverName");
        m.receiverEmail = doc.getString("receiverEmail");
        m.subject = doc.getString("subject");
        m.body = doc.getString("body");
        m.type = Type.valueOf(doc.getString("type"));
        m.status = Status.valueOf(doc.getString("status"));
        String emailStatusStr = doc.getString("emailStatus");
        m.emailStatus = emailStatusStr != null ? EmailStatus.valueOf(emailStatusStr) : EmailStatus.SKIPPED;
        m.createdAt = doc.getDate("createdAt");
        m.updatedAt = doc.getDate("updatedAt");
        return m;
    }
}
