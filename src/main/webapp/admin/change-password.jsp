<%@page 
		import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		 import="com.library.db.dbConnect"
		 import="com.library.db.PasswordUtil"%>

<%
	MongoDatabase db = dbConnect.getDatabase();
	String msg=null;
	String error=null;
%>

<%

if(session.getAttribute("alogin")==null)
{ 
	response.sendRedirect("../index.jsp");
}
else
{
	String changeValue=request.getParameter("change"); 
	if(changeValue!=null && changeValue.equals("change"))
	{
		String password=request.getParameter("password");
		String newpassword=request.getParameter("newpassword");
		String username=(String)session.getAttribute("alogin");
		
		MongoCollection<Document> collection = db.getCollection("admin");
		Document myDoc = collection.find(eq("username", username)).first();
		
		collection.updateOne(
                eq("username",username),
                combine(set("password", PasswordUtil.hash(newpassword))));

		
			msg="Your Password succesfully changed";
			error=null;
			
		
}

%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Admin Change Password</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<script type="text/javascript">
function valid()
{
    if(document.chngpwd.newpassword.value != document.chngpwd.confirmpassword.value)
    {
        alert("New Password and Confirm Password Field do not match  !!");
        document.chngpwd.confirmpassword.focus();
        return false;
    }
    return true;
}
</script>

<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Admin Change Password</h4>
            <% if(error!=null){%><div class="errorWrap"><strong>ERROR</strong>:<%=error%> </div><% }
            else if(msg!=null){%><div class="succWrap"><strong>SUCCESS</strong>:<%=msg%> </div><% }%>
            <div class="row justify-content-center">
                <div class="col-lg-6 col-md-8 col-sm-10 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-key me-2"></i>Change Password</div>
                        <div class="card-body">
                            <form role="form" method="post" onSubmit="return valid();" name="chngpwd">
                                <div class="mb-3">
                                    <label class="form-label">Current Password</label>
                                    <input class="form-control" type="password" name="password" autocomplete="off" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Enter Password</label>
                                    <input class="form-control" type="password" name="newpassword" autocomplete="off" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Confirm Password</label>
                                    <input class="form-control" type="password" name="confirmpassword" autocomplete="off" required />
                                </div>
                                <button type="submit" name="change" value="change" class="btn btn-primary"><i class="bi bi-check-circle me-2"></i>Change</button>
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
    <script src="../assets/js/custom.js"></script>
</body>
</html>
<% 
}
%>