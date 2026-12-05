package com.library.email;

import java.text.SimpleDateFormat;
import java.util.Date;

/**
 * Builds the plain-text email subjects/bodies for book-related notifications.
 * Reuses the app's SMTP pipeline (EmailService + EmailExecutor); no hardcoded
 * book data is ever used.
 */
public final class BookEmailTemplates {

    private static final String LIBRARY_NAME = "Chris Library";
    private static final SimpleDateFormat DATE_FMT = new SimpleDateFormat("MMMM d, yyyy");

    private BookEmailTemplates() {
    }

    private static String safe(String s, String fallback) {
        return (s == null || s.trim().isEmpty()) ? fallback : s.trim();
    }

    private static String dueDate(Date due) {
        return due == null ? "N/A" : DATE_FMT.format(due);
    }

    private static String borrowDate(Date d) {
        return d == null ? "N/A" : DATE_FMT.format(d);
    }

    public static String subjectBorrowed(String bookName) {
        return "Book Borrowed - " + safe(bookName, "Book");
    }

    public static String bodyBorrowed(String bookName, String author, Date dueDate) {
        return "Hello,\n\n"
                + "You successfully borrowed:\n\n"
                + "Book: " + safe(bookName, "Book") + "\n"
                + "Author: " + safe(author, "N/A") + "\n"
                + "Due Date: " + dueDate(dueDate) + "\n\n"
                + "Please return the book before the due date.\n\n"
                + LIBRARY_NAME;
    }

    public static String subjectReturned(String bookName) {
        return "Book Returned - " + safe(bookName, "Book");
    }

    public static String bodyReturned(String bookName, String author) {
        return "Hello,\n\n"
                + "\"" + safe(bookName, "Book") + "\""
                + (author != null && !author.trim().isEmpty() ? " by " + author.trim() : "")
                + " has been successfully returned. Thank you!\n\n"
                + LIBRARY_NAME;
    }

    public static String subjectDueSoon(String bookName) {
        return "Book Due Soon - " + safe(bookName, "Book");
    }

    public static String bodyDueSoon(String bookName, long daysRemaining, Date dueDate) {
        return "Hello,\n\n"
                + "\"" + safe(bookName, "Book") + "\" is due in "
                + (daysRemaining <= 0 ? "0" : String.valueOf(daysRemaining))
                + " day" + (daysRemaining == 1 ? "" : "s")
                + " on " + dueDate(dueDate) + ".\n\n"
                + "Please return the book before the due date to avoid any issues.\n\n"
                + LIBRARY_NAME;
    }

    public static String subjectOverdue(String bookName) {
        return "Book Overdue - " + safe(bookName, "Book");
    }

    public static String bodyOverdue(String bookName, String author, Date issuedDate, Date dueDate, String fineText) {
        return "Hello,\n\n"
                + "\"" + safe(bookName, "Book") + "\""
                + (author != null && !author.trim().isEmpty() ? " by " + author.trim() : "")
                + " is overdue. Please return it as soon as possible.\n\n"
                + "Borrow date: " + borrowDate(issuedDate) + "\n"
                + "Due date: " + dueDate(dueDate) + "\n"
                + "Status: Overdue\n"
                + "Fine: " + (fineText == null || fineText.trim().isEmpty() ? "Please check with the library." : fineText.trim()) + "\n\n"
                + LIBRARY_NAME;
    }
}