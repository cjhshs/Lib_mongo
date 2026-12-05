<%@page import="java.text.DateFormat,java.text.SimpleDateFormat,java.util.Date" 
		import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		import="com.library.db.dbConnect"%>
<%@page errorPage="error.jsp"%>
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
String email=(String)session.getAttribute("login");
if(email==null)
{   
	response.sendRedirect("index.jsp");
}
else
{ 
	String sid=(String)session.getAttribute("stdid");
	String updateValue=request.getParameter("update");
	
	MongoCollection<Document> collection = db.getCollection("students");
	Document myDoc = collection.find(eq("studentID", sid)).first();
	
	if(updateValue!=null && updateValue.equals("update"))
	{    
		
		String fname=request.getParameter("fullanme");
		String mobileno=request.getParameter("mobileno");

		collection.updateOne(eq("studentID",sid), combine(set("fullName", fname), set("phone", mobileno), set("mobile", mobileno)));
		

			out.println("<script>alert('Your profile has been updated')</script>");
			out.println("<script type='text/javascript'> document.location ='my-profile.jsp'; </script>");
	}	

%>

<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | My Profile</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">My Profile</h4>
            <div class="row justify-content-center">
                <div class="col-lg-8 col-md-10 col-12">
                    <div class="card shadow-sm">
<%
    String profileImg = myDoc.getString("profileImage");
    String authProvider = myDoc.getString("authProvider");
    boolean isGoogleUser = "google".equalsIgnoreCase(authProvider)
            || myDoc.getString("googleId") != null;
    String connectedEmail = isGoogleUser ? myDoc.getString("email") : null;
%>
                        <div class="card-header d-flex align-items-center justify-content-between">
                            <div><i class="bi bi-person-circle me-2"></i>My Profile</div>
                            <% if (isGoogleUser) { %>
                            <span class="badge bg-light text-dark border d-inline-flex align-items-center gap-1 py-1 px-2">
                                <svg width="14" height="14" viewBox="0 0 18 18" xmlns="http://www.w3.org/2000/svg">
                                    <path d="M17.64 9.2c0-.637-.057-1.251-.164-1.84H9v3.481h4.844a4.14 4.14 0 0 1-1.796 2.716v2.259h2.908c1.702-1.567 2.684-3.875 2.684-6.616z" fill="#4285F4"/>
                                    <path d="M9 18c2.43 0 4.467-.806 5.956-2.18l-2.908-2.259c-.806.54-1.837.86-3.048.86-2.344 0-4.328-1.584-5.036-3.711H.957v2.332A8.997 8.997 0 0 0 9 18z" fill="#34A853"/>
                                    <path d="M3.964 10.71A5.41 5.41 0 0 1 3.682 9c0-.593.102-1.17.282-1.71V4.958H.957A8.996 8.996 0 0 0 0 9c0 1.452.348 2.827.957 4.042l3.007-2.332z" fill="#FBBC05"/>
                                    <path d="M9 3.58c1.321 0 2.508.454 3.44 1.345l2.582-2.58C13.463.891 11.426 0 9 0A8.997 8.997 0 0 0 .957 4.958L3.964 7.29C4.672 5.163 6.656 3.58 9 3.58z" fill="#EA4335"/>
                                </svg>
                                Signed in with Google
                            </span>
                            <% } %>
                        </div>
                        <% if (isGoogleUser) { %>
                        <div class="alert alert-success rounded-0 border-0 border-bottom m-0 d-flex align-items-center gap-2">
                            <i class="bi bi-envelope-check fs-5 text-success"></i>
                            <div>
                                <div class="fw-semibold">Google Account Connected</div>
                                <div class="small text-muted">
                                    <%= connectedEmail != null ? "Book notifications (borrowed, returned, due, overdue) will also be emailed to: " + connectedEmail
                                        : "Connected. Book notifications will be emailed to your Google address." %>
                                </div>
                            </div>
                        </div>
                        <% } else { %>
                        <div class="alert alert-light rounded-0 border-0 border-bottom m-0 d-flex align-items-center gap-2">
                            <i class="bi bi-envelope fs-5 text-secondary"></i>
                            <div class="small text-muted">
                                No Google account connected. Sign in with Google to receive book notifications (borrowed, returned, due, overdue) by email.
                            </div>
                        </div>
                        <% } %>
                        <div class="card-body">
                            <% if (profileImg != null && !profileImg.trim().isEmpty()) { %>
                            <div class="text-center mb-4">
                                <img src="<%=profileImg%>" alt="Profile picture" class="user-avatar-profile" />
                            </div>
                            <% } %>
                            <form name="signup" method="post">
                                <div class="mb-3">
                                    <label class="form-label">Student ID :</label>
                                    <input class="form-control" type="text" value="<%=(String) myDoc.get("studentID")%>" disabled />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Enter Full Name</label>
                                    <input class="form-control" type="text" name="fullanme" value="<%=(String) myDoc.get("fullName")%>" autocomplete="off" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Mobile Number :</label>
                                    <input class="form-control" type="text" name="mobileno" maxlength="10" value="<%=myDoc.get("mobile") != null ? myDoc.get("mobile") : ""%>" autocomplete="off" />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Enter Email</label>
                                    <input class="form-control" type="email" name="email" id="emailid" value="<%=(String) myDoc.get("email")%>" autocomplete="off" required readonly />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Borrower Type</label>
                                    <input class="form-control" type="text" value="<%= myDoc.getString("userType") != null ? myDoc.getString("userType") : "student" %>" disabled />
                                </div>
                                <button type="submit" name="update" value="update" class="btn btn-primary" id="submit"><i class="bi bi-check-circle me-2"></i>Update Now</button>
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
    <script src="assets/js/custom.js"></script>
</body>
</html>
<% 
} 
%>