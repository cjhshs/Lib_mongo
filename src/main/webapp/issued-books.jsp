<%@page 
    import="com.mongodb.client.*,org.bson.Document,org.bson.*,java.util.Date,java.text.SimpleDateFormat"
    import= "static com.mongodb.client.model.Filters.*"
    import= "org.bson.types.ObjectId"
    import="com.library.db.dbConnect"
    import="com.library.db.LibraryUtil"%>
<%
    MongoDatabase db = dbConnect.getDatabase();	
%>
<%
String email=(String)session.getAttribute("login");
if(email==null)
{   
    response.sendRedirect("index.jsp");
}
else
{ 
    String sid=(String)session.getAttribute("stdid");
    MongoCollection<Document> collectionBook = db.getCollection("issuedbooks");
    FindIterable<Document> findIterable = collectionBook.find(eq("studentID.studentID", sid)).sort(new Document("requestedDate", -1));
    MongoCursor<Document> cursor = findIterable.iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | My Borrowed Books</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">My Borrowed Books &amp; Requests</h4>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-collection me-2"></i>My Records</div>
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
                                    <th>Book Name</th>
                                    <th>ISBN</th>
                                    <th>Requested</th>
                                    <th>Issued</th>
                                    <th>Due</th>
                                    <th>Status</th>
                                    <th>Action</th>
                                </tr>
                            </thead>
                            <tbody>
<%
    int cnt=1;
    SimpleDateFormat DateFor = new SimpleDateFormat("yyyy-MM-dd");
    java.util.Date today = java.util.Date.from(java.time.LocalDate.now().atStartOfDay(java.time.ZoneId.systemDefault()).toInstant());
    boolean hasRow = false;
    while(cursor.hasNext())
    {
        hasRow = true;
        Document myDoc = cursor.next();
        Document myDoc2 = myDoc.get("bookID", Document.class);
        String bookName = myDoc2 == null ? null : myDoc2.getString("bookname");
        String isbn = myDoc2 == null ? null : myDoc2.getString("isbn");
        Date req = myDoc.getDate("requestedDate");
        Date date = myDoc.getDate("issuedDate");
        Date due = myDoc.getDate("dueDate");
        String st = LibraryUtil.status(myDoc);
        boolean overdue = "Borrowed".equalsIgnoreCase(st) && due != null && due.before(today);
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=bookName == null ? "N/A" : bookName%></td>
                                    <td><%=isbn == null ? "N/A" : isbn%></td>
                                    <td><%=req == null ? "N/A" : DateFor.format(req)%></td>
                                    <td><%=date == null ? "N/A" : DateFor.format(date)%></td>
                                    <td><%=due == null ? "N/A" : DateFor.format(due)%></td>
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
                                    <td class="text-nowrap"><a href="returnBooks.jsp?rid=<%=myDoc.get("_id")%>" class="btn btn-action btn-outline-secondary rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="View Details" aria-label="View details" tabindex="0"><i class="bi bi-eye"></i></a></td>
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
    <script src="assets/js/custom.js"></script>
</body>
</html>
<% } %>