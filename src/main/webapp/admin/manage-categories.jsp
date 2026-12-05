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
	MongoCollection<Document> collection = db.getCollection("categories");
	MongoCollection<Document> books = db.getCollection("books");
	
	String id=request.getParameter("del");
	if(id!=null)
	{
		Document cat = collection.find(eq("_id", new ObjectId(id))).first();
		String catName = cat == null ? null : cat.getString("category");
		if(catName != null && books.find(eq("category", catName)).first() != null)
		{
			session.setAttribute("error", "This category has books assigned to it and cannot be deleted.");
		}
		else
		{
			collection.deleteOne(eq("_id", new ObjectId(id)));
			session.setAttribute("delmsg","Category deleted successfully");
		}
		response.sendRedirect("manage-categories.jsp");
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Manage Categories</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Manage Categories</h4>
            <% String error=(String)session.getAttribute("error"); if(error!=null) { %>
            <div class="alert alert-danger alert-dismissible fade show"><strong>Error:</strong> <%=error%><% session.setAttribute("error",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% String msg=(String)session.getAttribute("msg"); if(msg!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=msg%><% session.setAttribute("msg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% String updatemsg=(String)session.getAttribute("updatemsg"); if(updatemsg!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=updatemsg%><% session.setAttribute("updatemsg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <% String delmsg=(String)session.getAttribute("delmsg"); if(delmsg!=null) { %>
            <div class="alert alert-success alert-dismissible fade show"><strong>Success:</strong> <%=delmsg%><% session.setAttribute("delmsg",null); %>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
            <% } %>
            <div class="card shadow-sm">
                <div class="card-header"><i class="bi bi-tags me-2"></i>Categories Listing</div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Category</th>
                                    <th>Creation Date</th>
                                    <th>Updation Date</th>
                                    <th>Action</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	MongoCursor<Document> cursor = collection.find().iterator();
	int cnt=1;
	while(cursor.hasNext())
	{
		Document myDoc = cursor.next();
%>
                                <tr>
                                    <td><%=cnt%></td>
                                    <td><%=myDoc.get("category")%></td>
                                    <td><%=myDoc.get("Creationdate")%></td>
                                    <td><%=myDoc.get("UpdationDate")%></td>
                                    <td>
                                        <div class="d-flex gap-2">
                                            <a href="edit-category.jsp?catid=<%=myDoc.get("_id")%>" class="btn btn-action btn-outline-primary rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Edit" aria-label="Edit category" tabindex="0"><i class="bi bi-pencil"></i></a>
                                            <a href="manage-categories.jsp?del=<%=myDoc.get("_id")%>" class="btn btn-action btn-outline-danger rounded" data-bs-toggle="tooltip" data-bs-placement="top" title="Delete" aria-label="Delete category" tabindex="0" onclick="return confirm('Are you sure you want to delete?');"><i class="bi bi-trash"></i></a>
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