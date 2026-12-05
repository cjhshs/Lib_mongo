<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import="org.bson.*,java.util.Date,java.text.SimpleDateFormat"
	import= "static com.mongodb.client.model.Filters.*"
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
	String status = request.getParameter("status");
	MongoCollection<Document> collection = db.getCollection("issuedbooks");
	Document q = new Document();
	if("borrowed".equals(status)) {
		q.append("status", "Borrowed");
	} else if("returned".equals(status)) {
		q.append("status", "Returned");
	} else if("pending".equals(status)) {
		q.append("status", "Pending");
	} else if("rejected".equals(status)) {
		q.append("status", "Rejected");
	}
	FindIterable<Document> findIterable = collection.find(q).sort(new Document("requestedDate", -1));
	MongoCursor<Document> cursor = findIterable.iterator();
	java.util.Date today = java.util.Date.from(java.time.LocalDate.now().atStartOfDay(java.time.ZoneId.systemDefault()).toInstant());
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Borrow Records</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Borrow Records</h4>
            <div class="d-flex flex-wrap gap-2 mb-3">
                <a href="issued-list.jsp" class="btn btn-sm <%= status == null ? "btn-primary" : "btn-outline-secondary" %>">All</a>
                <a href="issued-list.jsp?status=borrowed" class="btn btn-sm <%= "borrowed".equals(status) ? "btn-primary" : "btn-outline-secondary" %>">Active Loans</a>
                <a href="issued-list.jsp?status=pending" class="btn btn-sm <%= "pending".equals(status) ? "btn-primary" : "btn-outline-secondary" %>">Pending</a>
                <a href="issued-list.jsp?status=returned" class="btn btn-sm <%= "returned".equals(status) ? "btn-primary" : "btn-outline-secondary" %>">Returned</a>
                <a href="issued-list.jsp?status=rejected" class="btn btn-sm <%= "rejected".equals(status) ? "btn-primary" : "btn-outline-secondary" %>">Rejected</a>
            </div>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-collection me-2"></i>Borrow Records</div>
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
                                    <th>Book Name</th>
                                    <th>ISBN</th>
                                    <th>Issued</th>
                                    <th>Due</th>
                                    <th>Returned</th>
                                    <th>Status</th>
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
		String bookName = bookDoc == null ? null : bookDoc.getString("bookname");
		String isbn = bookDoc == null ? null : bookDoc.getString("isbn");
		String st = LibraryUtil.status(myDoc);
		Date date = myDoc.getDate("issuedDate");
		Date due = myDoc.getDate("dueDate");
		Date retdate = myDoc.getDate("returnedDate");
		boolean overdue = "Borrowed".equalsIgnoreCase(st) && due != null && due.before(today);
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=stdName == null ? "N/A" : stdName%></td>
                                    <td><%=bookName == null ? "N/A" : bookName%></td>
                                    <td><%=isbn == null ? "N/A" : isbn%></td>
                                    <td><%=date == null ? "N/A" : DateFor.format(date)%></td>
                                    <td><%=due == null ? "N/A" : DateFor.format(due)%></td>
                                    <td><%=retdate == null ? "<span class=\"text-muted\">-</span>" : DateFor.format(retdate)%></td>
                                    <td>
<%
    String badge = "bg-secondary";
    if("Pending".equalsIgnoreCase(st)) badge = "bg-warning text-dark";
    else if("Borrowed".equalsIgnoreCase(st)) badge = overdue ? "bg-danger" : "bg-primary";
    else if("Returned".equalsIgnoreCase(st)) badge = "bg-success";
    else if("Rejected".equalsIgnoreCase(st)) badge = "bg-dark";
    out.println("<span class=\"badge " + badge + "\">" + st + (overdue ? " (Overdue)" : "") + "</span>");
%>
                                    </td>
                                    <td class="text-nowrap">
<% if("Borrowed".equalsIgnoreCase(st)) { %>
                                        <form method="post" action="confirm-return" class="d-inline">
                                            <input type="hidden" name="id" value="<%=myDoc.get("_id")%>" />
                                            <button type="submit" class="btn btn-action btn-outline-success rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Confirm Return" aria-label="Confirm return" onclick="return confirm('Confirm that the book has been physically returned?');"><i class="bi bi-arrow-return-left"></i></button>
                                        </form>
<% } else { %>
                                        <span class="text-muted">-</span>
<% } %>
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