<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import= "static com.mongodb.client.model.Filters.*"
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
	String q = request.getParameter("q");
	Document filter = new Document();
	if(q != null && !q.trim().isEmpty()) {
		String pat = java.util.regex.Pattern.quote(q);
		filter = new Document("$or", java.util.Arrays.asList(
				new Document("bookname", new Document("$regex", pat).append("$options", "i")),
				new Document("author", new Document("$regex", pat).append("$options", "i")),
				new Document("category", new Document("$regex", pat).append("$options", "i"))));
	}
	MongoCursor<Document> cursor = collection.find(filter).sort(new Document("bookname", 1)).iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Inventory</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Inventory</h4>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-boxes me-2"></i>Book Inventory</div>
                <div class="card-body">
                    <form class="row g-2 mb-3" method="get">
                        <div class="col-md-6 col-lg-4">
                            <input class="form-control" type="text" name="q" placeholder="Search by title, author or category..." value="<%=q == null ? "" : q%>" />
                        </div>
                        <div class="col-auto">
                            <button class="btn btn-primary" type="submit"><i class="bi bi-search me-1"></i>Search</button>
                            <% if(q != null && !q.isEmpty()){ %><a href="inventory.jsp" class="btn btn-outline-secondary">Clear</a><% } %>
                        </div>
                    </form>
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Book Name</th>
                                    <th>Category</th>
                                    <th>Author</th>
                                    <th>Total Copies</th>
                                    <th>Available</th>
                                    <th>Borrowed</th>
                                    <th>Status</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	int cnt=1;
	boolean hasRow=false;
	while(cursor.hasNext())
	{
		hasRow=true;
		Document book = cursor.next();
		int total = book.get("totalCopies") == null ? 0 : ((Number)book.get("totalCopies")).intValue();
		int available = book.get("availableCopies") == null ? 0 : ((Number)book.get("availableCopies")).intValue();
		int borrowed = Math.max(0, total - available);
		boolean inStock = available > 0;
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=book.getString("bookname") == null ? "N/A" : book.getString("bookname")%></td>
                                    <td><%=book.getString("category") == null ? "N/A" : book.getString("category")%></td>
                                    <td><%=book.getString("author") == null ? "N/A" : book.getString("author")%></td>
                                    <td><%=total%></td>
                                    <td><%=available%></td>
                                    <td><%=borrowed%></td>
                                    <td><span class="badge <%= inStock ? "bg-success" : "bg-danger" %>"><%= inStock ? "Available" : "Out of Stock" %></span></td>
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
<% } %>