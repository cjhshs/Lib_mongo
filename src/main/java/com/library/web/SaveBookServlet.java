package com.library.web;

import com.mongodb.client.MongoCollection;
import com.library.db.dbConnect;
import com.library.db.LibraryUtil;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.MultipartConfig;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import org.bson.Document;
import org.bson.types.ObjectId;

import static com.mongodb.client.model.Filters.eq;

/**
 * Handles both add-book and edit-book submissions, including book-cover
 * uploads (multipart). Uploaded covers take priority over an online URL.
 */
@WebServlet("/admin/save-book")
@MultipartConfig(maxFileSize = 2097152, maxRequestSize = 8388608)
public class SaveBookServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        if (req.getSession().getAttribute("alogin") == null) {
            resp.sendRedirect(req.getContextPath() + "/index.jsp");
            return;
        }

        String bookid = req.getParameter("bookid");
        boolean edit = bookid != null && !bookid.trim().isEmpty();

        String bookname = req.getParameter("bookname");
        String category = req.getParameter("category");
        String author = req.getParameter("author");
        String isbn = req.getParameter("isbn");
        String publisher = req.getParameter("publisher");
        String year = req.getParameter("publicationYear");
        String description = req.getParameter("description");
        String language = req.getParameter("language");
        String shelf = req.getParameter("shelfLocation");
        String coverURL = req.getParameter("coverURL");
        String copiesStr = req.getParameter("totalCopies");
        String availStr = req.getParameter("availableCopies");

        int totalCopies = 1;
        try {
            totalCopies = Math.max(1, Integer.parseInt(copiesStr.trim()));
        } catch (Exception e) {
            totalCopies = 1;
        }
        int availableCopies = totalCopies;
        if (edit) {
            try {
                availableCopies = Math.min(totalCopies, Math.max(0, Integer.parseInt(availStr.trim())));
            } catch (Exception e) {
                // keep the total
            }
        }

        String coverRel = null;
        String coverError = null;
        String result = LibraryUtil.saveBookCover(req.getPart("cover"), getServletContext());
        if ("SIZE".equals(result)) {
            coverError = "Cover image is too large. Maximum size is 2 MB.";
        } else if ("TYPE".equals(result)) {
            coverError = "Invalid cover file type. Allowed: JPG, JPEG, PNG, WEBP.";
        } else {
            coverRel = result;
        }

        if (coverError != null) {
            req.getSession().setAttribute("error", coverError);
            resp.sendRedirect(edit ? "edit-book.jsp?bookid=" + bookid : "add-book.jsp");
            return;
        }

        MongoCollection<Document> books = dbConnect.getDatabase().getCollection("books");

        if (edit) {
            Document set = new Document("bookname", bookname)
                    .append("category", category)
                    .append("author", author)
                    .append("isbn", isbn)
                    .append("publisher", publisher)
                    .append("publicationYear", year)
                    .append("description", description)
                    .append("language", language)
                    .append("shelfLocation", shelf)
                    .append("totalCopies", totalCopies)
                    .append("availableCopies", availableCopies);
            if (coverRel != null) {
                set.append("coverPath", coverRel);
                set.append("coverFilename", LibraryUtil.uploadedFileName(req));
                set.remove("coverURL");
            } else if (coverURL != null && !coverURL.trim().isEmpty()) {
                set.append("coverURL", coverURL.trim());
            }
            books.updateOne(eq("_id", new ObjectId(bookid)), new Document("$set", set));
            req.getSession().setAttribute("msg", "Book Info updated successfully");
        } else {
            Document doc = new Document("bookname", bookname)
                    .append("category", category)
                    .append("author", author)
                    .append("isbn", isbn)
                    .append("publisher", publisher)
                    .append("publicationYear", year)
                    .append("description", description)
                    .append("language", language)
                    .append("shelfLocation", shelf)
                    .append("totalCopies", totalCopies)
                    .append("availableCopies", totalCopies)
                    .append("price", "N/A");
            if (coverRel != null) {
                doc.append("coverPath", coverRel);
                doc.append("coverFilename", LibraryUtil.uploadedFileName(req));
            } else if (coverURL != null && !coverURL.trim().isEmpty()) {
                doc.append("coverURL", coverURL.trim());
            }
            books.insertOne(doc);
            req.getSession().setAttribute("msg", "Book Listed successfully");
        }

        resp.sendRedirect("manage-books.jsp");
    }
}
