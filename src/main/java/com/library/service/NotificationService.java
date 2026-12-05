package com.library.service;

import com.library.db.dbConnect;
import com.library.model.Notification;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import com.mongodb.client.model.IndexOptions;
import com.mongodb.client.result.UpdateResult;
import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.ArrayList;
import java.util.Date;
import java.util.List;

/**
 * Service layer for notification CRUD operations on MongoDB.
 * Collection: 'notifications'
 */
public class NotificationService {

    private static final String COLLECTION_NAME = "notifications";
    private static volatile boolean dedupeIndexReady = false;

    private MongoCollection<Document> getCollection() {
        MongoDatabase db = dbConnect.getDatabase();
        return db.getCollection(COLLECTION_NAME);
    }

    /**
     * Ensure a sparse unique index on 'dedupeKey' so the same event can never
     * produce two notifications (and therefore two emails). Run once at startup.
     */
    public static synchronized void ensureDedupeIndex() {
        if (dedupeIndexReady) {
            return;
        }
        try {
            MongoDatabase db = dbConnect.getDatabase();
            MongoCollection<Document> col = db.getCollection(COLLECTION_NAME);
            col.createIndex(new Document("dedupeKey", 1),
                    new IndexOptions().unique(true).sparse(true));
            dedupeIndexReady = true;
        } catch (Exception e) {
            System.err.println("[NotificationService] Could not create dedupe index: " + e.getMessage());
        }
    }

    /**
     * Create a new notification and insert into MongoDB.
     * Returns the inserted document ID.
     */
    public ObjectId create(Notification notification) {
        Document doc = notification.toDocument();
        getCollection().insertOne(doc);
        return doc.getObjectId("_id");
    }

    /**
     * Create a notification guarded by a unique 'dedupeKey'. If a notification
     * with the same key already exists the event was already processed and null
     * is returned (no duplicate, no duplicate email).
     */
    public ObjectId createWithDedupe(Notification notification) {
        return createWithDedupe(notification, true);
    }

    private ObjectId createWithDedupe(Notification notification, boolean logDuplicates) {
        if (notification.getDedupeKey() == null || notification.getDedupeKey().trim().isEmpty()) {
            return create(notification);
        }
        if (existsByDedupeKey(notification.getDedupeKey())) {
            if (logDuplicates) {
                System.out.println("[NotificationService] Duplicate event ignored: " + notification.getDedupeKey());
            }
            return null;
        }
        try {
            return create(notification);
        } catch (com.mongodb.MongoWriteException e) {
            if (e.getError() != null && e.getError().getCode() == 11000) {
                if (logDuplicates) {
                    System.out.println("[NotificationService] Duplicate event ignored (race): " + notification.getDedupeKey());
                }
                return null;
            }
            throw e;
        }
    }

    /**
     * Check whether a notification with the given dedupe key already exists.
     */
    public boolean existsByDedupeKey(String dedupeKey) {
        if (dedupeKey == null || dedupeKey.trim().isEmpty()) {
            return false;
        }
        return getCollection().countDocuments(new Document("dedupeKey", dedupeKey)) > 0;
    }

    /**
     * Find a notification by its dedupe key, or null when absent.
     */
    public Notification findByDedupeKey(String dedupeKey) {
        if (dedupeKey == null || dedupeKey.trim().isEmpty()) {
            return null;
        }
        Document doc = getCollection().find(new Document("dedupeKey", dedupeKey)).first();
        return Notification.fromDocument(doc);
    }

    /**
     * Record the delivery status of the email associated with a notification.
     */
    public void setEmailStatus(String notificationId, String status, Date sentAt) {
        if (notificationId == null) {
            return;
        }
        try {
            Document update = new Document("emailStatus", status);
            if (sentAt != null) {
                update.append("emailSentAt", sentAt);
            }
            getCollection().updateOne(new Document("_id", new ObjectId(notificationId)),
                    new Document("$set", update));
        } catch (Exception e) {
            System.err.println("[NotificationService] Failed to update email status: " + e.getMessage());
        }
    }

    /**
     * Get all notifications for a specific user, sorted by newest first.
     */
    public List<Notification> getNotificationsForUser(String userId, String userType, int limit) {
        List<Notification> notifications = new ArrayList<>();
        Document query = new Document("recipientUserId", userId)
                .append("recipientType", userType);
        getCollection().find(query)
                .sort(new Document("createdAt", -1))
                .limit(limit)
                .into(new ArrayList<Document>())
                .forEach(doc -> notifications.add(Notification.fromDocument(doc)));
        return notifications;
    }

    /**
     * Get unread count for a specific user.
     */
    public long getUnreadCount(String userId, String userType) {
        Document query = new Document("recipientUserId", userId)
                .append("recipientType", userType)
                .append("status", "UNREAD");
        return getCollection().countDocuments(query);
    }

    /**
     * Mark a single notification as read.
     */
    public boolean markAsRead(String notificationId, String userId) {
        Document query = new Document("_id", new ObjectId(notificationId))
                .append("recipientUserId", userId);
        UpdateResult result = getCollection().updateOne(query,
                new Document("$set", new Document("status", "READ")));
        return result.getModifiedCount() > 0;
    }

    /**
     * Mark all notifications for a user as read.
     */
    public int markAllAsRead(String userId, String userType) {
        Document query = new Document("recipientUserId", userId)
                .append("recipientType", userType)
                .append("status", "UNREAD");
        UpdateResult result = getCollection().updateMany(query,
                new Document("$set", new Document("status", "READ")));
        return (int) result.getModifiedCount();
    }

    /**
     * Delete a specific notification.
     */
    public boolean delete(String notificationId, String userId) {
        Document query = new Document("_id", new ObjectId(notificationId))
                .append("recipientUserId", userId);
        return getCollection().deleteOne(query).getDeletedCount() > 0;
    }

    /**
     * Get a single notification by ID (only if owned by the specified user).
     */
    public Notification getById(String notificationId, String userId) {
        Document query = new Document("_id", new ObjectId(notificationId))
                .append("recipientUserId", userId);
        Document doc = getCollection().find(query).first();
        return Notification.fromDocument(doc);
    }
}
