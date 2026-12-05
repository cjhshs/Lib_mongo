<%@page import="java.text.SimpleDateFormat,java.util.Date"
	import="com.mongodb.client.*,org.bson.Document" 
	import="org.bson.*"
	import= "static com.mongodb.client.model.Filters.*"
	import= "org.bson.types.ObjectId"
 	import="com.library.db.dbConnect"
 	import="com.library.db.LibraryUtil"%>
<%
	MongoDatabase db = dbConnect.getDatabase();	
%>
<%
if(session.getAttribute("login")==null)
{ 
	response.sendRedirect("index.jsp");
}
else
{ 
	String rid = request.getParameter("rid");
	String studentid=(String)session.getAttribute("stdid");
	if(rid == null)
	{
		response.sendRedirect("issued-books.jsp");
		return;
	}
	MongoCollection<Document> collectionBook = db.getCollection("issuedbooks");
	Document rec = collectionBook.find(eq("_id", new ObjectId(rid))).first();
	Document stdEmb = rec == null ? null : rec.get("studentID", Document.class);
	String recStdId = stdEmb == null ? null : stdEmb.getString("studentID");
	if(rec == null || studentid == null || !studentid.equals(recStdId))
	{
		response.sendRedirect("issued-books.jsp");
		return;
	}
	String st = LibraryUtil.status(rec);
	SimpleDateFormat DateFor = new SimpleDateFormat("yyyy-MM-dd");
	Document myDoc2 = rec.get("bookID", Document.class);
	String bookName = myDoc2 == null ? null : myDoc2.getString("bookname");
	String isbn = myDoc2 == null ? null : myDoc2.getString("isbn");
	Date req = rec.getDate("requestedDate");
	Date date = rec.getDate("issuedDate");
	Date due = rec.getDate("dueDate");
	Date retdate = rec.getDate("returnedDate");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Borrow Record</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Borrow Record</h4>
            <div class="row justify-content-center">
                <div class="col-lg-8 col-md-10 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-info-circle me-2"></i>Borrow Record</div>
                        <div class="card-body">
                            <dl class="row mb-0">
                                <dt class="col-sm-5">Book Name</dt><dd class="col-sm-7"><%=bookName == null ? "N/A" : bookName%></dd>
                                <dt class="col-sm-5">ISBN</dt><dd class="col-sm-7"><%=isbn == null ? "N/A" : isbn%></dd>
                                <dt class="col-sm-5">Status</dt>
                                <dd class="col-sm-7">
<%
    String badge = "bg-secondary";
    if("Pending".equalsIgnoreCase(st)) badge = "bg-warning text-dark";
    else if("Borrowed".equalsIgnoreCase(st)) badge = "bg-primary";
    else if("Returned".equalsIgnoreCase(st)) badge = "bg-success";
    else if("Rejected".equalsIgnoreCase(st)) badge = "bg-dark";
    out.println("<span class=\"badge " + badge + "\">" + st + "</span>");
%>
                                </dd>
                                <dt class="col-sm-5">Requested Date</dt><dd class="col-sm-7"><%=req == null ? "N/A" : DateFor.format(req)%></dd>
                                <dt class="col-sm-5">Issued Date</dt><dd class="col-sm-7"><%=date == null ? "N/A" : DateFor.format(date)%></dd>
                                <dt class="col-sm-5">Due Date</dt><dd class="col-sm-7"><%=due == null ? "N/A" : DateFor.format(due)%></dd>
                                <dt class="col-sm-5">Return Date</dt>
                                <dd class="col-sm-7"><%=retdate == null ? "<span class=\"text-danger fw-semibold\">Not returned yet</span>" : DateFor.format(retdate)%></dd>
                            </dl>
                            <hr />
                            <div class="alert alert-info mb-0">
                                <i class="bi bi-info-circle me-1"></i>Returning a book is handled by the library staff.
                                Please bring the book to the circulation desk so a librarian can confirm the return.
                            </div>
                            <a href="issued-books.jsp" class="btn btn-outline-secondary mt-3"><i class="bi bi-arrow-left me-1"></i>Back to My Books</a>
                        </div>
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