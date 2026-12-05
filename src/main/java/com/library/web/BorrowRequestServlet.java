package com.library.web;

import com.library.db.LibraryUtil;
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
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Date;
import java.util.List;

/**
 * Handles a borrower submitting a borrow request. The request is stored as a
 * Pending record; the administrator approves or rejects it later. A visitor can
 * never submit a request.
 */
@WebServlet("/borrow-request")
public class BorrowRequestServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String email = session == null ? null : (String) session.getAttribute("login");
        String sid = session == null ? null : (String) session.getAttribute("stdid");

        if (email == null || sid == null) {
            response.sendRedirect("index.jsp");
            return;
        }

        String bookId = request.getParameter("bookid");
        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> users = db.getCollection("students");
        MongoCollection<Document> books = db.getCollection("books");
        MongoCollection<Document> issued = db.getCollection("issuedbooks");

        Document user = users.find(new Document("studentID", sid)).first();
        String userType = user == null ? null : user.getString("userType");
        if (userType == null) {
            userType = "student";
        }

        if ("visitor".equalsIgnoreCase(userType)) {
            session.setAttribute("error", "Visitors are read-only and cannot borrow books. Please contact the library to upgrade your account.");
            response.sendRedirect("borrowBook.jsp");
            return;
        }

        if (user != null && "deactivated".equalsIgnoreCase(user.getString("status"))) {
            session.setAttribute("error", "Your account has been deactivated. Please contact the library administrator.");
            response.sendRedirect("borrowBook.jsp");
            return;
        }

        Document book = (bookId == null || bookId.isEmpty()) ? null
                : books.find(new Document("_id", new ObjectId(bookId))).first();
        if (book == null) {
            session.setAttribute("error", "The selected book could not be found.");
            response.sendRedirect("borrowBook.jsp");
            return;
        }

        int available = book.get("availableCopies") == null ? 0 : ((Number) book.get("availableCopies")).intValue();
        if (available <= 0) {
            session.setAttribute("error", "This book is currently out of stock and cannot be borrowed.");
            response.sendRedirect("borrowBook.jsp?bookid=" + bookId);
            return;
        }

        int limit = LibraryUtil.borrowLimit(user);
        long activeLoans = LibraryUtil.activeLoanCount(issued, sid);
        if (activeLoans >= limit) {
            session.setAttribute("error", "You have reached your borrowing limit (" + limit + " books). Return a book first.");
            response.sendRedirect("borrowBook.jsp?bookid=" + bookId);
            return;
        }

        List<Document> same = issued.find(new Document("bookID._id", book.getObjectId("_id"))).into(new java.util.ArrayList<>());
        for (Document rec : same) {
            Document emb = rec.get("studentID", Document.class);
            String recSid = emb == null ? null : emb.getString("studentID");
            String st = LibraryUtil.status(rec);
            if (sid.equals(recSid) && ("Pending".equals(st) || LibraryUtil.isActiveLoan(rec))) {
                session.setAttribute("error", "You already have a pending request or an active loan for this book.");
                response.sendRedirect("borrowBook.jsp?bookid=" + bookId);
                return;
            }
        }

        Date now = Date.from(LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant());
        Document doc = new Document("bookID", book)
                .append("studentID", user)
                .append("status", "Pending")
                .append("requestedDate", now);
        issued.insertOne(doc);

        notifyAdminsOfNewRequest(db, sid, userType, user, book, doc.getObjectId("_id").toHexString());

        session.setAttribute("msg", "Borrow request submitted. The librarian will review your request.");
        response.sendRedirect("issued-books.jsp");
    }

    /**
     * Notify each administrator that a new borrow request was submitted. Runs only
     * once per request submission (never on page loads), so no duplicates occur.
     */
    private void notifyAdminsOfNewRequest(MongoDatabase db, String sid, String userType, Document user,
                                          Document book, String recordId) {
        try {
            String bookName = book != null ? book.getString("bookname") : "a book";
            String studentName = user != null && user.getString("fullName") != null
                    ? user.getString("fullName") : sid;
            NotificationService ns = new NotificationService();
            List<Document> admins = db.getCollection("admin").find().into(new java.util.ArrayList<>());
            for (Document adm : admins) {
                String aUser = adm.getString("username");
                if (aUser == null || aUser.trim().isEmpty() || aUser.equals(sid)) continue;
                Notification n = new Notification(aUser.trim(), "admin", sid, userType,
                        Notification.Type.SYSTEM,
                        "New borrow request",
                        studentName + " requested to borrow \"" + (bookName != null ? bookName : "a book") + "\".",
                        recordId);
                ns.create(n);
            }
        } catch (Exception e) {
            System.err.println("Failed to notify admins of borrow request: " + e.getMessage());
        }
    }
}