package com.library.db;

import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoCursor;
import java.io.File;
import javax.servlet.ServletContext;
import javax.servlet.http.Part;
import org.bson.Document;

/**
 * Shared business-rule helpers for the Library Management System.
 */
public final class LibraryUtil {

    /** Maximum size (bytes) accepted for an uploaded book cover. */
    public static final long MAX_COVER_BYTES = 2L * 1024 * 1024;

    /** Relative path of the default cover placeholder. */
    public static final String DEFAULT_COVER = "/assets/img/book-cover-placeholder.svg";

    private LibraryUtil() {
    }

    /**
     * Default maximum simultaneous borrow limit per borrower type.
     * Visitors are read-only and cannot borrow.
     */
    public static int defaultBorrowLimit(String userType) {
        if (userType == null) {
            return 3;
        }
        switch (userType.trim().toLowerCase()) {
            case "employee":
                return 5;
            case "visitor":
                return 0;
            case "student":
            default:
                return 3;
        }
    }

    /**
     * Effective borrowing limit: the stored value if present, otherwise the
     * type default.
     */
    public static int borrowLimit(Document user) {
        if (user != null && user.get("borrowLimit") != null) {
            try {
                int v = ((Number) user.get("borrowLimit")).intValue();
                return v < 0 ? 0 : v;
            } catch (Exception e) {
                // fall through to default
            }
        }
        return defaultBorrowLimit(user == null ? null : user.getString("userType"));
    }

    /**
     * Normalised status of a borrow record. Handles records created before the
     * request workflow existed (legacy records have no "status" field).
     */
    public static String status(Document record) {
        if (record == null) {
            return "Pending";
        }
        String st = record.getString("status");
        if (st != null && !st.isEmpty()) {
            return st;
        }
        if (record.get("returnedDate") != null) {
            return "Returned";
        }
        return "Borrowed";
    }

    /** True when the record currently holds a copy (approved and not returned). */
    public static boolean isActiveLoan(Document record) {
        String st = status(record);
        return "Borrowed".equalsIgnoreCase(st) || (st == null && record != null && record.get("returnedDate") == null);
    }

    /** True when the record is an open request awaiting approval. */
    public static boolean isPending(Document record) {
        return "Pending".equalsIgnoreCase(status(record));
    }

    /** Count of books currently held by a borrower (active loans). */
    public static long activeLoanCount(MongoCollection<Document> issued, String studentId) {
        return issued.find(new Document("studentID.studentID", studentId))
                .into(new java.util.ArrayList<>()).stream()
                .filter(LibraryUtil::isActiveLoan)
                .count();
    }

    /** Next sequential STUxxxx borrower id. */
    public static String generateStudentId(MongoCollection<Document> collection) {
        int max = 0;
        MongoCursor<Document> cur = collection.find().iterator();
        while (cur.hasNext()) {
            String s = cur.next().getString("studentID");
            if (s != null && s.matches("STU\\d+")) {
                try {
                    int n = Integer.parseInt(s.substring(3));
                    if (n > max) {
                        max = n;
                    }
                } catch (NumberFormatException ignored) {
                    // skip malformed
                }
            }
        }
        cur.close();
        return "STU" + String.format("%03d", max + 1);
    }

    /* ------------------------------------------------------------------
     * Book cover handling
     * ------------------------------------------------------------------ */

    private static String trimToNull(String s) {
        if (s == null) {
            return null;
        }
        s = s.trim();
        return s.isEmpty() ? null : s;
    }

    /**
     * Resolved cover image for a book, following the precedence:
     * uploaded coverPath &gt; online coverURL &gt; legacy imagePath &gt; default
     * placeholder. Returned value is safe to use as an &lt;img&gt; src.
     */
    public static String bookCoverUrl(Document book, String contextPath) {
        String ctx = contextPath == null ? "" : contextPath;
        if (book == null) {
            return ctx + DEFAULT_COVER;
        }
        String path = trimToNull(book.getString("coverPath"));
        if (path != null) {
            return path.startsWith("/") ? path : ctx + "/" + path;
        }
        String url = trimToNull(book.getString("coverURL"));
        if (url != null) {
            return url;
        }
        String legacy = trimToNull(book.getString("imagePath"));
        if (legacy != null) {
            if (legacy.startsWith("http://") || legacy.startsWith("https://")
                    || legacy.startsWith("/") || legacy.startsWith("data:")) {
                return legacy;
            }
            return ctx + "/" + legacy;
        }
        return ctx + DEFAULT_COVER;
    }

    /** True when the book has a cover of its own (upload or URL), not just the placeholder. */
    public static boolean hasCover(Document book) {
        if (book == null) {
            return false;
        }
        return trimToNull(book.getString("coverPath")) != null
                || trimToNull(book.getString("coverURL")) != null
                || trimToNull(book.getString("imagePath")) != null;
    }

    /**
     * Original filename of the uploaded cover part, or null when absent.
     */
    public static String uploadedFileName(javax.servlet.http.HttpServletRequest request) {
        try {
            Part p = request.getPart("cover");
            return (p != null && p.getSize() > 0) ? p.getSubmittedFileName() : null;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * Saves an uploaded cover image to the webapp's uploads/covers folder.
     * Returns the relative path on success, or one of "SIZE" / "TYPE" /
     * null when nothing was uploaded or the file was rejected.
     */
    public static String saveBookCover(Part part, ServletContext servletContext) {
        try {
            if (part == null || part.getSize() == 0) {
                return null;
            }
            if (part.getSize() > MAX_COVER_BYTES) {
                return "SIZE";
            }
            String submitted = part.getSubmittedFileName();
            if (submitted == null) {
                return null;
            }
            String lower = submitted.toLowerCase();
            String ext;
            if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) {
                ext = ".jpg";
            } else if (lower.endsWith(".png")) {
                ext = ".png";
            } else if (lower.endsWith(".webp")) {
                ext = ".webp";
            } else {
                return "TYPE";
            }

            String name = "cover_" + System.currentTimeMillis()
                    + "_" + (int) (Math.random() * 90000 + 10000) + ext;
            String relDir = "uploads/covers";
            String absDir = servletContext.getRealPath("/" + relDir);
            if (absDir == null) {
                return null;
            }
            File dir = new File(absDir);
            if (!dir.exists()) {
                dir.mkdirs();
            }
            part.write(absDir + File.separator + name);
            return relDir + "/" + name;
        } catch (Exception e) {
            return null;
        }
    }
}