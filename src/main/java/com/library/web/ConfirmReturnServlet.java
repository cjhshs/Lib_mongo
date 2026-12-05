package com.library.web;

import com.library.db.dbConnect;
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
 * Administrator confirms that a borrower has physically returned a book. This
 * is the only way a loan is closed: the record moves to Returned with a return
 * date and the book's available copies increase. Borrowers cannot do this.
 */
@WebServlet("/admin/confirm-return")
public class ConfirmReturnServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("alogin") == null) {
            response.sendRedirect("../index.jsp");
            return;
        }

        String id = request.getParameter("id");
        if (id == null || id.isEmpty()) {
            response.sendRedirect("issued-list.jsp");
            return;
        }

        MongoDatabase db = dbConnect.getDatabase();
        MongoCollection<Document> issued = db.getCollection("issuedbooks");
        MongoCollection<Document> books = db.getCollection("books");

        Document rec = issued.find(eq("_id", new ObjectId(id))).first();
        if (rec == null) {
            session.setAttribute("error", "Borrow record not found.");
            response.sendRedirect("issued-list.jsp");
            return;
        }

        Document bookEmb = rec.get("bookID", Document.class);
        ObjectId bookOid = bookEmb == null ? null : bookEmb.getObjectId("_id");

        if (bookOid == null) {
            session.setAttribute("error", "The linked book no longer exists.");
            response.sendRedirect("issued-list.jsp");
            return;
        }

        books.updateOne(eq("_id", bookOid), inc("availableCopies", 1));

        Date now = Date.from(LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant());
        issued.updateOne(eq("_id", new ObjectId(id)),
                new Document("$set", new Document("status", "Returned").append("returnedDate", now)));

        Document stdEmb = rec.get("studentID", Document.class);
        String borrowerSid = stdEmb == null ? null : stdEmb.getString("studentID");
        String borrowerType = stdEmb == null ? null : stdEmb.getString("userType");
        if (borrowerType == null || borrowerType.isEmpty()) borrowerType = "student";
        String bookName = bookEmb != null ? bookEmb.getString("bookname") : "the book";
        String author = bookEmb != null ? bookEmb.getString("author") : null;
        String recordId = rec.getObjectId("_id").toHexString();
        if (borrowerSid != null) {
            try {
                new com.library.service.BookNotificationService()
                        .notifyBookReturned(recordId, borrowerSid, borrowerType, bookName, author, "admin");
            } catch (Exception e) {
                System.err.println("Failed to notify borrower of confirmed return: " + e.getMessage());
            }
        }

        session.setAttribute("msg", "Return confirmed. The book copy is now available in the library.");
        response.sendRedirect("issued-list.jsp");
    }
}