<%@page import="java.util.ArrayList, java.util.List"
		import="com.mongodb.client.*,org.bson.Document"
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		import="com.library.db.dbConnect"
		import="com.library.db.PasswordUtil"
		import="com.library.db.LibraryUtil"%>
<%!
	private static String fmt(long n) { return String.format("%,d", n); }
	private static String trimNull(String s) { return s == null || s.trim().isEmpty() ? null : s.trim(); }
%>
<%
    MongoDatabase db = dbConnect.getDatabase();
    String ctx = request.getContextPath();

    String login = request.getParameter("login");
    if (login != null) {
        String emailRaw = request.getParameter("emailid");
        String password = request.getParameter("password");
        String email = emailRaw == null ? "" : emailRaw.trim();

        MongoCollection<Document> collection = db.getCollection("students");
        // Case-insensitive email lookup so login is not broken by different casing.
        Document myDoc = null;
        if (!email.isEmpty() && password != null) {
            myDoc = collection.find(regex("email", "^" + java.util.regex.Pattern.quote(email) + "$", "i")).first();
            if (myDoc == null) {
                myDoc = collection.find(eq("email", email)).first();
            }
        }

        if (myDoc != null && "deactivated".equalsIgnoreCase(myDoc.getString("status"))) {
            out.println("<script>alert('This account has been deactivated. Please contact the library administrator.');</script>");
        } else if (myDoc != null && myDoc.get("password") == null) {
            out.println("<script>alert('This account uses Google sign-in. Please use the \"Continue with Google\" button below.');</script>");
        } else if (myDoc != null && PasswordUtil.verify(password, (String) myDoc.get("password"))) {
            String storedPwd = (String) myDoc.get("password");
            if (!PasswordUtil.isHashed(storedPwd)) {
                collection.updateOne(eq("_id", myDoc.getObjectId("_id")), set("password", PasswordUtil.hash(password)));
            }
            collection.updateOne(eq("_id", myDoc.getObjectId("_id")), set("lastLogin", new java.util.Date()));
            String stdid = (String) myDoc.get("studentID");
            String userType = myDoc.getString("userType");
            if (userType == null || userType.isEmpty()) userType = "student";
            session.setAttribute("stdid", stdid);
            session.setAttribute("login", (String) myDoc.get("email"));
            session.setAttribute("userType", userType);
            session.setAttribute("userName", myDoc.getString("fullName"));
            String profileImg = myDoc.getString("profileImage");
            if (profileImg != null && !profileImg.isEmpty()) {
                session.setAttribute("profileImage", profileImg);
            } else {
                session.removeAttribute("profileImage");
            }
            out.println("<script type='text/javascript'> document.location ='dashboard.jsp'; </script>");
        } else {
            out.println("<script>alert('Invalid Details');</script>");
        }
    }

    String googleError = request.getParameter("googleError");
    if (googleError != null) {
        String msg = "Unable to authenticate with Google.";
        if ("cancelled".equalsIgnoreCase(googleError)) {
            msg = "Google authentication was cancelled.";
        } else if ("deactivated".equalsIgnoreCase(googleError)) {
            msg = "This account has been deactivated. Please contact the library administrator.";
        } else if ("unconfigured".equalsIgnoreCase(googleError)) {
            msg = "Google authentication configuration error. Please contact administrator.";
        } else if ("invalid_state".equalsIgnoreCase(googleError)) {
            msg = "Authentication security check failed (invalid state token). Please try again.";
        }
        out.println("<script>alert('" + msg.replace("'", "\\'") + "');</script>");
    }

    MongoCollection<Document> booksColl = db.getCollection("books");
    long bookCount = booksColl.countDocuments();
    long memberCount = db.getCollection("students").countDocuments();
    long txnCount = db.getCollection("issuedbooks").countDocuments();
    long catCount = db.getCollection("categories").countDocuments();

    List<Document> featured = booksColl.find().sort(new Document("bookname", 1)).limit(4).into(new ArrayList<Document>());
    List<Document> recent = booksColl.find().sort(new Document("_id", -1)).limit(4).into(new ArrayList<Document>());
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="description" content="Chris Library Management System" />
    <title>Chris Library | University Library</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <!-- ================= HERO ================= -->
    <section class="hero">
        <div class="hero-deco" aria-hidden="true">
            <svg width="1200" height="600" viewBox="0 0 1200 600" preserveAspectRatio="xMidYMid slice">
                <g fill="none" stroke="#ffffff" stroke-width="1.5">
                    <path d="M60 140 H1140" />
                    <path d="M60 180 H900" />
                    <path d="M120 320 H1080" />
                    <path d="M140 360 H980" />
                    <path d="M60 500 H1140" />
                    <path d="M240 140 L240 500" />
                    <path d="M1080 180 L1080 320" />
                </g>
                <g fill="#ffffff">
                    <circle cx="200" cy="100" r="3" />
                    <circle cx="760" cy="420" r="2.5" />
                    <circle cx="1040" cy="520" r="3" />
                    <circle cx="360" cy="540" r="2" />
                </g>
            </svg>
        </div>

        <div class="hero-content">
            <span class="hero-eyebrow">University Library Management System</span>
            <h1 class="hero-title">Welcome to Chris Library</h1>
            <p class="hero-sub">Discover, borrow, and manage thousands of books through a modern and user-friendly digital library.</p>

            <div class="d-flex flex-wrap justify-content-center gap-3 align-items-center">
                <a href="books.jsp" class="btn btn-light btn-lg hero-btn px-4"><i class="bi bi-book me-2"></i>Browse Books</a>
                <button type="button" class="btn btn-outline-light btn-lg hero-btn px-4" data-bs-toggle="modal" data-bs-target="#loginModal">
                    <i class="bi bi-box-arrow-in-right me-2"></i>Sign In
                </button>
            </div>
            <div class="hero-links mt-3">
                New to Chris Library? <a href="signup.jsp">Create an account</a>
                <span class="hero-dot">·</span>
                <a href="adminlogin.jsp">Admin Login</a>
            </div>

            <div class="hero-stats row g-3 mt-2 justify-content-center">
                <div class="col-6 col-md-3">
                    <div class="hero-stat">
                        <i class="bi bi-journal-bookmark"></i>
                        <div class="hero-stat-num"><%=fmt(bookCount)%></div>
                        <div class="hero-stat-label">Books</div>
                    </div>
                </div>
                <div class="col-6 col-md-3">
                    <div class="hero-stat">
                        <i class="bi bi-people"></i>
                        <div class="hero-stat-num"><%=fmt(memberCount)%></div>
                        <div class="hero-stat-label">Members</div>
                    </div>
                </div>
                <div class="col-6 col-md-3">
                    <div class="hero-stat">
                        <i class="bi bi-arrow-repeat"></i>
                        <div class="hero-stat-num"><%=fmt(txnCount)%></div>
                        <div class="hero-stat-label">Borrow Transactions</div>
                    </div>
                </div>
                <div class="col-6 col-md-3">
                    <div class="hero-stat">
                        <i class="bi bi-tags"></i>
                        <div class="hero-stat-num"><%=fmt(catCount)%></div>
                        <div class="hero-stat-label">Categories</div>
                    </div>
                </div>
            </div>
        </div>

        <svg class="hero-divider" viewBox="0 0 1440 64" preserveAspectRatio="none" aria-hidden="true">
            <path d="M0,32 C360,72 720,0 1440,48 L1440,64 L0,64 Z" fill="#F8FAFC" />
        </svg>
    </section>

    <main>
        <!-- ================= FEATURED BOOKS ================= -->
        <section class="home-section">
            <div class="container">
                <div class="section-head">
                    <h2 class="section-title">Featured Books</h2>
                    <p class="section-sub">Hand-picked titles from across the collection.</p>
                </div>
                <div class="row g-4">
<%
	int featuredCnt = 0;
	for(Document b : featured) {
		int avail = b.get("availableCopies") == null ? 0 : ((Number) b.get("availableCopies")).intValue();
		String bname = trimNull(b.getString("bookname"));
		String bauthor = trimNull(b.getString("author"));
		String bcat = trimNull(b.getString("category"));
		featuredCnt++;
%>
                    <div class="col-6 col-md-3">
                        <div class="card book-card h-100 book-feature-card">
                            <div class="book-cover-wrap">
                                <img class="book-cover" src="<%=LibraryUtil.bookCoverUrl(b, ctx)%>" alt="Cover of <%=bname == null ? "" : bname%>" loading="lazy" />
                            </div>
                            <div class="card-body d-flex flex-column">
                                <span class="badge text-bg-primary align-self-start mb-2"><%=bcat == null ? "General" : bcat%></span>
                                <h6 class="book-title mb-1"><%=bname == null ? "Untitled" : bname%></h6>
                                <p class="text-muted small mb-3">by <%=bauthor == null ? "Unknown" : bauthor%></p>
                                <a href="book-detail.jsp?id=<%=b.getObjectId("_id")%>" class="btn btn-outline-primary btn-sm mt-auto"><i class="bi bi-eye me-1"></i>View Details</a>
                            </div>
                        </div>
                    </div>
<%
	}
	if(featuredCnt == 0) {
%>
                    <div class="col-12 text-center text-muted py-4">Books will appear here once the catalog is populated.</div>
<%
	}
%>
                </div>
            </div>
        </section>

        <!-- ================= LIBRARY SERVICES ================= -->
        <section class="home-section home-section-alt">
            <div class="container">
                <div class="section-head">
                    <h2 class="section-title">Library Services</h2>
                    <p class="section-sub">Everything you need to make the most of your library.</p>
                </div>
                <div class="row g-4">
                    <div class="col-12 col-md-6 col-lg-3">
                        <div class="service-card h-100">
                            <div class="service-icon"><i class="bi bi-search"></i></div>
                            <h5>Browse the Catalog</h5>
                            <p>Search thousands of titles by name, author or ISBN, and explore by category.</p>
                        </div>
                    </div>
                    <div class="col-12 col-md-6 col-lg-3">
                        <div class="service-card h-100">
                            <div class="service-icon"><i class="bi bi-book"></i></div>
                            <h5>Request &amp; Borrow</h5>
                            <p>Request books online and track approvals, due dates and returns from one place.</p>
                        </div>
                    </div>
                    <div class="col-12 col-md-6 col-lg-3">
                        <div class="service-card h-100">
                            <div class="service-icon"><i class="bi bi-person-badge"></i></div>
                            <h5>My Account</h5>
                            <p>Manage your profile, change your password and review your borrowing history.</p>
                        </div>
                    </div>
                    <div class="col-12 col-md-6 col-lg-3">
                        <div class="service-card h-100">
                            <div class="service-icon"><i class="bi bi-shield-check"></i></div>
                            <h5>Safe &amp; Reliable</h5>
                            <p>Secure sign-in and role-based access for students, employees and visitors.</p>
                        </div>
                    </div>
                </div>
            </div>
        </section>

        <!-- ================= WHY CHOOSE ================= -->
        <section class="home-section">
            <div class="container">
                <div class="row align-items-center g-5">
                    <div class="col-lg-5">
                        <h2 class="section-title text-start mb-3">Why Choose Chris Library</h2>
                        <p class="text-muted">A purpose-built platform for modern academic libraries — simple, transparent and dependable.</p>
                        <a href="books.jsp" class="btn btn-primary mt-2"><i class="bi bi-book me-2"></i>Explore the Catalog</a>
                    </div>
                    <div class="col-lg-7">
                        <div class="row g-3">
                            <div class="col-12 col-sm-6">
                                <div class="why-item">
                                    <i class="bi bi-check-circle-fill"></i>
                                    <div><strong>Straightforward workflow</strong><p class="mb-0 text-muted small">Request, approve and return with clear status at every step.</p></div>
                                </div>
                            </div>
                            <div class="col-12 col-sm-6">
                                <div class="why-item">
                                    <i class="bi bi-check-circle-fill"></i>
                                    <div><strong>Real-time availability</strong><p class="mb-0 text-muted small">Know how many copies are on the shelf before you borrow.</p></div>
                                </div>
                            </div>
                            <div class="col-12 col-sm-6">
                                <div class="why-item">
                                    <i class="bi bi-check-circle-fill"></i>
                                    <div><strong>Digital catalog</strong><p class="mb-0 text-muted small">Covers, descriptions and locations for every title.</p></div>
                                </div>
                            </div>
                            <div class="col-12 col-sm-6">
                                <div class="why-item">
                                    <i class="bi bi-check-circle-fill"></i>
                                    <div><strong>Role-based access</strong><p class="mb-0 text-muted small">Appropriate permissions for students, employees and visitors.</p></div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </section>

        <!-- ================= RECENTLY ADDED ================= -->
        <section class="home-section home-section-alt">
            <div class="container">
                <div class="section-head">
                    <h2 class="section-title">Recently Added Books</h2>
                    <p class="section-sub">Fresh arrivals to the collection.</p>
                </div>
                <div class="row g-4">
<%
	int recentCnt = 0;
	for(Document b : recent) {
		int avail = b.get("availableCopies") == null ? 0 : ((Number) b.get("availableCopies")).intValue();
		String bname = trimNull(b.getString("bookname"));
		String bauthor = trimNull(b.getString("author"));
		String bcat = trimNull(b.getString("category"));
		recentCnt++;
%>
                    <div class="col-6 col-md-3">
                        <div class="card book-card h-100 book-feature-card">
                            <div class="book-cover-wrap">
                                <img class="book-cover" src="<%=LibraryUtil.bookCoverUrl(b, ctx)%>" alt="Cover of <%=bname == null ? "" : bname%>" loading="lazy" />
                            </div>
                            <div class="card-body d-flex flex-column">
                                <span class="badge text-bg-primary align-self-start mb-2"><%=bcat == null ? "General" : bcat%></span>
                                <h6 class="book-title mb-1"><%=bname == null ? "Untitled" : bname%></h6>
                                <p class="text-muted small mb-3">by <%=bauthor == null ? "Unknown" : bauthor%></p>
                                <a href="book-detail.jsp?id=<%=b.getObjectId("_id")%>" class="btn btn-outline-primary btn-sm mt-auto"><i class="bi bi-eye me-1"></i>View Details</a>
                            </div>
                        </div>
                    </div>
<%
	}
	if(recentCnt == 0) {
%>
                    <div class="col-12 text-center text-muted py-4">New books will appear here as they are added.</div>
<%
	}
%>
                </div>
            </div>
        </section>
    </main>

    <!-- ================= LOGIN MODAL ================= -->
    <div class="modal fade" id="loginModal" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-dialog-centered">
            <div class="modal-content" style="border: none;">
                <div class="auth-card border-0" style="box-shadow: none;">
                    <button type="button" class="btn-close" style="position: absolute; top: 14px; right: 14px;" data-bs-dismiss="modal" aria-label="Close"></button>
                    <div class="auth-brand-row">
                        <img src="assets/img/logo1.svg" height="40" width="99" alt="Chris Library" />
                    </div>
                    <div class="g-avatar" aria-hidden="true">
                        <i class="bi bi-person-fill text-primary" style="font-size: 2.4rem;"></i>
                    </div>
                    <h1>Sign in</h1>
                    <p class="subtitle">to continue to Chris Library</p>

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

                    <form role="form" method="post" action="index.jsp#login">
                        <div class="auth-field">
                            <input type="text" name="emailid" id="emailid" autocomplete="off" placeholder=" " required />
                            <label for="emailid">Email</label>
                        </div>
                        <div class="auth-field">
                            <input type="password" name="password" id="password" autocomplete="off" placeholder=" " required />
                            <label for="password">Password</label>
                        </div>
                        <a href="#" class="auth-helper-link">Forgot password?</a>

                        <div class="auth-actions">
                            <a href="signup.jsp" class="auth-create">Create account</a>
                            <button type="submit" name="login" value="login" class="auth-next">Sign in</button>
                        </div>
                    </form>

                    <p class="auth-footer-note">Not your device? Use a private window to sign in.</p>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>