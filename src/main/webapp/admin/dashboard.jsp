<%@page 
import="com.mongodb.client.*,org.bson.Document" 
	import="org.bson.*,java.util.Date,java.text.SimpleDateFormat"
	import= "static com.mongodb.client.model.Filters.*"
	import= "static com.mongodb.client.model.Updates.*"
	import= "org.bson.types.ObjectId"
  import="com.library.db.dbConnect"%>
<%
	MongoDatabase db = dbConnect.getDatabase();
%>
<%
if(session.getAttribute("alogin")==null)
{ 
	response.sendRedirect("../index.jsp");
}
else {
	MongoCollection<Document> books = db.getCollection("books");
	MongoCollection<Document> issued = db.getCollection("issuedbooks");
	MongoCollection<Document> students = db.getCollection("students");
	MongoCollection<Document> authors = db.getCollection("authors");
	MongoCollection<Document> categories = db.getCollection("categories");

	long totalBooks = books.countDocuments();
	long totalAvailable = books.find().into(new java.util.ArrayList<>()).stream()
			.mapToLong(b -> b.get("availableCopies") == null ? 0 : ((Number) b.get("availableCopies")).longValue()).sum();
	long borrowed = issued.find(new Document("returnedDate", null)).into(new java.util.ArrayList<>()).stream()
			.filter(d -> { String s = d.getString("status"); return "Borrowed".equals(s) || s == null; }).count();
	long returned = issued.countDocuments(ne("returnedDate", null));
	long totalStudents = students.countDocuments();
	long totalAuthors = authors.countDocuments();
	long totalCategories = categories.countDocuments();
	long pendingRequests = issued.countDocuments(eq("status", "Pending"));
	long totalIssued = issued.countDocuments();
	java.util.List<Document> recent = issued.find().sort(new Document("requestedDate", -1)).limit(6).into(new java.util.ArrayList<>());
	java.text.SimpleDateFormat rdf = new java.text.SimpleDateFormat("yyyy-MM-dd");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Admin Dashboard</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Admin Dashboard</h4>
            <div class="row g-3">
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="manage-books.jsp" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-book stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=totalBooks%></h3>
                                <p class="stat-tile-label mb-0">Total Books</p>
                            </div>
                        </div>
                    </a>
                </div>
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="inventory.jsp" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-box-seam stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=totalAvailable%></h3>
                                <p class="stat-tile-label mb-0">Available Books</p>
                            </div>
                        </div>
                    </a>
                </div>
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="issued-list.jsp?status=borrowed" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-collection stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=borrowed%></h3>
                                <p class="stat-tile-label mb-0">Borrowed Books</p>
                            </div>
                        </div>
                    </a>
                </div>
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="manage-users.jsp" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-people stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=totalStudents%></h3>
                                <p class="stat-tile-label mb-0">Total Users</p>
                            </div>
                        </div>
                    </a>
                </div>
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="borrow-requests.jsp" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-inbox stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=pendingRequests%></h3>
                                <p class="stat-tile-label mb-0">Pending Requests</p>
                            </div>
                        </div>
                    </a>
                </div>
                <div class="col-6 col-md-4 col-xl-2">
                    <a href="manage-categories.jsp" class="card-link">
                        <div class="card stat-tile h-100">
                            <div class="card-body">
                                <i class="bi bi-tags stat-tile-icon"></i>
                                <h3 class="stat-tile-value mb-0"><%=totalCategories%></h3>
                                <p class="stat-tile-label mb-0">Categories</p>
                            </div>
                        </div>
                    </a>
                </div>
            </div>

            <div class="card shadow-sm mt-4">
                <div class="card-header"><i class="bi bi-clock-history me-2"></i>Recent Borrow Activity</div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Borrower</th>
                                    <th>Book</th>
                                    <th>Requested</th>
                                    <th>Status</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	int rc=1;
	for(Document rec : recent)
	{
		Document stdDoc = rec.get("studentID", Document.class);
		Document bookDoc = rec.get("bookID", Document.class);
		String stdName = stdDoc == null ? null : stdDoc.getString("fullName");
		String bookName = bookDoc == null ? null : bookDoc.getString("bookname");
		Date rdate = rec.getDate("requestedDate");
		String st = rec.getString("status");
		if(st == null) st = rec.get("returnedDate") == null ? "Borrowed" : "Returned";
%>
                                <tr>
                                    <td><%=rc%></td>
                                    <td><%=stdName == null ? "N/A" : stdName%></td>
                                    <td><%=bookName == null ? "N/A" : bookName%></td>
                                    <td><%=rdate == null ? "N/A" : rdf.format(rdate)%></td>
                                    <td>
<%
	String badge = "bg-secondary";
	if("Pending".equalsIgnoreCase(st)) badge = "bg-warning text-dark";
	else if("Borrowed".equalsIgnoreCase(st)) badge = "bg-primary";
	else if("Returned".equalsIgnoreCase(st)) badge = "bg-success";
	else if("Rejected".equalsIgnoreCase(st)) badge = "bg-dark";
	out.println("<span class=\"badge " + badge + "\">" + st + "</span>");
%>
                                    </td>
                                </tr>
<%
		rc++;
	}
	if(recent.isEmpty()) out.println("<tr><td colspan=\"5\" class=\"text-center text-muted py-3\">No activity yet.</td></tr>");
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
</body>
</html>
<% } %>