package com.library.auth;

import com.library.db.LibraryUtil;
import com.library.db.dbConnect;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import com.mongodb.client.model.IndexOptions;
import com.mongodb.client.model.Indexes;
import org.bson.Document;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;
import java.util.Date;

import static com.mongodb.client.model.Filters.eq;
import static com.mongodb.client.model.Updates.combine;
import static com.mongodb.client.model.Updates.set;

/**
 * Manages authentication business logic, MongoDB user document creation/linking,
 * unique indexing, and HTTP session initialization for Google authenticated users.
 */
public class AuthService {

    public enum AuthResultStatus {
        SUCCESS,
        DEACTIVATED,
        INVALID_GOOGLE_IDENTITY,
        ERROR
    }

    public static class AuthResult {
        private final AuthResultStatus status;
        private final String message;
        private final Document userDoc;

        public AuthResult(AuthResultStatus status, String message, Document userDoc) {
            this.status = status;
            this.message = message;
            this.userDoc = userDoc;
        }

        public AuthResultStatus getStatus() {
            return status;
        }

        public String getMessage() {
            return message;
        }

        public Document getUserDoc() {
            return userDoc;
        }
    }

    private static boolean indexInitialized = false;

    /**
     * Ensures MongoDB students collection has a sparse unique index on 'googleId'.
     */
    public static synchronized void ensureIndices(MongoCollection<Document> collection) {
        if (indexInitialized) {
            return;
        }
        try {
            IndexOptions options = new IndexOptions().sparse(true).unique(true);
            collection.createIndex(Indexes.ascending("googleId"), options);
            indexInitialized = true;
        } catch (Exception e) {
            System.err.println("Note on googleId index creation: " + e.getMessage());
        }
    }

    /**
     * Process Google identity info, find/link/create user in MongoDB, and set up HTTP session.
     */
    public static AuthResult processGoogleLogin(Document googleUserInfo, HttpServletRequest request) {
        if (googleUserInfo == null) {
            return new AuthResult(AuthResultStatus.INVALID_GOOGLE_IDENTITY, "Invalid Google user response.", null);
        }

        String sub = googleUserInfo.getString("sub");
        String email = googleUserInfo.getString("email");
        Boolean emailVerified = googleUserInfo.getBoolean("email_verified");
        String name = googleUserInfo.getString("name");
        String picture = googleUserInfo.getString("picture");

        if (sub == null || sub.trim().isEmpty() || email == null || email.trim().isEmpty()) {
            return new AuthResult(AuthResultStatus.INVALID_GOOGLE_IDENTITY, "Missing verified email or Google identifier.", null);
        }

        if (emailVerified != null && !emailVerified) {
            return new AuthResult(AuthResultStatus.INVALID_GOOGLE_IDENTITY, "Google email is not verified.", null);
        }

        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> users = db.getCollection("students");
        ensureIndices(users);

        Document userDoc = users.find(eq("googleId", sub)).first();

        // 1. Existing Google Account
        if (userDoc != null) {
            String status = userDoc.getString("status");
            if ("deactivated".equalsIgnoreCase(status)) {
                return new AuthResult(AuthResultStatus.DEACTIVATED, "This account has been deactivated. Please contact the library administrator.", userDoc);
            }

            // Update lastLogin & picture if needed
            Date now = new Date();
            users.updateOne(eq("_id", userDoc.get("_id")),
                    combine(
                            set("lastLogin", now),
                            set("profileImage", picture != null ? picture : userDoc.getString("profileImage"))
                    ));

            userDoc.put("lastLogin", now);
            if (picture != null) {
                userDoc.put("profileImage", picture);
            }

            createApplicationSession(request, userDoc);
            return new AuthResult(AuthResultStatus.SUCCESS, "Success", userDoc);
        }

        // 2. Safe Account Linking by Email
        userDoc = users.find(eq("email", email.trim())).first();
        if (userDoc != null) {
            String status = userDoc.getString("status");
            if ("deactivated".equalsIgnoreCase(status)) {
                return new AuthResult(AuthResultStatus.DEACTIVATED, "This account has been deactivated. Please contact the library administrator.", userDoc);
            }

            Date now = new Date();
            users.updateOne(eq("_id", userDoc.get("_id")),
                    combine(
                            set("googleId", sub),
                            set("authProvider", "google"),
                            set("lastLogin", now),
                            set("profileImage", picture != null ? picture : userDoc.getString("profileImage"))
                    ));

            userDoc.put("googleId", sub);
            userDoc.put("authProvider", "google");
            userDoc.put("lastLogin", now);
            if (picture != null) {
                userDoc.put("profileImage", picture);
            }

            createApplicationSession(request, userDoc);
            return new AuthResult(AuthResultStatus.SUCCESS, "Account linked successfully", userDoc);
        }

        // 3. Create New User
        String studentId = LibraryUtil.generateStudentId(users);
        String displayName = (name != null && !name.trim().isEmpty()) ? name.trim() : email.substring(0, email.indexOf('@'));
        String userType = "student";
        Date now = new Date();

        Document newUser = new Document("studentID", studentId)
                .append("fullName", displayName)
                .append("email", email.trim())
                .append("googleId", sub)
                .append("authProvider", "google")
                .append("userType", userType)
                .append("status", "active")
                .append("borrowLimit", LibraryUtil.defaultBorrowLimit(userType))
                .append("createdAt", now)
                .append("lastLogin", now);

        if (picture != null && !picture.trim().isEmpty()) {
            newUser.append("profileImage", picture.trim());
        }

        users.insertOne(newUser);
        createApplicationSession(request, newUser);
        return new AuthResult(AuthResultStatus.SUCCESS, "New Google account registered", newUser);
    }

    /**
     * Initializes the standard server-side HTTP application session.
     */
    public static void createApplicationSession(HttpServletRequest request, Document userDoc) {
        HttpSession session = request.getSession(true);
        session.setAttribute("stdid", userDoc.getString("studentID"));
        session.setAttribute("login", userDoc.getString("email"));
        
        String userType = userDoc.getString("userType");
        if (userType == null || userType.isEmpty()) {
            userType = "student";
        }
        session.setAttribute("userType", userType);
        session.setAttribute("userName", userDoc.getString("fullName"));

        String profileImg = userDoc.getString("profileImage");
        if (profileImg != null && !profileImg.isEmpty()) {
            session.setAttribute("profileImage", profileImg);
        } else {
            session.removeAttribute("profileImage");
        }
    }
}
