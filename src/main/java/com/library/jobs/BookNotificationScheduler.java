package com.library.jobs;

import com.library.db.dbConnect;
import com.library.service.BookNotificationService;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * Periodic scanner that turns active loans into due-date reminders and overdue
 * notices (Library notification + Gmail when the user has a connected Google
 * account). Started once by AppContextListener.
 *
 * Idempotency: BookNotificationService keys every event on the borrow record
 * id (BOOK_DUE_SOON:&lt;recordId&gt;, BOOK_OVERDUE:&lt;recordId&gt;) with a unique
 * sparse index, so even though this scan runs repeatedly the reminder/overdue
 * notice is created exactly once per loan. Existing notification IDs are stored
 * in MongoDB — no in-memory state means restarts cannot duplicate either.
 */
public final class BookNotificationScheduler {

    private static final long INITIAL_DELAY_SECONDS = 15;
    private static final long PERIOD_HOURS = 6;
    private static final int DUE_SOON_DAYS = 3;

    private static volatile boolean started = false;

    private BookNotificationScheduler() {
    }

    public static synchronized void start() {
        if (started) {
            return;
        }
        ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "book-notification-scheduler");
            t.setDaemon(true);
            return t;
        });
        executor.scheduleWithFixedDelay(BookNotificationScheduler::scan,
                INITIAL_DELAY_SECONDS, TimeUnit.HOURS.toSeconds(PERIOD_HOURS), TimeUnit.SECONDS);
        started = true;
        System.out.println("[BookNotification] Due/overdue scanner started "
                + "(initial " + INITIAL_DELAY_SECONDS + "s, every " + PERIOD_HOURS + "h)");
    }

    private static void scan() {
        try {
            long startedAt = System.currentTimeMillis();
            MongoDatabase db = dbConnect.getDatabase();
            MongoCollection<Document> issued = db.getCollection("issuedbooks");
            BookNotificationService bns = new BookNotificationService();

            int borrowed = 0;
            int dueSoon = 0;
            int overdue = 0;

            for (Document rec : issued.find().into(new java.util.ArrayList<>())) {
                if (!isActiveLoan(rec)) {
                    continue;
                }
                borrowed++;

                String recordId = rec.getObjectId("_id").toHexString();
                Document bookEmb = rec.get("bookID", Document.class);
                Document stdEmb = rec.get("studentID", Document.class);
                String bookName = bookEmb == null ? null : bookEmb.getString("bookname");
                String author = bookEmb == null ? null : bookEmb.getString("author");
                String sid = stdEmb == null ? null : stdEmb.getString("studentID");
                if (sid == null || sid.trim().isEmpty()) {
                    continue;
                }
                String userType = stdEmb != null && stdEmb.getString("userType") != null
                        ? stdEmb.getString("userType") : "student";

                Date dueDate = rec.getDate("dueDate");
                if (dueDate == null) {
                    continue;
                }
                LocalDate today = LocalDate.now();
                LocalDate due = dueDate.toInstant().atZone(ZoneId.systemDefault()).toLocalDate();
                long daysRemaining = ChronoUnit.DAYS.between(today, due);

                if (daysRemaining < 0) {
                    Date issuedDate = rec.getDate("issuedDate");
                    Number fine = rec.get("fine") instanceof Number ? (Number) rec.get("fine") : null;
                    bns.notifyOverdue(recordId, sid, userType, bookName, author, issuedDate, dueDate, fine, null);
                    overdue++;
                } else if (daysRemaining > 0 && daysRemaining <= DUE_SOON_DAYS) {
                    bns.notifyDueSoon(recordId, sid, userType, bookName, author, dueDate, daysRemaining);
                    dueSoon++;
                }
            }

            System.out.println("[BookNotification] Scan complete: activeLoans=" + borrowed
                    + " dueSoon=" + dueSoon + " overdue=" + overdue
                    + " in " + (System.currentTimeMillis() - startedAt) + "ms");

        } catch (Exception e) {
            System.err.println("[BookNotification] Due/overdue scan failed: " + e.getMessage());
        }
    }

    private static boolean isActiveLoan(Document rec) {
        if (rec == null) {
            return false;
        }
        String st = rec.getString("status");
        if (st != null && !st.isEmpty()) {
            return "Borrowed".equalsIgnoreCase(st);
        }
        return rec.getDate("returnedDate") == null;
    }
}