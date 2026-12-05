package com.library.model;

import org.bson.Document;
import org.bson.types.ObjectId;

import java.util.Date;

/**
 * Call model for the voice/video calling system.
 * Maps to the 'calls' MongoDB collection.
 */
public class Call {

    public enum CallType {
        VOICE,
        VIDEO
    }

    public enum Status {
        IDLE,
        CALLING,
        RINGING,
        CONNECTING,
        CONNECTED,
        DECLINED,
        MISSED,
        ENDED,
        FAILED
    }

    private ObjectId id;
    private String callId;
    private String callerId;
    private String callerType;
    private String callerName;
    private String receiverId;
    private String receiverType;
    private String receiverName;
    private CallType callType;
    private Status status;
    private Date startedAt;
    private Date answeredAt;
    private Date endedAt;
    private long duration;

    public Call() {
        this.status = Status.IDLE;
        this.callType = CallType.VOICE;
        this.startedAt = new Date();
    }

    public ObjectId getId() { return id; }
    public void setId(ObjectId id) { this.id = id; }

    public String getCallId() { return callId; }
    public void setCallId(String callId) { this.callId = callId; }

    public String getCallerId() { return callerId; }
    public void setCallerId(String callerId) { this.callerId = callerId; }

    public String getCallerType() { return callerType; }
    public void setCallerType(String callerType) { this.callerType = callerType; }

    public String getCallerName() { return callerName; }
    public void setCallerName(String callerName) { this.callerName = callerName; }

    public String getReceiverId() { return receiverId; }
    public void setReceiverId(String receiverId) { this.receiverId = receiverId; }

    public String getReceiverType() { return receiverType; }
    public void setReceiverType(String receiverType) { this.receiverType = receiverType; }

    public String getReceiverName() { return receiverName; }
    public void setReceiverName(String receiverName) { this.receiverName = receiverName; }

    public CallType getCallType() { return callType; }
    public void setCallType(CallType callType) { this.callType = callType; }

    public Status getStatus() { return status; }
    public void setStatus(Status status) { this.status = status; }

    public Date getStartedAt() { return startedAt; }
    public void setStartedAt(Date startedAt) { this.startedAt = startedAt; }

    public Date getAnsweredAt() { return answeredAt; }
    public void setAnsweredAt(Date answeredAt) { this.answeredAt = answeredAt; }

    public Date getEndedAt() { return endedAt; }
    public void setEndedAt(Date endedAt) { this.endedAt = endedAt; }

    public long getDuration() { return duration; }
    public void setDuration(long duration) { this.duration = duration; }

    public Document toDocument() {
        Document doc = new Document("callId", callId)
                .append("callerId", callerId)
                .append("callerType", callerType)
                .append("callerName", callerName)
                .append("receiverId", receiverId)
                .append("receiverType", receiverType)
                .append("receiverName", receiverName)
                .append("callType", callType.name())
                .append("status", status.name())
                .append("startedAt", startedAt)
                .append("answeredAt", answeredAt)
                .append("endedAt", endedAt)
                .append("duration", duration);
        return doc;
    }

    public static Call fromDocument(Document doc) {
        if (doc == null) return null;
        Call c = new Call();
        c.id = doc.getObjectId("_id");
        c.callId = doc.getString("callId");
        c.callerId = doc.getString("callerId");
        c.callerType = doc.getString("callerType");
        c.callerName = doc.getString("callerName");
        c.receiverId = doc.getString("receiverId");
        c.receiverType = doc.getString("receiverType");
        c.receiverName = doc.getString("receiverName");
        c.callType = CallType.valueOf(doc.getString("callType"));
        c.status = Status.valueOf(doc.getString("status"));
        c.startedAt = doc.getDate("startedAt");
        c.answeredAt = doc.getDate("answeredAt");
        c.endedAt = doc.getDate("endedAt");
        Long dur = doc.getLong("duration");
        c.duration = dur != null ? dur : 0;
        return c;
    }
}
