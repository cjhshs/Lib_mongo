package com.library.web;

import com.library.db.LibraryUtil;
import com.library.db.PasswordUtil;
import com.library.db.dbConnect;
import com.library.model.Notification;
import com.library.service.NotificationService;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;
import org.bson.types.ObjectId;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;

import static com.mongodb.client.model.Updates.set;

/**
 * Administrator manages borrowers (students, employees, visitors): add new
 * users, edit classification / status / borrowing limit, and deactivate or
 * reactivate accounts. A user who still holds borrowed books cannot be
 * deactivated.
 */
@WebServlet("/admin/user-manage")
public class UserManageServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("alogin") == null) {
            response.sendRedirect("../index.jsp");
            return;
        }

        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> users = db.getCollection("students");
        MongoCollection<Document> issued = db.getCollection("issuedbooks");
        String action = request.getParameter("action");

        switch (action == null ? "" : action) {
            case "add":
                addUser(request, response, session, users);
                break;
            case "update":
                updateUser(request, response, session, users);
                break;
            case "toggle":
                toggleUser(request, response, session, users, issued);
                break;
            default:
                response.sendRedirect("manage-users.jsp");
        }
    }

    private void addUser(HttpServletRequest request, HttpServletResponse response,
                         HttpSession session, MongoCollection<Document> users) throws IOException {
        String fullName = safeParam(request, "fullName");
        String mobile = safeParam(request, "mobile");
        String email = safeParam(request, "email").trim();
        String password = request.getParameter("password");
        String userType = safeParam(request, "userType");
        if ("".equals(userType)) {
            userType = "student";
        }
        String limitStr = request.getParameter("borrowLimit");

        if ("".equals(fullName) || "".equals(email)) {
            session.setAttribute("error", "Full name and email are required.");
            response.sendRedirect("manage-users.jsp");
            return;
        }
        if (users.find(new Document("email", email)).first() != null) {
            session.setAttribute("error", "A user with that email already exists.");
            response.sendRedirect("manage-users.jsp");
            return;
        }
        if (password == null || password.isEmpty()) {
            password = "password123";
        }

        Document doc = new Document("studentID", LibraryUtil.generateStudentId(users))
                .append("fullName", fullName)
                .append("email", email)
                .append("mobile", mobile)
                .append("userType", userType)
                .append("status", "active")
                .append("password", PasswordUtil.hash(password));
        doc.append("borrowLimit", parseLimit(limitStr, LibraryUtil.defaultBorrowLimit(userType)));
        users.insertOne(doc);

        String newSid = doc.getString("studentID");
        try {
            Notification n = new Notification(newSid, userType, "admin", "admin",
                    Notification.Type.SYSTEM,
                    "Account created",
                    "Your library account has been created and approved. Welcome to Chris Library!",
                    null);
            new NotificationService().create(n);
        } catch (Exception e) {
            System.err.println("Failed to notify new user: " + e.getMessage());
        }

        session.setAttribute("msg", "User added successfully.");
        response.sendRedirect("manage-users.jsp");
    }

    private void updateUser(HttpServletRequest request, HttpServletResponse response,
                            HttpSession session, MongoCollection<Document> users) throws IOException {
        String id = request.getParameter("id");
        if (id == null || id.isEmpty()) {
            response.sendRedirect("manage-users.jsp");
            return;
        }
        Document user = users.find(new Document("_id", new ObjectId(id))).first();
        if (user == null) {
            session.setAttribute("error", "User not found.");
            response.sendRedirect("manage-users.jsp");
            return;
        }

        String fullName = safeParam(request, "fullName");
        String mobile = safeParam(request, "mobile");
        String userType = safeParam(request, "userType");
        if ("".equals(userType)) {
            userType = "student";
        }
        String status = "deactivated".equals(request.getParameter("status")) ? "deactivated" : "active";
        String password = request.getParameter("password");

        Document setDoc = new Document("fullName", fullName)
                .append("mobile", mobile)
                .append("userType", userType)
                .append("status", status)
                .append("borrowLimit", parseLimit(request.getParameter("borrowLimit"), LibraryUtil.defaultBorrowLimit(userType)));
        if (password != null && !password.isEmpty()) {
            setDoc.put("password", PasswordUtil.hash(password));
        }
        users.updateOne(new Document("_id", new ObjectId(id)), new Document("$set", setDoc));

        String previousStatus = user.getString("status");
        if (previousStatus == null) previousStatus = "active";
        if (!status.equalsIgnoreCase(previousStatus)) {
            String sid = user.getString("studentID");
            if (sid != null) {
                try {
                    String notifTitle = "deactivated".equalsIgnoreCase(status)
                            ? "Account deactivated" : "Account reactivated";
                    String notifMsg = "deactivated".equalsIgnoreCase(status)
                            ? "Your library account has been deactivated. Please contact the library administrator."
                            : "Your library account has been reactivated. You can log in again.";
                    Notification n = new Notification(sid, userType, "admin", "admin",
                            Notification.Type.SYSTEM, notifTitle, notifMsg, null);
                    new NotificationService().create(n);
                } catch (Exception e) {
                    System.err.println("Failed to notify user of status change: " + e.getMessage());
                }
            }
        }

        session.setAttribute("msg", "User updated successfully.");
        response.sendRedirect("manage-users.jsp");
    }

    private void toggleUser(HttpServletRequest request, HttpServletResponse response,
                            HttpSession session, MongoCollection<Document> users,
                            MongoCollection<Document> issued) throws IOException {
        String id = request.getParameter("id");
        if (id == null || id.isEmpty()) {
            response.sendRedirect("manage-users.jsp");
            return;
        }
        Document user = users.find(new Document("_id", new ObjectId(id))).first();
        if (user == null) {
            session.setAttribute("error", "User not found.");
            response.sendRedirect("manage-users.jsp");
            return;
        }

        String status = user.getString("status");
        boolean currentlyDeactivated = "deactivated".equalsIgnoreCase(status);
        if (!currentlyDeactivated) {
            String sid = user.getString("studentID");
            if (sid != null && LibraryUtil.activeLoanCount(issued, sid) > 0) {
                session.setAttribute("error", "This user has unreturned books and cannot be deactivated.");
                response.sendRedirect("manage-users.jsp");
                return;
            }
        }

        users.updateOne(new Document("_id", new ObjectId(id)),
                set("status", currentlyDeactivated ? "active" : "deactivated"));

        session.setAttribute("msg", "User " + (currentlyDeactivated ? "reactivated" : "deactivated") + ".");
        response.sendRedirect("manage-users.jsp");
    }

    private static String safeParam(HttpServletRequest request, String name) {
        String v = request.getParameter(name);
        return v == null ? "" : v;
    }

    private static int parseLimit(String s, int fallback) {
        if (s == null || s.trim().isEmpty()) {
            return fallback;
        }
        try {
            int v = Integer.parseInt(s.trim());
            return v < 0 ? 0 : v;
        } catch (NumberFormatException e) {
            return fallback;
        }
    }
}