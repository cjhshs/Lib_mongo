<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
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
else
{
	String rid = request.getParameter("id");
	String stdname = request.getParameter("stdname");
	String from = request.getParameter("from");
	String to = request.getParameter("to");

	MongoCollection<Document> collection = db.getCollection("issuedbooks");

	String msg = null;
	String error = null;

	String save = request.getParameter("save");
	if(rid != null && save != null)
	{
		try
		{
			int fine = Integer.parseInt(request.getParameter("fine"));
			collection.updateOne(eq("_id", new ObjectId(rid)), set("fine", fine));
			msg = "Fine updated successfully.";
		}
		catch (NumberFormatException e)
		{
			error = "Please enter a valid fine amount.";
		}
	}

	String clear = request.getParameter("clear");
	if(rid != null && clear != null)
	{
		collection.updateOne(eq("_id", new ObjectId(rid)), set("fine", null));
		msg = "Fine cleared successfully.";
	}

	Document rec = null;
	if(rid != null) { rec = collection.find(eq("_id", new ObjectId(rid))).first(); }

	Document bookDoc = rec != null ? rec.get("bookID", Document.class) : null;
	Document studentDoc = rec != null ? rec.get("studentID", Document.class) : null;
	String bookName = bookDoc != null ? bookDoc.getString("bookname") : null;
	String studentName = studentDoc != null ? studentDoc.getString("fullName") : null;
	Object fineVal = rec != null ? rec.get("fine") : null;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Set Fine</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Manage Fine</h4>
            <div class="row justify-content-center">
                <div class="col-lg-7 col-md-9 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-cash-coin me-2"></i>Fine Details</div>
                        <div class="card-body">
<% if(msg != null) { %>
                            <div class="alert alert-success alert-dismissible fade show" role="alert">
                                <i class="bi bi-check-circle me-1"></i><%=msg%>
                                <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
                            </div>
<% } if(error != null) { %>
                            <div class="alert alert-danger alert-dismissible fade show" role="alert">
                                <i class="bi bi-exclamation-triangle me-1"></i><%=error%>
                                <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
                            </div>
<% } %>
<% if(rec == null) { %>
                            <div class="alert alert-warning">Record not found.</div>
                            <a href="loanHistory.jsp" class="btn btn-secondary"><i class="bi bi-arrow-left me-1"></i>Back to Loan History</a>
<% } else { %>
                            <dl class="row mb-0">
                                <dt class="col-sm-5">Student Name</dt><dd class="col-sm-7"><%=studentName == null ? "N/A" : studentName%></dd>
                                <dt class="col-sm-5">Book Name</dt><dd class="col-sm-7"><%=bookName == null ? "N/A" : bookName%></dd>
                                <dt class="col-sm-5">Current Fine</dt><dd class="col-sm-7"><%=fineVal == null ? "N/A" : fineVal%></dd>
                            </dl>
                            <hr />
                            <form role="form" method="post">
                                <input type="hidden" name="id" value="<%=rid%>" />
                                <input type="hidden" name="stdname" value="<%=stdname == null ? "" : stdname%>" />
                                <input type="hidden" name="from" value="<%=from == null ? "" : from%>" />
                                <input type="hidden" name="to" value="<%=to == null ? "" : to%>" />
                                <div class="mb-3">
                                    <label class="form-label">Fine Amount (in PHP)<span class="text-danger">*</span></label>
                                    <input class="form-control" type="number" name="fine" min="0" autocomplete="off" value="<%=fineVal == null ? "" : fineVal%>" />
                                </div>
                                <div class="d-flex flex-wrap gap-2">
                                    <button type="submit" name="save" value="save" class="btn btn-primary"><i class="bi bi-check-lg me-1"></i>Save Fine</button>
                                    <button type="submit" name="clear" value="clear" class="btn btn-danger" onclick="return confirm('Clear this fine? This cannot be undone.');"><i class="bi bi-x-circle me-1"></i>Clear Fine</button>
                                    <a href="loanHistory.jsp?stdname=<%=stdname == null ? "" : stdname%>&from=<%=from == null ? "" : from%>&to=<%=to == null ? "" : to%>" class="btn btn-secondary ms-auto"><i class="bi bi-arrow-left me-1"></i>Back to Loan History</a>
                                </div>
                            </form>
<% } %>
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
