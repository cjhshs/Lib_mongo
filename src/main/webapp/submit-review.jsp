<%@page import="com.mongodb.client.*,org.bson.Document" 
    import= "static com.mongodb.client.model.Filters.*"
    import= "static com.mongodb.client.model.Aggregates.*"
    import= "static com.mongodb.client.model.Accumulators.*"
    import= "static com.mongodb.client.model.Updates.*"
    import= "org.bson.types.ObjectId"
    import="com.library.db.dbConnect"
    import="java.util.Date"
    import="java.util.Arrays"%>
<%
    if (session.getAttribute("login") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    
    String bookId = request.getParameter("bookId");
    String ratingStr = request.getParameter("rating");
    String comment = request.getParameter("comment");
    
    if (bookId == null || bookId.trim().isEmpty() || ratingStr == null || comment == null || comment.trim().isEmpty()) {
        session.setAttribute("error", "All fields are required.");
        response.sendRedirect("book-detail.jsp?id=" + bookId);
        return;
    }
    
    int rating;
    try {
        rating = Integer.parseInt(ratingStr);
        if (rating < 1 || rating > 5) throw new NumberFormatException();
    } catch (NumberFormatException e) {
        session.setAttribute("error", "Invalid rating value.");
        response.sendRedirect("book-detail.jsp?id=" + bookId);
        return;
    }
    
    String studentId = (String) session.getAttribute("stdid");
    String studentName = (String) session.getAttribute("userName");
    
    MongoDatabase db = dbConnect.getDatabase();
    MongoCollection<Document> reviews = db.getCollection("reviews");
    MongoCollection<Document> books = db.getCollection("books");
    
    // Check if already reviewed
    Document existing = reviews.find(and(eq("bookId", new ObjectId(bookId)), eq("studentId", studentId))).first();
    if (existing != null) {
        session.setAttribute("error", "You have already reviewed this book.");
        response.sendRedirect("book-detail.jsp?id=" + bookId);
        return;
    }
    
    // Insert review
    Document review = new Document("bookId", new ObjectId(bookId))
        .append("studentId", studentId)
        .append("studentName", studentName != null ? studentName : "Anonymous")
        .append("rating", rating)
        .append("comment", comment.trim())
        .append("createdAt", new Date());
    reviews.insertOne(review);
    
    // Update book stats (avgRating, reviewCount)
    Document stats = reviews.aggregate(Arrays.asList(
        match(eq("bookId", new ObjectId(bookId))),
        group(null, avg("avgRating", "$rating"), sum("reviewCount", 1))
    )).first();
    
    if (stats != null) {
        double avg = stats.getDouble("avgRating");
        int count = stats.getInteger("reviewCount");
        // Round to 1 decimal place
        double roundedAvg = Math.round(avg * 10.0) / 10.0;
        
        books.updateOne(eq("_id", new ObjectId(bookId)),
            combine(set("avgRating", roundedAvg), set("reviewCount", count)));
    }
    
    session.setAttribute("msg", "Review submitted successfully!");
    response.sendRedirect("book-detail.jsp?id=" + bookId);
%>