<%@page import="com.mongodb.client.*,org.bson.Document" 
    import= "static com.mongodb.client.model.Filters.*"
    import="org.bson.types.ObjectId"
    import="com.library.db.dbConnect"
    import="com.library.db.LibraryUtil"%>
<%!
	private static String trimNull(String s) { return s == null || s.trim().isEmpty() ? null : s.trim(); }
%>
<%
    MongoDatabase db = dbConnect.getDatabase();
    String ctx = request.getContextPath();
    String bookId = request.getParameter("id");

    if (bookId == null || bookId.trim().isEmpty()) {
        response.sendRedirect("index.jsp");
        return;
    }

    Document book = db.getCollection("books").find(eq("_id", new ObjectId(bookId))).first();

    if (book == null) {
        response.sendRedirect("index.jsp");
        return;
    }

    int totalCopies = book.get("totalCopies") == null ? 0 : ((Number) book.get("totalCopies")).intValue();
    int availableCopies = book.get("availableCopies") == null ? 0 : ((Number) book.get("availableCopies")).intValue();
    boolean inStock = availableCopies > 0;
    String sessType = (String) session.getAttribute("userType");
    if (sessType == null) sessType = "student";
    boolean canBorrow = "student".equalsIgnoreCase(sessType) || "employee".equalsIgnoreCase(sessType);
    boolean isVisitor = "visitor".equalsIgnoreCase(sessType);

    String bname = trimNull(book.getString("bookname"));
    String bauthor = trimNull(book.getString("author"));
    String bcat = trimNull(book.getString("category"));
    String bpub = trimNull(book.getString("publisher"));
    String byear = book.get("publicationYear") == null ? "N/A" : book.get("publicationYear").toString();
    String blang = trimNull(book.getString("language"));
    String bshelf = trimNull(book.getString("shelfLocation"));
    String bisbn = trimNull(book.getString("isbn"));
    String bdesc = trimNull(book.getString("description"));
    String cover = LibraryUtil.bookCoverUrl(book, ctx);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title><%=bname == null ? "Book" : bname%> | Chris Library</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <main class="container py-5">
        <div class="row g-4">
            <!-- Book Cover -->
            <div class="col-lg-4">
                <div class="card shadow-sm">
                    <img src="<%=cover%>" class="book-cover book-cover-lg w-100" alt="Cover of <%=bname != null ? bname : ""%>" />
                    <div class="card-body">
                        <span class="badge text-bg-info mb-2"><%=bcat == null ? "General" : bcat%></span>
                        <span class="badge <%= inStock ? "text-bg-success" : "text-bg-danger" %> mb-2"><%= inStock ? "Available" : "Out of Stock" %></span>
                        <div class="d-flex gap-2 mt-3">
                            <% if (session.getAttribute("login") != null && canBorrow) { %>
                            <a href="borrowBook.jsp?bookid=<%= book.getObjectId("_id") %>" class="btn btn-primary flex-fill">
                                <i class="bi bi-book me-2"></i>Request to Borrow
                            </a>
                            <% } else if (session.getAttribute("login") != null && isVisitor) { %>
                            <button class="btn btn-secondary flex-fill" disabled>
                                <i class="bi bi-eye me-2"></i>Read-Only Account
                            </button>
                            <% } else { %>
                            <a href="borrowBook.jsp?bookid=<%= book.getObjectId("_id") %>" class="btn btn-primary flex-fill"
                               onclick="return requireLogin(this.href)">
                                <i class="bi bi-book me-2"></i>Borrow Now
                            </a>
                            <% } %>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Book Details -->
            <div class="col-lg-8">
                <nav aria-label="breadcrumb" class="mb-3">
                    <ol class="breadcrumb"><li class="breadcrumb-item"><a href="books.jsp">Books</a></li><li class="breadcrumb-item active"><%=bname == null ? "Book" : bname%></li></ol>
                </nav>

                <h1 class="fw-bold mb-1"><%=bname == null ? "Untitled" : bname%></h1>
                <p class="text-muted mb-3">by <%=bauthor == null ? "Unknown" : bauthor%></p>

                <div class="row g-2 mb-4">
                    <div class="col-md-3"><strong>ISBN:</strong> <%=bisbn == null ? "N/A" : bisbn%></div>
                    <div class="col-md-3"><strong>Category:</strong> <%=bcat == null ? "N/A" : bcat%></div>
                    <div class="col-md-3"><strong>Status:</strong> <span class="badge <%= inStock ? "text-bg-success" : "text-bg-danger" %>"><%= inStock ? "Available" : "Out of Stock" %></span></div>
                    <div class="col-md-3"><strong>Copies:</strong> <%=availableCopies%> / <%=totalCopies%></div>
                    <div class="col-md-3"><strong>Publisher:</strong> <%=bpub == null ? "N/A" : bpub%></div>
                    <div class="col-md-3"><strong>Publication Year:</strong> <%=byear%></div>
                    <div class="col-md-3"><strong>Language:</strong> <%=blang == null ? "N/A" : blang%></div>
                    <div class="col-md-3"><strong>Shelf Location:</strong> <%=bshelf == null ? "N/A" : bshelf%></div>
                </div>

                <% if (bdesc != null) { %>
                <div class="mb-4">
                    <h6 class="text-uppercase text-muted fw-semibold">Description</h6>
                    <p class="mb-0"><%=bdesc%></p>
                </div>
                <% } %>
            </div>
        </div>
    </main>

    <!-- Login Required Modal -->
    <div class="modal fade" id="loginRequiredModal" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-dialog-centered">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title"><i class="bi bi-lock me-2"></i>Login Required</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    You must be logged in to borrow books. Please login or sign up to continue.
                </div>
                <div class="modal-footer">
                    <a href="signup.jsp" class="btn btn-outline-primary">Sign Up</a>
                    <a href="index.jsp" class="btn btn-primary"><i class="bi bi-box-arrow-in-right me-1"></i>Login</a>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />

    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        function requireLogin(url) {
            const isLoggedIn = <%= session.getAttribute("login") != null ? "true" : "false" %>;
            if (!isLoggedIn) {
                const modalEl = document.getElementById('loginRequiredModal');
                if (modalEl) {
                    const modal = new bootstrap.Modal(modalEl);
                    modal.show();
                    sessionStorage.setItem('redirectAfterLogin', 'student');
                    sessionStorage.setItem('redirectUrl', url);
                    return false;
                }
                window.location.href = 'index.jsp';
                return false;
            }
            return true;
        }
    </script>
</body>
</html>