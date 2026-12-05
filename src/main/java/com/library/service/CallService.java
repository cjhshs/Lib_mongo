package com.library.service;

import com.library.db.dbConnect;
import com.library.model.Call;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoCursor;
import com.mongodb.client.MongoDatabase;
import com.mongodb.client.result.UpdateResult;
import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.UUID;

/**
 * Service for call CRUD and state management.
 * Collection: 'calls'
 */
public class CallService {

    private static final String COLLECTION_NAME = "calls";

    private MongoCollection<Document> getCollection() {
        MongoCollection<Document> col = dbConnect.getDatabase().getCollection(COLLECTION_NAME);
        try {
            col.createIndex(new Document("callId", 1));
            col.createIndex(new Document("callerId", 1));
            col.createIndex(new Document("receiverId", 1));
            col.createIndex(new Document("startedAt", -1));
        } catch (Exception ignored) {}
        return col;
    }

    /**
     * Create a new call record. Returns the generated callId.
     */
    public String createCall(Call call) {
        String callId = UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        call.setCallId(callId);
        call.setStatus(Call.Status.CALLING);
        call.setStartedAt(new Date());
        getCollection().insertOne(call.toDocument());
        System.out.println("[CallService] Created call " + callId + " from " + call.getCallerId() + " to " + call.getReceiverId());
        return callId;
    }

    /**
     * Get a call by its callId.
     */
    public Call getByCallId(String callId) {
        Document doc = getCollection().find(new Document("callId", callId)).first();
        return Call.fromDocument(doc);
    }

    /**
     * Update call status.
     */
    public boolean updateStatus(String callId, Call.Status status) {
        Document update = new Document("$set", new Document("status", status.name()));
        if (status == Call.Status.CONNECTING) {
            update.get("$set", Document.class).append("answeredAt", new Date());
        } else if (status == Call.Status.ENDED || status == Call.Status.MISSED
                || status == Call.Status.DECLINED || status == Call.Status.FAILED) {
            Date now = new Date();
            update.get("$set", Document.class).append("endedAt", now);
            // Calculate duration if call was connected
            Call call = getByCallId(callId);
            if (call != null && call.getAnsweredAt() != null) {
                long duration = (now.getTime() - call.getAnsweredAt().getTime()) / 1000;
                update.get("$set", Document.class).append("duration", duration);
            }
        }
        UpdateResult result = getCollection().updateOne(
                new Document("callId", callId), update);
        return result.getModifiedCount() > 0;
    }

    /**
     * Get call history for a user (calls they made or received).
     */
    public List<Call> getCallHistory(String userId, int limit) {
        List<Call> calls = new ArrayList<>();
        Document query = new Document("$or", Arrays.asList(
                new Document("callerId", userId),
                new Document("receiverId", userId)
        ));
        MongoCursor<Document> cursor = getCollection().find(query)
                .sort(new Document("startedAt", -1))
                .limit(limit)
                .iterator();
        while (cursor.hasNext()) {
            calls.add(Call.fromDocument(cursor.next()));
        }
        cursor.close();
        return calls;
    }

    /**
     * Check if a user is currently in an active call.
     */
    public boolean isInActiveCall(String userId) {
        Document query = new Document("$and", Arrays.asList(
                new Document("$or", Arrays.asList(
                        new Document("callerId", userId),
                        new Document("receiverId", userId)
                )),
                new Document("status", new Document("$in",
                        Arrays.asList("CALLING", "RINGING", "CONNECTING", "CONNECTED")))
        ));
        return getCollection().countDocuments(query) > 0;
    }

    /**
     * Get the active call for a user, if any.
     */
    public Call getActiveCall(String userId) {
        Document query = new Document("$and", Arrays.asList(
                new Document("$or", Arrays.asList(
                        new Document("callerId", userId),
                        new Document("receiverId", userId)
                )),
                new Document("status", new Document("$in",
                        Arrays.asList("CALLING", "RINGING", "CONNECTING", "CONNECTED")))
        ));
        Document doc = getCollection().find(query).sort(new Document("startedAt", -1)).first();
        return Call.fromDocument(doc);
    }

    /**
     * Get the active call between two specific users, if any.
     * Used as a fallback when a signaling message does not carry a usable callId
     * (e.g. when the "call-ringing" message was lost on the network).
     */
    public Call getActiveCallBetween(String userA, String userB) {
        if (userA == null || userB == null || userA.equals(userB)) return null;
        Document query = new Document("$and", Arrays.asList(
                new Document("$or", Arrays.asList(
                        new Document("callerId", userA),
                        new Document("receiverId", userA)
                )),
                new Document("$or", Arrays.asList(
                        new Document("callerId", userB),
                        new Document("receiverId", userB)
                )),
                new Document("status", new Document("$in",
                        Arrays.asList("CALLING", "RINGING", "CONNECTING", "CONNECTED")))
        ));
        Document doc = getCollection().find(query).sort(new Document("startedAt", -1)).first();
        return Call.fromDocument(doc);
    }

    /**
     * Delete old call records (older than specified days).
     */
    public int cleanupOldCalls(int daysOld) {
        Calendar cal = Calendar.getInstance();
        cal.add(Calendar.DAY_OF_MONTH, -daysOld);
        Date cutoff = cal.getTime();
        return (int) getCollection().deleteMany(
                new Document("startedAt", new Document("$lt", cutoff))
        ).getDeletedCount();
    }
}
