package com.library.model;

import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.Date;

/**
 * Notification model for in-app notifications.
 * Maps to the 'notifications' MongoDB collection.
 */
public class Notification {

    public enum Type {
        EMAIL,
        MESSAGE,
        CHAT,
        CALL,
        SYSTEM
    }

    public enum Status {
        UNREAD,
        READ,
        ARCHIVED
    }

    public static final String EMAIL_STATUS_PENDING = "PENDING";
    public static final String EMAIL_STATUS_SENT = "SENT";
    public static final String EMAIL_STATUS_FAILED = "FAILED";
    public static final String EMAIL_STATUS_SKIPPED = "SKIPPED";

    private ObjectId id;
    private String recipientUserId;
    private String recipientType;
    private String senderUserId;
    private String senderType;
    private Type type;
    private String title;
    private String message;
    private String relatedId;
    private Status status;
    private Date createdAt;
    private String dedupeKey;
    private String emailStatus;
    private Date emailSentAt;

    public Notification() {
        this.status = Status.UNREAD;
        this.createdAt = new Date();
    }

    public Notification(String recipientUserId, String recipientType, String senderUserId, String senderType,
                        Type type, String title, String message, String relatedId) {
        this();
        this.recipientUserId = recipientUserId;
        this.recipientType = recipientType;
        this.senderUserId = senderUserId;
        this.senderType = senderType;
        this.type = type;
        this.title = title;
        this.message = message;
        this.relatedId = relatedId;
    }

    public ObjectId getId() { return id; }
    public void setId(ObjectId id) { this.id = id; }

    public String getRecipientUserId() { return recipientUserId; }
    public void setRecipientUserId(String recipientUserId) { this.recipientUserId = recipientUserId; }

    public String getRecipientType() { return recipientType; }
    public void setRecipientType(String recipientType) { this.recipientType = recipientType; }

    public String getSenderUserId() { return senderUserId; }
    public void setSenderUserId(String senderUserId) { this.senderUserId = senderUserId; }

    public String getSenderType() { return senderType; }
    public void setSenderType(String senderType) { this.senderType = senderType; }

    public Type getType() { return type; }
    public void setType(Type type) { this.type = type; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }

    public String getRelatedId() { return relatedId; }
    public void setRelatedId(String relatedId) { this.relatedId = relatedId; }

    public Status getStatus() { return status; }
    public void setStatus(Status status) { this.status = status; }

    public Date getCreatedAt() { return createdAt; }
    public void setCreatedAt(Date createdAt) { this.createdAt = createdAt; }

    public String getDedupeKey() { return dedupeKey; }
    public void setDedupeKey(String dedupeKey) { this.dedupeKey = dedupeKey; }

    public String getEmailStatus() { return emailStatus; }
    public void setEmailStatus(String emailStatus) { this.emailStatus = emailStatus; }

    public Date getEmailSentAt() { return emailSentAt; }
    public void setEmailSentAt(Date emailSentAt) { this.emailSentAt = emailSentAt; }

    /**
     * Convert to MongoDB Document.
     */
    public Document toDocument() {
        Document doc = new Document("recipientUserId", recipientUserId)
                .append("recipientType", recipientType)
                .append("senderUserId", senderUserId)
                .append("senderType", senderType)
                .append("type", type.name())
                .append("title", title)
                .append("message", message)
                .append("status", status.name())
                .append("createdAt", createdAt);
        if (relatedId != null) {
            doc.append("relatedId", relatedId);
        }
        if (dedupeKey != null) {
            doc.append("dedupeKey", dedupeKey);
        }
        if (emailStatus != null) {
            doc.append("emailStatus", emailStatus);
        }
        if (emailSentAt != null) {
            doc.append("emailSentAt", emailSentAt);
        }
        return doc;
    }

    /**
     * Create Notification from MongoDB Document.
     */
    public static Notification fromDocument(Document doc) {
        if (doc == null) return null;
        Notification n = new Notification();
        n.id = doc.getObjectId("_id");
        n.recipientUserId = doc.getString("recipientUserId");
        n.recipientType = doc.getString("recipientType");
        n.senderUserId = doc.getString("senderUserId");
        n.senderType = doc.getString("senderType");
        n.type = Type.valueOf(doc.getString("type"));
        n.title = doc.getString("title");
        n.message = doc.getString("message");
        n.relatedId = doc.getString("relatedId");
        n.status = Status.valueOf(doc.getString("status"));
        n.createdAt = doc.getDate("createdAt");
        n.dedupeKey = doc.getString("dedupeKey");
        n.emailStatus = doc.getString("emailStatus");
        n.emailSentAt = doc.getDate("emailSentAt");
        return n;
    }
}
