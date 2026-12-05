package com.library.web;

import com.library.db.dbConnect;
import com.library.email.EmailConfig;
import com.library.jobs.BookNotificationScheduler;
import com.library.service.MessageService;
import com.library.service.NotificationService;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;
import javax.servlet.annotation.WebListener;

/**
 * Initializes shared application config (email/SMTP) when the app starts up,
 * before any servlet or websocket uses it.
 */
@WebListener
public class AppContextListener implements ServletContextListener {

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        EmailConfig.init(sce.getServletContext());
        System.out.println("[AppContextListener] Email config = " + (EmailConfig.isConfigured() ? "configured" : "NOT configured"));

        // Ensure a sparse unique index exists so book notifications are idempotent
        NotificationService.ensureDedupeIndex();

        // Start the due-date / overdue scanner (idempotent, runs daily)
        try {
            BookNotificationScheduler.start();
        } catch (Exception e) {
            System.err.println("[AppContextListener] Book notification scheduler failed to start: " + e.getMessage());
        }

        // Backfill conversationKey for any old messages
        try {
            new MessageService().backfillConversationKeys();
        } catch (Exception e) {
            System.err.println("[AppContextListener] Conversation key backfill failed: " + e.getMessage());
        }

        // Ensure admin has an email address set
        try {
            ensureAdminEmail();
        } catch (Exception e) {
            System.err.println("[AppContextListener] Admin email check failed: " + e.getMessage());
        }
    }

    /**
     * If the admin document in MongoDB has no email, set it from the system
     * SMTP user (the configured Gmail account) so outgoing emails work.
     */
    private void ensureAdminEmail() {
        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> admins = db.getCollection("admin");
        Document adminDoc = admins.find().first();
        if (adminDoc == null) {
            System.out.println("[AppContextListener] No admin account found in database");
            return;
        }

        String currentEmail = adminDoc.getString("email");
        String systemEmail = EmailConfig.getSmtpUser();

        if (currentEmail == null || currentEmail.trim().isEmpty()) {
            if (systemEmail != null && !systemEmail.trim().isEmpty()) {
                admins.updateOne(
                        new Document("_id", adminDoc.getObjectId("_id")),
                        new Document("$set", new Document("email", systemEmail.trim()))
                );
                System.out.println("[AppContextListener] Admin had no email — set to system SMTP user: " + systemEmail);
            } else {
                System.out.println("[AppContextListener] WARNING: Admin has no email and no system SMTP user configured");
            }
        } else {
            System.out.println("[AppContextListener] Admin email: " + currentEmail);
        }
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
    }
}