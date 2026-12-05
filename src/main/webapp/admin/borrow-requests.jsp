<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import="org.bson.*,java.util.Date,java.text.SimpleDateFormat"
	import= "static com.mongodb.client.model.Filters.*"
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
else
{
	MongoCollection<Document> collection = db.getCollection("issuedbooks");
	FindIterable<Document> findIterable = collection.find(eq("status", "Pending")).sort(new Document("requestedDate", 1));
	MongoCursor<Document> cursor = findIterable.iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Borrow Requests</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Borrow Requests</h4>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-inbox me-2"></i>Pending Approval</div>
                <div class="card-body">
<% if(session.getAttribute("msg") != null) { %>
                    <div class="alert alert-success alert-dismissible fade show" role="alert">
                        <i class="bi bi-check-circle me-1"></i><%=session.getAttribute("msg")%>
                        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
                    </div>
<% session.removeAttribute("msg"); } %>
<% if(session.getAttribute("error") != null) { %>
                    <div class="alert alert-danger alert-dismissible fade show" role="alert">
                        <i class="bi bi-exclamation-triangle me-1"></i><%=session.getAttribute("error")%>
                        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
                    </div>
<% session.removeAttribute("error"); } %>
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Borrower</th>
                                    <th>Type</th>
                                    <th>Book Name</th>
                                    <th>ISBN</th>
                                    <th>Requested</th>
                                    <th>Action</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	int cnt=1;
	SimpleDateFormat DateFor = new SimpleDateFormat("yyyy-MM-dd");
	boolean hasRow = false;
	while(cursor.hasNext())
	{
		hasRow = true;
		Document myDoc = cursor.next();
		Document stdDoc = myDoc.get("studentID", Document.class);
		Document bookDoc = myDoc.get("bookID", Document.class);
		String stdName = stdDoc == null ? null : stdDoc.getString("fullName");
		String stdEmail = stdDoc == null ? null : stdDoc.getString("email");
		String type = stdDoc == null ? "student" : stdDoc.getString("userType");
		if(type == null) type = "student";
		String bookName = bookDoc == null ? null : bookDoc.getString("bookname");
		String isbn = bookDoc == null ? null : bookDoc.getString("isbn");
		Date req = myDoc.getDate("requestedDate");
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=stdName == null ? "N/A" : stdName%><br /><small class="text-muted"><%=stdEmail == null ? "" : stdEmail%></small></td>
                                    <td>
<%
	String tBadge = "bg-primary";
	if("employee".equalsIgnoreCase(type)) tBadge = "bg-info text-dark";
	else if("visitor".equalsIgnoreCase(type)) tBadge = "bg-warning text-dark";
	out.println("<span class=\"badge " + tBadge + "\">" + type.substring(0,1).toUpperCase() + type.substring(1) + "</span>");
%>
                                    </td>
                                    <td><%=bookName == null ? "N/A" : bookName%></td>
                                    <td><%=isbn == null ? "N/A" : isbn%></td>
                                    <td><%=req == null ? "N/A" : DateFor.format(req)%></td>
                                    <td class="text-nowrap">
                                        <div class="d-flex gap-2">
                                        <form method="post" action="approve-borrow" class="d-inline">
                                            <input type="hidden" name="id" value="<%=myDoc.get("_id")%>" />
                                            <input type="hidden" name="action" value="approve" />
                                            <button type="submit" class="btn btn-action btn-outline-success rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Approve" aria-label="Approve request"><i class="bi bi-check-lg"></i></button>
                                        </form>
                                        <form method="post" action="approve-borrow" class="d-inline">
                                            <input type="hidden" name="id" value="<%=myDoc.get("_id")%>" />
                                            <input type="hidden" name="action" value="reject" />
                                            <button type="submit" class="btn btn-action btn-outline-danger rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Reject" aria-label="Reject request" onclick="return confirm('Reject this borrow request?');"><i class="bi bi-x-lg"></i></button>
                                        </form>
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
<% } %>