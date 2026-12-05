<%@page import="java.text.DateFormat,java.text.SimpleDateFormat,java.util.Date" 
		import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		import= "org.bson.types.ObjectId"
		import="com.library.db.dbConnect"%>
<%!
	public static String getDate()
	{
		DateFormat df=new SimpleDateFormat("yyyy-MM-dd");
		String exam_date=df.format(new Date());
		return exam_date;
	}
%>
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
	String catid=request.getParameter("catid");
	String update=request.getParameter("update");
	
	MongoCollection<Document> collection = db.getCollection("categories");
	Document myDoc = collection.find(eq("_id", new ObjectId(catid))).first();
	
	if(update!=null)
	{
		String category=request.getParameter("category");
		String updateDate = getDate();
		
		collection.updateOne(
                eq("_id", new ObjectId(catid)),
                combine(set("category", category), set("UpdationDate", updateDate)));
		
		session.setAttribute("updatemsg","Category updated successfully");
		response.sendRedirect("manage-categories.jsp");
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Edit Categories</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Edit Category</h4>
            <div class="row justify-content-center">
                <div class="col-lg-6 col-md-8 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-tags me-2"></i>Category Info</div>
                        <div class="card-body">
                            <form role="form" method="post">
                                <div class="mb-3">
                                    <label class="form-label">Category Name</label>
                                    <input class="form-control" type="text" name="category" value="<%=(String) myDoc.get("category")%>" autocomplete="off" required />
                                </div>
                                <button type="submit" name="update" class="btn btn-primary"><i class="bi bi-check-circle me-2"></i>Update</button>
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