<%@page errorPage="error.jsp"%>
<%@page import="java.text.DateFormat,java.text.SimpleDateFormat,java.util.Date" 
		import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import="com.library.db.dbConnect"
		import="com.library.db.PasswordUtil"
		import="com.library.db.LibraryUtil"%>
<%
	MongoDatabase db = dbConnect.getDatabase();
	
%>
<%
String signup=request.getParameter("signup");

if(signup!=null)
{
		MongoCollection<Document> collection = db.getCollection("students");
		
		String fname=request.getParameter("fullanme");
		String mobileno=request.getParameter("mobileno");
		String emailRaw = request.getParameter("email");
		String password=request.getParameter("password"); 
		String userType=request.getParameter("userType");
		if(userType==null || userType.trim().isEmpty()) userType="student";

		boolean ok = true;
		String email = "";
		if (fname == null || fname.trim().isEmpty()
			|| emailRaw == null || emailRaw.trim().isEmpty()
			|| password == null || password.length() < 6
			|| mobileno == null || mobileno.trim().isEmpty()) {
			ok = false;
		} else {
			email = emailRaw.trim().toLowerCase(java.util.Locale.ROOT);
		}
		if (ok && collection.find(regex("email", "^" + java.util.regex.Pattern.quote(email) + "$", "i")).first() != null) {
			ok = false;
		}

		if (ok) {
			String studentId = LibraryUtil.generateStudentId(collection);
			Date now = new Date();
			Document doc = new Document("studentID", studentId)
					.append("fullName", fname.trim())
					.append("email", email)
					.append("mobile", mobileno.trim())
					.append("userType", userType)
					.append("status", "active")
					.append("borrowLimit", LibraryUtil.defaultBorrowLimit(userType))
					.append("password", PasswordUtil.hash(password))
					.append("createdAt", now)
					.append("lastLogin", null);

			collection.insertOne(doc);
			out.println("<script>alert('Your registration is successful and your student id is  " + studentId + "')</script>");
			out.println("<script>document.location='index.jsp';</script>");
		} else {
			out.println("<script>alert('Registration could not be completed. Please fill in all fields, use a password of at least 6 characters, and use a unique valid email address.')</script>");
		}
}
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Sign up | Chris Library</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
    <script type="text/javascript">
    function valid()
    {
        if(document.signup.password.value != document.signup.confirmpassword.value)
        {
            alert("Password and Confirm Password Field do not match  !!");
            document.signup.confirmpassword.focus();
            return false;
        }
        return true;
    }
    </script>
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-5">
            <div class="auth-card">
                <div class="auth-brand-row">
                    <img src="assets/img/logo1.svg" height="40" width="99" alt="Chris Library" />
                </div>
                <h1>Create your account</h1>
                <p class="subtitle">Create your Chris Library account</p>

                <div class="mb-3">
                    <a href="google-login" class="btn btn-google w-100 d-flex align-items-center justify-content-center gap-2">
                        <svg width="18" height="18" viewBox="0 0 18 18" xmlns="http://www.w3.org/2000/svg">
                            <path d="M17.64 9.2c0-.637-.057-1.251-.164-1.84H9v3.481h4.844a4.14 4.14 0 0 1-1.796 2.716v2.259h2.908c1.702-1.567 2.684-3.875 2.684-6.616z" fill="#4285F4"/>
                            <path d="M9 18c2.43 0 4.467-.806 5.956-2.18l-2.908-2.259c-.806.54-1.837.86-3.048.86-2.344 0-4.328-1.584-5.036-3.711H.957v2.332A8.997 8.997 0 0 0 9 18z" fill="#34A853"/>
                            <path d="M3.964 10.71A5.41 5.41 0 0 1 3.682 9c0-.593.102-1.17.282-1.71V4.958H.957A8.996 8.996 0 0 0 0 9c0 1.452.348 2.827.957 4.042l3.007-2.332z" fill="#FBBC05"/>
                            <path d="M9 3.58c1.321 0 2.508.454 3.44 1.345l2.582-2.58C13.463.891 11.426 0 9 0A8.997 8.997 0 0 0 .957 4.958L3.964 7.29C4.672 5.163 6.656 3.58 9 3.58z" fill="#EA4335"/>
                        </svg>
                        <span>Continue with Google</span>
                    </a>
                </div>

                <div class="auth-divider">
                    <span>or</span>
                </div>

                <form name="signup" method="post" onSubmit="return valid();">
                    <div class="auth-field">
                        <input type="text" name="fullanme" id="fullanme" autocomplete="off" placeholder=" " required />
                        <label for="fullanme">Full name</label>
                    </div>
                    <div class="auth-field">
                        <input type="text" name="mobileno" id="mobileno" maxlength="10" autocomplete="off" placeholder=" " required />
                        <label for="mobileno">Mobile number</label>
                    </div>
                    <div class="auth-field">
                        <input type="email" name="email" id="email" autocomplete="off" placeholder=" " required />
                        <label for="email">Email</label>
                    </div>
                    <div class="mb-3">
                        <label class="form-label fw-medium mb-1" for="userType">Borrower Type</label>
                        <select class="form-select" name="userType" id="userType" required>
                            <option value="">Select borrower type</option>
                            <option value="student">Student</option>
                            <option value="visitor">Visitor</option>
                            <option value="employee">Employee</option>
                        </select>
                    </div>
                    <div class="auth-field">
                        <input type="password" name="password" id="password" autocomplete="off" placeholder=" " required />
                        <label for="password">Password</label>
                    </div>
                    <div class="auth-field">
                        <input type="password" name="confirmpassword" id="confirmpassword" autocomplete="off" placeholder=" " required />
                        <label for="confirmpassword">Confirm password</label>
                    </div>

                    <div class="auth-actions">
                        <a href="index.jsp" class="auth-create">Already have an account?</a>
                        <button type="submit" name="signup" value="signup" class="auth-next" id="submit">Register</button>
                    </div>
                </form>

                <p class="auth-footer-note">Your library ID will be generated after registration.</p>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>