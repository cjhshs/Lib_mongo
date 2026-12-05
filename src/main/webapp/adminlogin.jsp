<%@page import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		 import="com.library.db.dbConnect"
		 import="com.library.db.PasswordUtil"%>
<%
	
		MongoDatabase db = dbConnect.getDatabase();
%>

<%
String login=request.getParameter("login");

if(session.getAttribute("alogin")==null)
{
	//session.setAttribute("alogin",null);
}
if(login!=null)
{

		String username=request.getParameter("username");
		String password=request.getParameter("password");
		
		MongoCollection<Document> collection = db.getCollection("admin");
		
		Document myDoc = collection.find(eq("username", username)).first();
		

		if(myDoc != null && PasswordUtil.verify(password, (String) myDoc.get("password")))
		{
			if(!PasswordUtil.isHashed((String) myDoc.get("password")))
			{
				collection.updateOne(eq("_id", myDoc.getObjectId("_id")), set("password", PasswordUtil.hash(password)));
			}
			session.setAttribute("alogin",username);

			out.println("<script type='text/javascript'> document.location ='admin/dashboard.jsp'; </script>");
		} 
		else
		{
			out.println("<script>alert('Invalid Details');</script>");
		}
	
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Admin Login | Chris Library</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-5">
            <div class="auth-card">
                <div class="auth-brand-row">
                    <img src="assets/img/logo1.svg" height="40" width="99" alt="Chris Library" />
                </div>
                <h1>Admin Login</h1>
                <p class="subtitle">Use your school account</p>

                <form role="form" method="post">
                    <div class="auth-field">
                        <input type="text" name="username" id="username" autocomplete="off" placeholder=" " required />
                        <label for="username">Username</label>
                    </div>
                    <div class="auth-field">
                        <input type="password" name="password" id="password" autocomplete="off" placeholder=" " required />
                        <label for="password">Password</label>
                    </div>
                    <a href="#" class="auth-helper-link">Forgot password?</a>

                    <div class="auth-actions">
                        <a href="index.jsp" class="auth-create">Student login</a>
                        <button type="submit" name="login" value="login" class="auth-next">Sign in</button>
                    </div>
                </form>

                <p class="auth-footer-note">Not your device? Use a private window to sign in.</p>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>