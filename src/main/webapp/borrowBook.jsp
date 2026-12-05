<%@page import="java.text.SimpleDateFormat,java.util.Date"
	import="com.mongodb.client.*,org.bson.Document" 
	import= "static com.mongodb.client.model.Filters.*"
	import="com.library.db.dbConnect"
	import="com.library.db.LibraryUtil"%>
<%
	MongoDatabase db = dbConnect.getDatabase();	
%>
<%
String studentid=(String)session.getAttribute("stdid");
String preBook = request.getParameter("bookid");
String userType = (String)session.getAttribute("userType");
if(userType==null) userType="student";
boolean isVisitor = "visitor".equalsIgnoreCase(userType);

MongoCollection<Document> collectionStd = db.getCollection("students");
Document curStudent = studentid == null ? null : collectionStd.find(eq("studentID", studentid)).first();
int limit = LibraryUtil.borrowLimit(curStudent);
long activeLoans = studentid == null ? 0 : LibraryUtil.activeLoanCount(db.getCollection("issuedbooks"), studentid);

if(session.getAttribute("login")==null)
{ 
	response.sendRedirect("index.jsp");
	return;
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Borrow a Book</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/css/select2.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Borrow a Book</h4>
            <div class="row justify-content-center">
                <div class="col-lg-8 col-md-10 col-12">
<% if(session.getAttribute("error") != null) { %>
                    <div class="alert alert-danger alert-dismissible fade show" role="alert">
                        <i class="bi bi-exclamation-triangle me-1"></i><%=session.getAttribute("error")%>
                        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
                    </div>
<% session.removeAttribute("error"); } %>
<% if(isVisitor) { %>
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-journal-bookmark me-2"></i>Read-Only Visitor</div>
                        <div class="card-body">
                            <div class="alert alert-warning mb-0">
                                <i class="bi bi-eye me-2"></i>Your account is a <strong>Visitor</strong> account.
                                Visitors can browse and reserve information but cannot borrow books.
                                Please contact the library to upgrade your classification.
                            </div>
                        </div>
                    </div>
<% } else { %>
                    <div class="card shadow-sm mb-4">
                        <div class="card-body">
                            <div class="d-flex justify-content-between flex-wrap gap-2">
                                <div><i class="bi bi-collection text-primary me-1"></i> Books currently on loan: <strong><%=activeLoans%></strong></div>
                                <div><i class="bi bi-database text-success me-1"></i> Your borrowing limit: <strong><%=limit%></strong></div>
                                <% if(activeLoans >= limit) { %>
                                <div class="text-warning fw-semibold"><i class="bi bi-exclamation-triangle me-1"></i>Limit reached</div>
                                <% } %>
                            </div>
                        </div>
                    </div>
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-book me-2"></i>Submit a Borrow Request</div>
                        <div class="card-body">
                            <p class="text-muted">Your request is submitted to the librarian for approval. A copy is reserved only after your request is approved.</p>
                            <form role="form" method="post" action="borrow-request">
                                <div class="mb-3">
                                    <label class="form-label">Select a Book<span class="text-danger">*</span></label>
                                    <select class="form-select" id="bookSelect" name="bookid" required>
                                        <% 
                                        MongoCollection<Document> collectionBook = db.getCollection("books");
                                        MongoCursor<Document> cursor = collectionBook.find().iterator();
                                        while(cursor.hasNext())
                                        {
                                            Document book = cursor.next();
                                            Integer av = book.get("availableCopies") == null ? 0 : book.getInteger("availableCopies");
                                            if(av < 1) continue;
                                            String sel = (preBook != null && preBook.equals(book.get("_id").toString())) ? "selected" : "";
                                        %>
                                        <option value="<%=book.get("_id") %>" <%=sel%>><%=book.getString("bookname") %> (<%=book.getString("isbn") %>) - <%=av%> available</option>
                                        <%
                                        }
                                        cursor.close();
                                        %>
                                    </select>
                                </div>
                                <button type="submit" class="btn btn-primary"><i class="bi bi-send me-2"></i>Submit Request</button>
                            </form>
                        </div>
                    </div>
<% } %>
                </div>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/js/select2.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        $(document).ready(function () {
            $('#bookSelect').select2({ placeholder: 'Search for an available book...', width: '100%' });
        });
    </script>
</body>
</html>