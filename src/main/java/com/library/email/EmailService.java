package com.library.email;

import javax.mail.*;
import javax.mail.internet.InternetAddress;
import javax.mail.internet.MimeMessage;
import java.util.Properties;

/**
 * Service for sending emails via SMTP (JavaMail).
 * Requires SMTP configuration in WEB-INF/email.properties or environment variables.
 */
public class EmailService {

    /**
     * Send an email. Returns true on success, false on failure.
     */
    public boolean sendEmail(String toAddress, String subject, String body) {
        if (!EmailConfig.isConfigured()) {
            System.err.println("[EmailService] Email not configured. Skipping email send.");
            return false;
        }

        System.out.println("[EmailService] Attempting to send email to: " + toAddress);
        System.out.println("[EmailService] SMTP Host: " + EmailConfig.getSmtpHost() + ":" + EmailConfig.getSmtpPort());
        System.out.println("[EmailService] SMTP User: " + EmailConfig.getSmtpUser());

        Properties props = new Properties();
        props.put("mail.smtp.auth", "true");
        props.put("mail.smtp.starttls.enable", "true");
        props.put("mail.smtp.host", EmailConfig.getSmtpHost());
        props.put("mail.smtp.port", String.valueOf(EmailConfig.getSmtpPort()));
        props.put("mail.smtp.ssl.trust", EmailConfig.getSmtpHost());
        props.put("mail.smtp.connectiontimeout", "10000");
        props.put("mail.smtp.timeout", "10000");

        Session session = Session.getInstance(props, new Authenticator() {
            @Override
            protected PasswordAuthentication getPasswordAuthentication() {
                return new PasswordAuthentication(EmailConfig.getSmtpUser(), EmailConfig.getSmtpPassword());
            }
        });

        try {
            Message message = new MimeMessage(session);
            message.setFrom(new InternetAddress(EmailConfig.getFromAddress(), "Chris Library"));
            message.setRecipients(Message.RecipientType.TO, InternetAddress.parse(toAddress));
            message.setSubject(subject);
            message.setText(body);

            Transport.send(message);
            System.out.println("[EmailService] Email sent successfully to " + toAddress);
            return true;
        } catch (AuthenticationFailedException e) {
            System.err.println("[EmailService] AUTHENTICATION FAILED - Check SMTP username and App Password: " + e.getMessage());
            return false;
        } catch (Exception e) {
            System.err.println("[EmailService] Failed to send email to " + toAddress + ": " + e.getClass().getSimpleName() + " - " + e.getMessage());
            return false;
        }
    }
}
