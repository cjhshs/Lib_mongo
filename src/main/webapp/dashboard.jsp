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
	if(session.getAttribute("login")==null)
   { 
	response.sendRedirect("index.jsp");
}
else{
	String sid=(String)session.getAttribute("stdid");
	String userType=(String)session.getAttribute("userType");
	if(userType==null) userType="student";
	boolean isVisitor="visitor".equalsIgnoreCase(userType);
	MongoCollection<Document> issuedColl = db.getCollection("issuedbooks");
	long borrowed = issuedColl.find(new Document("studentID.studentID", sid)).into(new java.util.ArrayList<>()).stream()
			.filter(d -> { String s=d.getString("status"); if("Borrowed".equalsIgnoreCase(s)) return true; if(s==null && d.get("returnedDate")==null) return true; return false; }).count();
	long pending = issuedColl.countDocuments(new Document("studentID.studentID", sid).append("status", "Pending"));
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Student Dashboard</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">My Dashboard</h4>
            <div class="row g-3">
                <div class="col-12 col-sm-6 col-lg-4">
                    <div class="card stat-card h-100">
                        <div class="card-body">
                            <div class="stat-icon"><i class="bi bi-collection"></i></div>
                            <div>
                                <h3 class="stat-value mb-0"><%=borrowed%></h3>
                                <p class="stat-label mb-0">Books on Loan</p>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="col-12 col-sm-6 col-lg-4">
                    <div class="card stat-card h-100">
                        <div class="card-body">
                            <div class="stat-icon"><i class="bi bi-hourglass-split"></i></div>
                            <div>
                                <h3 class="stat-value mb-0"><%=pending%></h3>
                                <p class="stat-label mb-0">Pending Requests</p>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="col-12 col-sm-6 col-lg-4">
                    <div class="card stat-card h-100">
                        <div class="card-body">
                            <div class="stat-icon"><i class="bi bi-book"></i></div>
                            <div>
                                <h3 class="stat-value mb-0"><%=db.getCollection("books").countDocuments()%></h3>
                                <p class="stat-label mb-0">Books in Library</p>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
            <div class="mt-4 d-flex flex-wrap gap-2">
                <% if(!isVisitor){ %>
                <a href="borrowBook.jsp" class="btn btn-primary"><i class="bi bi-plus-circle me-2"></i>Borrow a Book</a>
                <a href="issued-books.jsp" class="btn btn-outline-secondary"><i class="bi bi-arrow-return-left me-2"></i>View My Books</a>
                <% } else { %>
                <a href="issued-books.jsp" class="btn btn-outline-secondary"><i class="bi bi-arrow-return-left me-2"></i>View My Books</a>
                <% } %>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
<% } %>