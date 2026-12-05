package com.library.email;

import javax.servlet.ServletContext;
import java.io.InputStream;
import java.util.Properties;

/**
 * Configuration for email (SMTP) settings.
 * Loads from environment variables or WEB-INF/email.properties.
 */
public class EmailConfig {

    private static String smtpHost;
    private static int smtpPort = 587;
    private static String smtpUser;
    private static String smtpPassword;
    private static String fromAddress;
    private static String adminEmail;
    private static boolean initialized = false;

    public static synchronized void init(ServletContext context) {
        if (initialized) return;

        smtpHost = System.getenv("SMTP_HOST");
        String portStr = System.getenv("SMTP_PORT");
        smtpUser = System.getenv("SMTP_USER");
        smtpPassword = System.getenv("SMTP_PASSWORD");
        fromAddress = System.getenv("EMAIL_FROM");
        adminEmail = System.getenv("ADMIN_EMAIL");

        if (portStr != null && !portStr.isEmpty()) {
            try { smtpPort = Integer.parseInt(portStr); } catch (NumberFormatException ignored) {}
        }

        if (isNullOrEmpty(smtpHost) || isNullOrEmpty(smtpUser)) {
            Properties props = new Properties();
            if (context != null) {
                try (InputStream is = context.getResourceAsStream("/WEB-INF/email.properties")) {
                    if (is != null) props.load(is);
                } catch (Exception ignored) {}
            }
            if (isNullOrEmpty(smtpHost)) smtpHost = props.getProperty("SMTP_HOST", "smtp.gmail.com");
            if (smtpPort == 587) {
                String p = props.getProperty("SMTP_PORT");
                if (p != null) try { smtpPort = Integer.parseInt(p); } catch (NumberFormatException ignored) {}
            }
            if (isNullOrEmpty(smtpUser)) smtpUser = props.getProperty("SMTP_USER");
            if (isNullOrEmpty(smtpPassword)) smtpPassword = props.getProperty("SMTP_PASSWORD");
            if (isNullOrEmpty(fromAddress)) fromAddress = props.getProperty("EMAIL_FROM");
            if (isNullOrEmpty(adminEmail)) adminEmail = props.getProperty("ADMIN_EMAIL");
        }

        if (isNullOrEmpty(fromAddress)) fromAddress = smtpUser;
        initialized = true;
    }

    public static String getSmtpHost() { return smtpHost != null ? smtpHost : "smtp.gmail.com"; }
    public static int getSmtpPort() { return smtpPort; }
    public static String getSmtpUser() { return smtpUser != null ? smtpUser : ""; }
    public static String getSmtpPassword() { return smtpPassword != null ? smtpPassword : ""; }
    public static String getFromAddress() { return fromAddress != null ? fromAddress : smtpUser; }
    public static String getAdminEmail() { return adminEmail != null ? adminEmail : ""; }

    public static boolean isConfigured() {
        return !isNullOrEmpty(smtpHost) && !isNullOrEmpty(smtpUser) && !isNullOrEmpty(smtpPassword);
    }

    private static boolean isNullOrEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }
}
