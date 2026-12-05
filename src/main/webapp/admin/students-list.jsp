<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import= "static com.mongodb.client.model.Filters.*"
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
	MongoCollection<Document> collection = db.getCollection("students");
	MongoCursor<Document> cursor = collection.find().iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Registered Students</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Registered Students</h4>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-people me-2"></i>Students</div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Student ID</th>
                                    <th>Full Name</th>
                                    <th>Email</th>
                                    <th>Mobile Number</th>
                                    <th>Borrower Type</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	int cnt=1;
	while(cursor.hasNext())
	{
		Document myDoc = cursor.next();
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=myDoc.getString("studentID") == null ? "N/A" : myDoc.getString("studentID")%></td>
                                    <td><%=myDoc.getString("fullName") == null ? "N/A" : myDoc.getString("fullName")%></td>
                                    <td><%=myDoc.getString("email") == null ? "N/A" : myDoc.getString("email")%></td>
                                    <td><%=myDoc.getString("mobile") == null ? "N/A" : myDoc.getString("mobile")%></td>
                                    <td>
<%
	String ut = myDoc.getString("userType");
	if(ut == null) ut = "student";
	out.println("<span class=\"badge " + ("visitor".equals(ut) ? "bg-warning text-dark" : ("employee".equals(ut) ? "bg-info" : "bg-primary")) + "\">" + ut.substring(0,1).toUpperCase() + ut.substring(1) + "</span>");
%>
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
