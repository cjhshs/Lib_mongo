<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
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
	String id = request.getParameter("id");
	Document user = (id == null || id.isEmpty()) ? null : db.getCollection("students").find(new Document("_id", new ObjectId(id))).first();
	if(user == null)
	{
		response.sendRedirect("manage-users.jsp");
		return;
	}
	String ut = user.getString("userType");
	if(ut == null) ut = "student";
	String status = user.getString("status");
	if(status == null) status = "active";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Edit User</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Edit User</h4>
            <div class="row justify-content-center">
                <div class="col-lg-6 col-md-8 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-person-gear me-2"></i>Edit User - <%=user.getString("studentID")%></div>
                        <div class="card-body">
                            <form method="post" action="user-manage">
                                <input type="hidden" name="action" value="update" />
                                <input type="hidden" name="id" value="<%=user.getObjectId("_id")%>" />
                                <div class="mb-3">
                                    <label class="form-label">Full Name<span class="text-danger">*</span></label>
                                    <input class="form-control" type="text" name="fullName" value="<%=user.getString("fullName") == null ? "" : user.getString("fullName")%>" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Email</label>
                                    <input class="form-control" type="email" value="<%=user.getString("email") == null ? "" : user.getString("email")%>" disabled />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Mobile</label>
                                    <input class="form-control" type="text" name="mobile" value="<%=user.getString("mobile") == null ? "" : user.getString("mobile")%>" />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Classification</label>
                                    <select class="form-select" name="userType">
                                        <option value="student" <%= "student".equalsIgnoreCase(ut) ? "selected" : "" %>>Student</option>
                                        <option value="employee" <%= "employee".equalsIgnoreCase(ut) ? "selected" : "" %>>Employee</option>
                                        <option value="visitor" <%= "visitor".equalsIgnoreCase(ut) ? "selected" : "" %>>Visitor</option>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Borrow Limit</label>
                                    <input class="form-control" type="number" min="0" name="borrowLimit" value="<%=LibraryUtil.borrowLimit(user)%>" />
                                    <div class="form-text">Default for this classification: <%=LibraryUtil.defaultBorrowLimit(ut)%></div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Status</label>
                                    <select class="form-select" name="status">
                                        <option value="active" <%= "active".equalsIgnoreCase(status) ? "selected" : "" %>>Active</option>
                                        <option value="deactivated" <%= "deactivated".equalsIgnoreCase(status) ? "selected" : "" %>>Deactivated</option>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Reset Password</label>
                                    <input class="form-control" type="password" name="password" placeholder="Leave blank to keep current password" autocomplete="new-password" />
                                </div>
                                <button type="submit" class="btn btn-primary"><i class="bi bi-save me-2"></i>Save Changes</button>
                                <a href="manage-users.jsp" class="btn btn-outline-secondary">Cancel</a>
                            </form>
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