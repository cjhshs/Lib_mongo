<%@page import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import="com.library.db.dbConnect"
		import="com.library.db.LibraryUtil"%>
<%!
	private static String trimNull(String s) { return s == null || s.trim().isEmpty() ? null : s.trim(); }
	private static String escAttr(String s) {
		if (s == null) return "";
		return s.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&#39;");
	}
%>
<%
	MongoDatabase db = dbConnect.getDatabase();
	String ctx = request.getContextPath();
	String q = request.getParameter("q");
	String cat = request.getParameter("category");
	Document filter = new Document();
	if(q != null && !q.trim().isEmpty()) {
		String pat = java.util.regex.Pattern.quote(q);
		filter = new Document("$or", java.util.Arrays.asList(
				new Document("bookname", new Document("$regex", pat).append("$options", "i")),
				new Document("author", new Document("$regex", pat).append("$options", "i")),
				new Document("isbn", new Document("$regex", pat).append("$options", "i"))));
	}
	if(cat != null && !cat.trim().isEmpty() && !"all".equals(cat)) {
		filter = new Document("$and", java.util.Arrays.asList(filter, new Document("category", cat)));
	}
	MongoCollection<Document> books = db.getCollection("books");
	MongoCursor<Document> cursor = books.find(filter).sort(new Document("bookname", 1)).iterator();
	MongoCollection<Document> cats = db.getCollection("categories");
	String userType = (String) session.getAttribute("userType");
	boolean canBorrow = "student".equalsIgnoreCase(userType) || "employee".equalsIgnoreCase(userType);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Browse Books | Chris Library</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Browse the Catalog</h4>

            <form class="row g-2 mb-4" method="get">
                <div class="col-md-5 col-lg-4">
                    <input class="form-control" type="text" name="q" placeholder="Search by title, author or ISBN..." value="<%=q == null ? "" : q%>" />
                </div>
                <div class="col-md-4 col-lg-3">
                    <select class="form-select" name="category">
                        <option value="all">All Categories</option>
<%
	MongoCursor<Document> cc = cats.find().sort(new Document("category", 1)).iterator();
	while(cc.hasNext()) {
		Document c = cc.next();
		String cn = c.getString("category");
		String sel = (cat != null && cn != null && cn.equals(cat)) ? "selected" : "";
%>
                        <option value="<%=cn == null ? "" : cn%>" <%=sel%>><%=cn == null ? "N/A" : cn%></option>
<%
	}
	cc.close();
%>
                    </select>
                </div>
                <div class="col-auto">
                    <button class="btn btn-primary" type="submit"><i class="bi bi-search me-1"></i>Search</button>
                    <% if((q != null && !q.isEmpty()) || (cat != null && !"all".equals(cat))){ %>
                    <a href="books.jsp" class="btn btn-outline-secondary">Clear</a>
                    <% } %>
                </div>
            </form>

            <div class="row g-3">
<%
	int cnt = 0;
	while(cursor.hasNext())
	{
		Document book = cursor.next();
		int avail = book.get("availableCopies") == null ? 0 : ((Number)book.get("availableCopies")).intValue();
		int total = book.get("totalCopies") == null ? 0 : ((Number)book.get("totalCopies")).intValue();
		boolean inStock = avail > 0;
		String cover = LibraryUtil.bookCoverUrl(book, ctx);
		String bname = trimNull(book.getString("bookname"));
		String bauthor = trimNull(book.getString("author"));
		String bcat = trimNull(book.getString("category"));
		String bpub = trimNull(book.getString("publisher"));
		String byear = book.get("publicationYear") == null ? "" : book.get("publicationYear").toString();
		String blang = trimNull(book.getString("language"));
		String bshelf = trimNull(book.getString("shelfLocation"));
		String bdesc = trimNull(book.getString("description"));
		cnt++;
%>
                <div class="col-12 col-sm-6 col-lg-4 col-xl-3">
                    <div class="card book-card h-100">
                        <div class="book-cover-wrap">
                            <img class="book-cover" src="<%=cover%>" alt="Cover of <%=escAttr(bname)%>" loading="lazy" />
                            <span class="badge book-avail <%= inStock ? "text-bg-success" : "text-bg-danger" %>"><%= inStock ? "Available" : "Out of Stock" %></span>
                        </div>
                        <div class="card-body d-flex flex-column">
                            <span class="badge text-bg-primary align-self-start mb-2"><%=bcat == null ? "General" : bcat%></span>
                            <h6 class="book-title mb-1"><%=bname == null ? "Untitled" : bname%></h6>
                            <p class="text-muted small mb-2">by <%=bauthor == null ? "Unknown" : bauthor%></p>
                            <p class="small text-muted mb-3"><i class="bi bi-copy me-1"></i><%=avail%> of <%=total%> available</p>
                            <button type="button" class="btn btn-outline-primary mt-auto book-view-btn" data-bs-toggle="tooltip" data-bs-placement="top" title="View Details"
                                    data-id="<%=book.getObjectId("_id")%>"
                                    data-title="<%=escAttr(bname)%>"
                                    data-author="<%=escAttr(bauthor)%>"
                                    data-isbn="<%=escAttr(book.getString("isbn"))%>"
                                    data-publisher="<%=escAttr(bpub)%>"
                                    data-year="<%=escAttr(byear)%>"
                                    data-category="<%=escAttr(bcat)%>"
                                    data-language="<%=escAttr(blang)%>"
                                    data-shelf="<%=escAttr(bshelf)%>"
                                    data-desc="<%=escAttr(bdesc)%>"
                                    data-avail="<%=avail%>"
                                    data-total="<%=total%>"
                                    data-cover="<%=escAttr(cover)%>"
                                    data-stock="<%=inStock ? "1" : "0"%>"
                                    onclick="showBookDetails(this)"><i class="bi bi-eye me-1"></i>View Details</button>
                        </div>
                    </div>
                </div>
<%
	}
	cursor.close();
	if(cnt == 0) {
%>
                <div class="col-12">
                    <div class="text-center py-5 text-muted">
                        <i class="bi bi-search fs-1 mb-3"></i>
                        <h5>No books found</h5>
                        <p>Try a different search term or category.</p>
                    </div>
                </div>
<%
	}
%>
            </div>
        </div>
    </main>

    <!-- Book Details Modal -->
    <div class="modal fade" id="bookModal" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title">Book Details</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div class="row g-4">
                        <div class="col-md-4 text-center">
                            <img id="bmCover" class="book-cover book-cover-lg w-100" src="" alt="Book cover" />
                        </div>
                        <div class="col-md-8">
                            <h4 id="bmTitle" class="fw-bold mb-1"></h4>
                            <p class="text-muted mb-3" id="bmAuthor"></p>
                            <div class="row g-2 mb-2">
                                <div class="col-sm-6"><div class="bm-label">ISBN</div><div id="bmIsbn">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Publisher</div><div id="bmPublisher">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Publication Year</div><div id="bmYear">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Category</div><div id="bmCategory">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Language</div><div id="bmLanguage">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Shelf Location</div><div id="bmShelf">-</div></div>
                                <div class="col-sm-6"><div class="bm-label">Available Copies</div><div id="bmAvail">-</div></div>
                            </div>
                            <span id="bmStatus" class="badge d-inline-block"></span>
                            <div class="bm-label mt-3">Description</div>
                            <p class="mb-0" id="bmDesc"></p>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Close</button>
                    <a href="#" id="bmBorrow" class="btn btn-primary"><i class="bi bi-book me-1"></i>Request to Borrow</a>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        var LOGGED_IN = <%= session.getAttribute("login") != null %>;
        var CAN_BORROW = <%= canBorrow %>;
        function setBm(id, val) { var el = document.getElementById(id); if (el) el.textContent = (val === null || val === undefined || val === '' ? '-' : val); }
        function showBookDetails(btn) {
            var d = btn.dataset;
            setBm('bmTitle', d.title);
            setBm('bmAuthor', 'by ' + d.author);
            setBm('bmIsbn', d.isbn);
            setBm('bmPublisher', d.publisher);
            setBm('bmYear', d.year);
            setBm('bmCategory', d.category);
            setBm('bmLanguage', d.language);
            setBm('bmShelf', d.shelf);
            setBm('bmAvail', (d.avail || 0) + ' of ' + (d.total || 0) + ' available');
            document.getElementById('bmCover').src = d.cover;
            var inStock = d.stock === '1';
            var st = document.getElementById('bmStatus');
            st.className = 'badge d-inline-block ' + (inStock ? 'text-bg-success' : 'text-bg-danger');
            st.textContent = inStock ? 'Available' : 'Out of Stock';
            setBm('bmDesc', (d.desc && d.desc !== '') ? d.desc : 'No description available for this title.');
            var b = document.getElementById('bmBorrow');
            b.classList.remove('disabled');
            b.setAttribute('aria-disabled', 'false');
            if (inStock && CAN_BORROW && LOGGED_IN) {
                b.href = 'borrowBook.jsp?bookid=' + d.id;
                b.innerHTML = '<i class="bi bi-book me-1"></i>Request to Borrow';
            } else if (inStock && !LOGGED_IN) {
                b.href = 'index.jsp';
                b.innerHTML = '<i class="bi bi-box-arrow-in-right me-1"></i>Login to Borrow';
            } else {
                b.href = '#';
                b.classList.add('disabled');
                b.setAttribute('aria-disabled', 'true');
                b.innerHTML = '<i class="bi bi-x-circle me-1"></i>Not Available';
            }
            new bootstrap.Modal(document.getElementById('bookModal')).show();
        }
    </script>
</body>
</html>