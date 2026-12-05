<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import= "static com.mongodb.client.model.Filters.*"
	import= "static com.mongodb.client.model.Updates.*"
	import= "org.bson.types.ObjectId"
	import="com.library.db.dbConnect"
	import="com.library.db.LibraryUtil"%>
<%
	MongoDatabase db = dbConnect.getDatabase();
%>
<%
if(session.getAttribute("alogin")==null)
{ 
	response.sendRedirect("../index.jsp");
}
else
{ 
	MongoCollection<Document> collection = db.getCollection("books");
	MongoCollection<Document> issued = db.getCollection("issuedbooks");
	
	String id=request.getParameter("del");
	if(id!=null)
	{
		Document activeLoan = issued.find(and(
				eq("bookID._id", new ObjectId(id)),
				or(eq("status", "Borrowed"), and(exists("status", false), eq("returnedDate", null))))).first();
		if(activeLoan != null)
		{
			session.setAttribute("error", "This book is currently borrowed and cannot be deleted.");
		}
		else
		{
			collection.deleteOne(eq("_id", new ObjectId(id)));
			session.setAttribute("delmsg","Book deleted successfully ");
		}
		response.sendRedirect("manage-books.jsp");
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Manage Books</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Manage Books</h4>
            <% if(session.getAttribute("error")!=null) { %>
            <div class="alert alert-danger alert-dismissible fade show"><strong>Error:</strong> <%=session.getAttribute("error")%><% session.setAttribute("error",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% if(session.getAttribute("msg")!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=session.getAttribute("msg")%><% session.setAttribute("msg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% if(session.getAttribute("updatemsg")!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=session.getAttribute("updatemsg")%><% session.setAttribute("updatemsg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% if(session.getAttribute("delmsg")!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=session.getAttribute("delmsg")%><% session.setAttribute("delmsg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-journal-bookmark me-2"></i>Books Listing</div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Cover</th>
                                    <th>Book Name</th>
                                    <th>Category</th>
                                    <th>Author</th>
                                    <th>ISBN</th>
                                    <th>Copies (Avail/Total)</th>
                                    <th>Action</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	MongoCursor<Document> cursor = collection.find().iterator();
	int cnt=1;
	while(cursor.hasNext())
	{
		Document myDoc = cursor.next();
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><img src="<%=LibraryUtil.bookCoverUrl(myDoc, request.getContextPath())%>" class="book-cover-thumb" alt="Cover" /></td>
                                    <td><%=myDoc.get("bookname")%></td>
                                    <td><%=myDoc.get("category")%></td>
                                    <td><%=myDoc.get("author")%></td>
                                    <td><%=myDoc.get("isbn")%></td>
                                    <td>
<%
	int totalB = myDoc.get("totalCopies") == null ? 0 : ((Number)myDoc.get("totalCopies")).intValue();
	int availB = myDoc.get("availableCopies") == null ? 0 : ((Number)myDoc.get("availableCopies")).intValue();
	out.println(availB + " / " + totalB);
	if(availB < 1) out.println(" <span class=\"badge bg-danger\">Out of Stock</span>");
%>
                                    </td>
                                    <td>
                                        <div class="d-flex gap-2">
                                            <a href="edit-book.jsp?bookid=<%=myDoc.get("_id")%>" class="btn btn-action btn-outline-primary rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Edit" aria-label="Edit book" tabindex="0"><i class="bi bi-pencil"></i></a>
                                            <a href="manage-books.jsp?del=<%=myDoc.get("_id")%>" class="btn btn-action btn-outline-danger rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Delete" aria-label="Delete book" tabindex="0" onclick="return confirm('Are you sure you want to delete?');"><i class="bi bi-trash"></i></a>
                                        </div>
                                    </td>
                                </tr>
<%
	 cnt=cnt+1;
	}
	cursor.close();
%>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="https://cdn.datatables.net/1.13.8/js/jquery.dataTables.min.js"></script>
    <script src="https://cdn.datatables.net/1.13.8/js/dataTables.bootstrap5.min.js"></script>
    <script src="../assets/js/custom.js"></script>
</body>
</html>
<% 
} 
%>