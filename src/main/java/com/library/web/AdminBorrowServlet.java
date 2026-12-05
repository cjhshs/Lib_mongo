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

import static com.mongodb.client.model.Filters.eq;
import static com.mongodb.client.model.Updates.inc;

/**
 * Administrator approves or rejects a Pending borrow request. Approving creates
 * an active loan: the borrow record moves to Borrowed with a due date and the
 * book's available copies decrease. Only the administrator can do this.
 */
@WebServlet("/admin/approve-borrow")
public class AdminBorrowServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("alogin") == null) {
            response.sendRedirect("../index.jsp");
            return;
        }

        String id = request.getParameter("id");
        String action = request.getParameter("action");
        if (id == null || id.isEmpty()) {
            response.sendRedirect("borrow-requests.jsp");
            return;
        }

        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> issued = db.getCollection("issuedbooks");
        MongoCollection<Document> books = db.getCollection("books");

        Document rec = issued.find(eq("_id", new ObjectId(id))).first();
        if (rec == null || !"Pending".equals(rec.getString("status"))) {
            session.setAttribute("error", "This request no longer exists or was already processed.");
            response.sendRedirect("borrow-requests.jsp");
            return;
        }

        Document bookEmb = rec.get("bookID", Document.class);
        ObjectId bookOid = bookEmb == null ? null : bookEmb.getObjectId("_id");
        String bookName = bookEmb == null ? null : bookEmb.getString("bookname");
        Document stdEmb = rec.get("studentID", Document.class);
        String borrowerSid = stdEmb == null ? null : stdEmb.getString("studentID");
        String borrowerType = stdEmb == null ? null : stdEmb.getString("userType");
        if (borrowerType == null || borrowerType.isEmpty()) borrowerType = "student";
        String recordId = rec.getObjectId("_id").toHexString();
        NotificationService ns = new NotificationService();

        if ("approve".equals(action)) {
            MongoCollection<Document> users = db.getCollection("students");
            if (borrowerSid != null) {
                Document borrower = users.find(new Document("studentID", borrowerSid)).first();
                int limit = LibraryUtil.borrowLimit(borrower);
                long active = LibraryUtil.activeLoanCount(issued, borrowerSid);
                if (limit > 0 && active >= limit) {
                    session.setAttribute("error", "Cannot approve: this borrower has reached their borrowing limit (" + limit + ").");
                    response.sendRedirect("borrow-requests.jsp");
                    return;
                }
            }
            Document book = bookOid == null ? null : books.find(eq("_id", bookOid)).first();
            if (book == null) {
                session.setAttribute("error", "The requested book no longer exists.");
                response.sendRedirect("borrow-requests.jsp");
                return;
            }
            int available = book.get("availableCopies") == null ? 0 : ((Number) book.get("availableCopies")).intValue();
            if (available <= 0) {
                session.setAttribute("error", "Cannot approve: the book is now out of stock.");
                response.sendRedirect("borrow-requests.jsp");
                return;
            }

            Date now = Date.from(LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant());
            Date due = Date.from(LocalDate.now().plusDays(14).atStartOfDay(ZoneId.systemDefault()).toInstant());
            issued.updateOne(eq("_id", new ObjectId(id)),
                    new Document("$set", new Document("status", "Borrowed")
                            .append("issuedDate", now)
                            .append("dueDate", due)));
            books.updateOne(eq("_id", bookOid), inc("availableCopies", -1));
            books.updateOne(eq("_id", bookOid), inc("totalBorrows", 1));

            if (borrowerSid != null) {
                try {
                    com.library.service.BookNotificationService bns = new com.library.service.BookNotificationService();
                    bns.notifyBookBorrowed(recordId, borrowerSid, borrowerType,
                            bookName, book.getString("author"), due, "admin");
                } catch (Exception e) {
                    System.err.println("Failed to notify borrower of approved borrow: " + e.getMessage());
                }
            }

            session.setAttribute("msg", "Borrow request approved. The book copy is now issued.");
        } else if ("reject".equals(action)) {
            Date now = Date.from(LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant());
            issued.updateOne(eq("_id", new ObjectId(id)),
                    new Document("$set", new Document("status", "Rejected").append("rejectedDate", now)));

            if (borrowerSid != null) {
                try {
                    Notification n = new Notification(borrowerSid, borrowerType, "admin", "admin",
                            Notification.Type.SYSTEM,
                            "Borrow request rejected",
                            "Your request to borrow \"" + (bookName != null ? bookName : "the book") + "\" was not approved. Please contact the library if you have questions.",
                            recordId);
                    ns.create(n);
                } catch (Exception e) {
                    System.err.println("Failed to notify borrower of rejection: " + e.getMessage());
                }
            }

            session.setAttribute("msg", "Borrow request rejected.");
        }

        response.sendRedirect("borrow-requests.jsp");
    }
}