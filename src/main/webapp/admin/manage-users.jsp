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
	MongoCollection<Document> collection = db.getCollection("students");
	MongoCollection<Document> issued = db.getCollection("issuedbooks");
	MongoCursor<Document> cursor = collection.find().sort(new Document("studentID", 1)).iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Manage Users</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Manage Users</h4>

            <div class="row g-4">
                <div class="col-lg-3">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-person-plus me-2"></i>Add User</div>
                        <div class="card-body">
<% if(session.getAttribute("msg") != null) { %>
                            <div class="alert alert-success alert-dismissible fade show py-2" role="alert">
                                <%=session.getAttribute("msg")%>
                                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                            </div>
<% session.removeAttribute("msg"); } %>
<% if(session.getAttribute("error") != null) { %>
                            <div class="alert alert-danger alert-dismissible fade show py-2" role="alert">
                                <%=session.getAttribute("error")%>
                                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                            </div>
<% session.removeAttribute("error"); } %>
                            <form method="post" action="user-manage">
                                <input type="hidden" name="action" value="add" />
                                <div class="mb-2">
                                    <label class="form-label small mb-1">Full Name<span class="text-danger">*</span></label>
                                    <input class="form-control form-control-sm" type="text" name="fullName" required />
                                </div>
                                <div class="mb-2">
                                    <label class="form-label small mb-1">Email<span class="text-danger">*</span></label>
                                    <input class="form-control form-control-sm" type="email" name="email" required />
                                </div>
                                <div class="mb-2">
                                    <label class="form-label small mb-1">Mobile</label>
                                    <input class="form-control form-control-sm" type="text" name="mobile" />
                                </div>
                                <div class="mb-2">
                                    <label class="form-label small mb-1">Classification</label>
                                    <select class="form-select form-select-sm" name="userType">
                                        <option value="student">Student</option>
                                        <option value="employee">Employee</option>
                                        <option value="visitor">Visitor</option>
                                    </select>
                                </div>
                                <div class="mb-2">
                                    <label class="form-label small mb-1">Borrow Limit</label>
                                    <input class="form-control form-control-sm" type="number" min="0" name="borrowLimit" placeholder="Auto by type" />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label small mb-1">Password</label>
                                    <input class="form-control form-control-sm" type="password" name="password" placeholder="Default: password123" />
                                </div>
                                <button class="btn btn-primary btn-sm w-100"><i class="bi bi-person-plus me-1"></i>Add User</button>
                            </form>
                        </div>
                    </div>
                </div>
                <div class="col-lg-9">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-people me-2"></i>Users</div>
                        <div class="card-body">
                            <div class="table-responsive">
                                <table class="table table-striped table-hover align-middle" id="dataTables-example">
                                    <thead>
                                        <tr>
                                            <th>ID</th>
                                            <th>Full Name</th>
                                            <th>Email</th>
                                            <th>Classification</th>
                                            <th>Limit</th>
                                            <th>Active Loans</th>
                                            <th>Status</th>
                                            <th>Actions</th>
                                        </tr>
                                    </thead>
                                    <tbody>
<%
	while(cursor.hasNext())
	{
		Document user = cursor.next();
		String ut = user.getString("userType");
		if(ut == null) ut = "student";
		String status = user.getString("status");
		if(status == null) status = "active";
		int limit = LibraryUtil.borrowLimit(user);
		String sid = user.getString("studentID");
		long activeLoans = sid == null ? 0 : LibraryUtil.activeLoanCount(issued, sid);
		String pImg = user.getString("profileImage");
		String ap = user.getString("authProvider");
		boolean isGoogle = "google".equalsIgnoreCase(ap);
%>
                                        <tr>
                                            <td><%=sid == null ? "N/A" : sid%></td>
                                            <td>
                                                <div class="d-flex align-items-center gap-2">
                                                    <% if (pImg != null && !pImg.trim().isEmpty()) { %>
                                                        <img src="<%=pImg%>" alt="Avatar" class="user-avatar-table" />
                                                    <% } else { %>
                                                        <i class="bi bi-person-circle text-secondary fs-5"></i>
                                                    <% } %>
                                                    <div>
                                                        <span><%=user.getString("fullName") == null ? "N/A" : user.getString("fullName")%></span>
                                                        <% if (isGoogle) { %>
                                                            <span class="badge bg-light text-dark border ms-1" title="Google account"><i class="bi bi-google text-danger"></i></span>
                                                        <% } %>
                                                    </div>
                                                </div>
                                            </td>
                                            <td><%=user.getString("email") == null ? "N/A" : user.getString("email")%></td>
                                            <td>
<%
	String tBadge = "bg-primary";
	if("employee".equalsIgnoreCase(ut)) tBadge = "bg-info text-dark";
	else if("visitor".equalsIgnoreCase(ut)) tBadge = "bg-warning text-dark";
	out.println("<span class=\"badge " + tBadge + "\">" + ut.substring(0,1).toUpperCase() + ut.substring(1) + "</span>");
%>
                                            </td>
                                            <td><%=limit%></td>
                                            <td><%=activeLoans%></td>
                                            <td>
<%
	String sBadge = "deactivated".equalsIgnoreCase(status) ? "bg-danger" : "bg-success";
	out.println("<span class=\"badge " + sBadge + "\">" + status + "</span>");
%>
                                            </td>
                                            <td class="text-nowrap">
                                                <div class="d-flex gap-2">
                                                <a href="edit-user.jsp?id=<%=user.getObjectId("_id")%>" class="btn btn-action btn-outline-primary rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Edit" aria-label="Edit user" tabindex="0"><i class="bi bi-pencil"></i></a>
                                                <form method="post" action="user-manage" class="d-inline">
                                                    <input type="hidden" name="action" value="toggle" />
                                                    <input type="hidden" name="id" value="<%=user.getObjectId("_id")%>" />
                                                    <button type="submit" class="btn btn-action btn-outline-<%= "deactivated".equalsIgnoreCase(status) ? "success" : "danger" %> rounded"
                                                            data-bs-toggle="tooltip" data-bs-placement="top"
                                                            title="<%= "deactivated".equalsIgnoreCase(status) ? "Activate" : "Deactivate" %>"
                                                            aria-label="<%= "deactivated".equalsIgnoreCase(status) ? "Activate user" : "Deactivate user" %>"
                                                            onclick="return confirm('<%= "deactivated".equalsIgnoreCase(status) ? "Reactivate this user?" : "Deactivate this user? They will not be able to log in." %>');">
                                                        <i class="bi <%= "deactivated".equalsIgnoreCase(status) ? "bi-unlock" : "bi-lock" %>"></i>
                                                    </button>
                                                </form>
                                                </div>
                                            </td>
                                        </tr>
<%
	}
	cursor.close();
%>
                                    </tbody>
                                </table>
                            </div>
                        </div>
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