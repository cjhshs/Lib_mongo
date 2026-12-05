package com.library.email;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Shared thread pool for sending emails asynchronously.
 * Prevents SMTP calls from blocking HTTP request threads.
 * Uses daemon threads so the app can shut down cleanly.
 */
public class EmailExecutor {

    private static final AtomicInteger counter = new AtomicInteger(0);

    private static final ExecutorService executor = Executors.newFixedThreadPool(2, r -> {
        Thread t = new Thread(r, "email-worker-" + counter.incrementAndGet());
        t.setDaemon(true);
        return t;
    });

    /**
     * Queue an email to be sent in the background.
     * Returns immediately — the caller does not wait for SMTP.
     */
    public static void sendAsync(String toAddress, String subject, String body,
                                  EmailCallback callback) {
        executor.submit(() -> {
            try {
                long start = System.currentTimeMillis();
                EmailService service = new EmailService();
                boolean sent = service.sendEmail(toAddress, subject, body);
                long elapsed = System.currentTimeMillis() - start;
                System.out.println("[EmailExecutor] Email to " + toAddress + " completed in " + elapsed + "ms — " + (sent ? "SENT" : "FAILED"));
                if (callback != null) {
                    callback.onComplete(sent);
                }
            } catch (Exception e) {
                System.err.println("[EmailExecutor] Email to " + toAddress + " failed: " + e.getMessage());
                if (callback != null) {
                    callback.onComplete(false);
                }
            }
        });
    }

    /**
     * Queue an email (fire-and-forget, no callback).
     */
    public static void sendAsync(String toAddress, String subject, String body) {
        sendAsync(toAddress, subject, body, null);
    }

    public interface EmailCallback {
        void onComplete(boolean sent);
    }
}
