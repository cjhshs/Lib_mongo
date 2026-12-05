package com.library.service;

import com.library.db.dbConnect;
import com.library.email.BookEmailTemplates;
import com.library.email.EmailConfig;
import com.library.email.EmailExecutor;
import com.library.model.Notification;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import java.text.SimpleDateFormat;
import java.util.Date;

/**
 * Turns confirmed book events (borrowed, returned, due soon, overdue) into a
 * Library notification plus an optional Gmail notification for the connected
 * user's Google account.
 *
 * Delivery rules:
 *   - The Library notification is ALWAYS created first (primary channel).
 *   - Email is an additional channel, sent asynchronously to the recipient's
 *     stored account email. Google-linked and normally registered users are
 *     treated identically; recipients with no stored email get the Library
 *     notification only.
 *   - Each event carries a unique dedupe key derived from the borrow record id
 *     (type + recordId) so repeated scheduler runs, retries or double HTTP
 *     posts can never create duplicate notifications or duplicate emails.
 *   - Email failures are logged and NEVER affect the book operation or the
 *     Library notification.
 */
public class BookNotificationService {

    private static final SimpleDateFormat DATE_FMT = new SimpleDateFormat("MMM dd, yyyy");

    private final NotificationService notificationService = new NotificationService();

    /* ------------------------------------------------------------------
     * Public event entry points
     * ------------------------------------------------------------------ */

    /**
     * Book was borrowed (admin approved the request): library notification +
     * Gmail notification. Returns the created notification id, or null when the
     * event was already processed (dedupe) or emission was skipped.
     */
    public String notifyBookBorrowed(String recordId, String borrowerSid, String borrowerType,
                                     String bookName, String author, Date dueDate, String adminUserId) {
        String due = dueDate == null ? "N/A" : DATE_FMT.format(dueDate);
        String title = "Book Borrowed";
        String message = "You successfully borrowed \"" + safe(bookName) + "\". "
                + "Please return it by " + due + ".";
        return dispatch(recipientId(recordId, "BOOK_BORROWED"),
                borrowerSid, borrowerType, adminUserId, "admin", title, message, recordId,
                BookEmailTemplates.subjectBorrowed(bookName),
                BookEmailTemplates.bodyBorrowed(bookName, author, dueDate));
    }

    /**
     * Book returned (admin confirmed return): library notification + email.
     */
    public String notifyBookReturned(String recordId, String borrowerSid, String borrowerType,
                                     String bookName, String author, String adminUserId) {
        String title = "Book Returned";
        String message = "\"" + safe(bookName) + "\" has been successfully returned.";
        return dispatch(recipientId(recordId, "BOOK_RETURNED"),
                borrowerSid, borrowerType, adminUserId, "admin", title, message, recordId,
                BookEmailTemplates.subjectReturned(bookName),
                BookEmailTemplates.bodyReturned(bookName, author));
    }

    /**
     * Due-date reminder: library notification + email. Dedupe key is per loan
     * record, so the reminder is sent at most once per loan.
     */
    public String notifyDueSoon(String recordId, String borrowerSid, String borrowerType,
                                String bookName, String author, Date dueDate, long daysRemaining) {
        String title = "Book Due Soon";
        String message = "\"" + safe(bookName) + "\" is due in " + Math.max(daysRemaining, 1)
                + (daysRemaining == 1 ? " day" : " days") + " on "
                + (dueDate == null ? "N/A" : DATE_FMT.format(dueDate)) + ".";
        return dispatch(recipientId(recordId, "BOOK_DUE_SOON"),
                borrowerSid, borrowerType, "system", "system", title, message, recordId,
                BookEmailTemplates.subjectDueSoon(bookName),
                BookEmailTemplates.bodyDueSoon(bookName, daysRemaining, dueDate));
    }

    /**
     * Overdue detection: library notification + email. Dedupe key is per loan
     * record, so one overdue notice is sent per loan (never repeatedly).
     */
    public String notifyOverdue(String recordId, String borrowerSid, String borrowerType,
                                String bookName, String author, Date issuedDate, Date dueDate,
                                Number fine, String adminUserId) {
        String title = "Book Overdue";
        String message = "\"" + safe(bookName) + "\" is overdue. Please return it as soon as possible.";
        String fineText = fine == null ? "" : "PHP " + fine;
        return dispatch(recipientId(recordId, "BOOK_OVERDUE"),
                borrowerSid, borrowerType, adminUserId != null ? adminUserId : "system",
                adminUserId != null ? "admin" : "system", title, message, recordId,
                BookEmailTemplates.subjectOverdue(bookName),
                BookEmailTemplates.bodyOverdue(bookName, author, issuedDate, dueDate, fineText));
    }

    /* ------------------------------------------------------------------
     * Internal dispatcher
     * ------------------------------------------------------------------ */

    private String dispatch(String dedupeKey, String recipientSid, String recipientType,
                            String senderId, String senderType, String title, String message,
                            String relatedId, String emailSubject, String emailBody) {
        try {
            if (dedupeKey != null && notificationService.existsByDedupeKey(dedupeKey)) {
                System.out.println("[BookNotification] Event already processed, skipping. dedupeKey=" + dedupeKey);
                return null;
            }

            Notification n = new Notification(recipientSid, recipientType, senderId, senderType,
                    Notification.Type.SYSTEM, title, message, relatedId);
            n.setDedupeKey(dedupeKey);

            org.bson.types.ObjectId created = notificationService.createWithDedupe(n);
            if (created == null) {
                System.out.println("[BookNotification] Skipped (duplicate): " + dedupeKey);
                return null;
            }
            String notificationId = created.toHexString();
            System.out.println("[BookNotification] " + title + " -> Library notification created for " + recipientSid);

            sendEmail(notificationId, recipientSid, recipientType, emailSubject, emailBody);
            return notificationId;
        } catch (Exception e) {
            System.err.println("[BookNotification] Failed to create " + title + " notification: " + e.getMessage());
            return null;
        }
    }

    /**
     * Async email delivery to the recipient's connected Gmail, guarded so the
     * primary Library notification is never blocked or rolled back by email.
     */
    private void sendEmail(final String notificationId, final String recipientSid,
                           String recipientType, final String subject, final String body) {
        try {
            String email = determineGoogleEmail(recipientSid, recipientType);
            if (email == null) {
                notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_SKIPPED, null);
                System.out.println("[BookNotification] No email on file for " + recipientSid + " -> email skipped");
                return;
            }
            if (!EmailConfig.isConfigured()) {
                notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_SKIPPED, null);
                System.out.println("[BookNotification] Email service not configured -> email skipped (Library notification kept)");
                return;
            }
            notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_PENDING, null);
            System.out.println("[BookNotification] Sending Gmail notification to: " + email);
            EmailExecutor.sendAsync(email, subject, body, new EmailExecutor.EmailCallback() {
                @Override
                public void onComplete(boolean sent) {
                    if (sent) {
                        notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_SENT, new Date());
                        System.out.println("[BookNotification] Email sent successfully to: " + email);
                    } else {
                        notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_FAILED, null);
                        System.err.println("[BookNotification] Gmail delivery failed for " + email
                                + " (Library notification kept)");
                    }
                }
            });
        } catch (Exception e) {
            System.err.println("[BookNotification] Gmail delivery failed: " + e.getMessage()
                    + " (Library notification kept)");
            notificationService.setEmailStatus(notificationId, Notification.EMAIL_STATUS_FAILED, null);
        }
    }

    /**
     * Resolve the recipient's account email address from the stored student
     * document. Works identically for Google-linked accounts (where the stored
     * email is the Gmail address) and normally registered accounts (where the
     * stored email comes from the registration form), so both receive the same
     * notifications. Recipients with no stored email are skipped.
     */
    String determineGoogleEmail(String studentId, String userType) {
        if (studentId == null || studentId.trim().isEmpty()) {
            return null;
        }
        try {
            MongoDatabase db = dbConnect.getDatabase();
            MongoCollection<Document> users = db.getCollection("students");
            Document user = users.find(new Document("studentID", studentId)).first();
            if (user == null) {
                System.out.println("[BookNotification] Student not found for email lookup: " + studentId);
                return null;
            }
            String email = user.getString("email");
            if (email == null || email.trim().isEmpty()) {
                System.out.println("[BookNotification] " + studentId + " has no email on file -> email skipped");
                return null;
            }
            return email.trim();
        } catch (Exception e) {
            System.err.println("[BookNotification] Email lookup failed for " + studentId + ": " + e.getMessage());
            return null;
        }
    }

    private static String recipientId(String recordId, String eventPrefix) {
        return eventPrefix + ":" + recordId;
    }

    private static String safe(String s) {
        return (s == null || s.trim().isEmpty()) ? "the book" : s.trim();
    }
}