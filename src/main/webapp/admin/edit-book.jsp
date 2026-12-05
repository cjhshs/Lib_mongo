<%@page import="java.text.DateFormat,java.text.SimpleDateFormat,java.util.Date" 
		import="com.mongodb.client.*,org.bson.Document" 
		import= "static com.mongodb.client.model.Filters.*"
		import= "static com.mongodb.client.model.Updates.*"
		import= "org.bson.types.ObjectId"
		import="com.library.db.dbConnect"
		import="com.library.db.LibraryUtil"%>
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
	String bookid=request.getParameter("bookid");
	
	MongoCollection<Document> collection = db.getCollection("books");
	Document myDoc = collection.find(eq("_id", new ObjectId(bookid))).first();
	if(myDoc == null) { response.sendRedirect("manage-books.jsp"); return; }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Edit Book</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Edit Book</h4>
            <div class="row justify-content-center">
                <div class="col-lg-7 col-md-9 col-12">
                    <% if(session.getAttribute("error")!=null) { %>
                    <div class="alert alert-danger alert-dismissible fade show"><strong>Error:</strong> <%=session.getAttribute("error")%><% session.setAttribute("error",null); %>
                        <button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>
                    <% } %>
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-book me-2"></i>Book Info</div>
                        <div class="card-body">
                            <form role="form" method="post" action="save-book" enctype="multipart/form-data">
                                <input type="hidden" name="bookid" value="<%=bookid%>" />
                                <div class="mb-3">
                                    <label class="form-label">Book Name<span class="text-danger">*</span></label>
                                    <input class="form-control" type="text" name="bookname" value="<%=(String) myDoc.get("bookname")%>" autocomplete="off" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Category<span class="text-danger">*</span></label>
                                    <select class="form-select" name="category" required="required">
                                        <option value="<%=(String) myDoc.get("category")%>"><%=(String) myDoc.get("category")%></option>
                                    <%
                                        MongoCollection<Document> collectionCat = db.getCollection("categories");
                                        MongoCursor<Document> cursor = collectionCat.find().iterator();
                                        String selecCat = (String) myDoc.get("category");
                                        while(cursor.hasNext())
                                        {
                                            Document myDoc1 = cursor.next();
                                            String ct = (String) myDoc1.get("category");
                                            if(selecCat != null && selecCat.equalsIgnoreCase(ct)){ continue; }
                                    %>
                                        <option value="<%=ct%>"><%=ct%></option>
                                    <% } cursor.close(); %>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Author<span class="text-danger">*</span></label>
                                    <select class="form-select" name="author" required="required">
                                        <option value="<%=(String) myDoc.get("author")%>"><%=(String) myDoc.get("author")%></option>
                                    <%
                                        MongoCollection<Document> collectionAut = db.getCollection("authors");
                                        MongoCursor<Document> cursor2 = collectionAut.find().iterator();
                                        String selectAut = (String) myDoc.get("author");
                                        while(cursor2.hasNext())
                                        {
                                            Document myDoc2 = cursor2.next();
                                            String aut = (String) myDoc2.get("author");
                                            if(selectAut != null && selectAut.equalsIgnoreCase(aut)){ continue; }
                                    %>
                                        <option value="<%=aut%>"><%=aut%></option>
                                    <% } cursor2.close(); %>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">ISBN Number<span class="text-danger">*</span></label>
                                    <input class="form-control" type="text" name="isbn" value="<%=(String) myDoc.get("isbn")%>" autocomplete="off" required="required" />
                                    <div class="form-text">An ISBN is an International Standard Book Number. ISBN must be unique.</div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Publisher</label>
                                    <input class="form-control" type="text" name="publisher" value="<%=(String) myDoc.get("publisher")%>" autocomplete="off" />
                                </div>
                                <div class="row">
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Publication Year</label>
                                        <input class="form-control" type="number" min="1000" max="2200" name="publicationYear" value="<%=myDoc.get("publicationYear") == null ? "" : myDoc.get("publicationYear").toString()%>" autocomplete="off" />
                                    </div>
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Language</label>
                                        <input class="form-control" type="text" name="language" value="<%=myDoc.get("language") == null ? "" : myDoc.get("language").toString()%>" autocomplete="off" placeholder="e.g. English" />
                                    </div>
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Total Copies</label>
                                        <input class="form-control" type="number" min="1" name="totalCopies" value="<%=myDoc.get("totalCopies") == null ? "1" : myDoc.get("totalCopies").toString()%>" autocomplete="off" />
                                    </div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Shelf Location</label>
                                    <input class="form-control" type="text" name="shelfLocation" value="<%=myDoc.get("shelfLocation") == null ? "" : myDoc.get("shelfLocation").toString()%>" autocomplete="off" placeholder="e.g. A-12" />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Available Copies</label>
                                    <input class="form-control" type="number" min="0" name="availableCopies" value="<%=myDoc.get("availableCopies") == null ? "0" : myDoc.get("availableCopies").toString()%>" autocomplete="off" />
                                    <div class="form-text">Only the administrator can adjust this; it is normally managed by approvals and returns.</div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Description</label>
                                    <textarea class="form-control" name="description" rows="3" autocomplete="off"><%=(String) myDoc.get("description")%></textarea>
                                </div>

                                <!-- Book Cover -->
                                <div class="mb-3">
                                    <label class="form-label">Book Cover</label>
                                    <div class="card cover-card">
                                        <div class="card-body">
                                            <div class="row g-3">
                                                <div class="col-md-5 text-center">
                                                    <img id="coverPreview" class="book-cover book-cover-lg" src="<%=LibraryUtil.bookCoverUrl(myDoc, request.getContextPath())%>" alt="Cover preview" />
                                                    <% if(myDoc.get("coverFilename") != null) { %>
                                                    <p class="small text-muted mt-2 mb-0"><i class="bi bi-file-earmark-image me-1"></i><%=myDoc.get("coverFilename")%></p>
                                                    <% } %>
                                                </div>
                                                <div class="col-md-7">
                                                    <div id="dropZone" class="upload-zone">
                                                        <i class="bi bi-cloud-arrow-up fs-3 mb-2"></i>
                                                        <p class="mb-1">Drag &amp; drop a cover image here</p>
                                                        <p class="small text-muted mb-2">JPG, JPEG, PNG or WEBP &middot; max 2 MB</p>
                                                        <label class="btn btn-outline-primary btn-sm mb-0">
                                                            <i class="bi bi-upload me-1"></i>Browse File
                                                            <input type="file" id="coverInput" name="cover" accept=".jpg,.jpeg,.png,.webp" class="d-none" />
                                                        </label>
                                                    </div>
                                                    <div class="text-center my-2 text-muted">- or -</div>
                                                    <label class="form-label small mb-1">Online Image URL</label>
                                                    <input class="form-control form-control-sm" type="url" id="coverURL" name="coverURL" value="<%=(myDoc.get("coverURL") == null ? "" : myDoc.get("coverURL").toString())%>" placeholder="https://example.com/book-cover.jpg" autocomplete="off" />
                                                    <div id="urlMsg" class="form-text text-danger d-none"></div>
                                                    <div class="form-text">Leave both empty to keep the current cover.</div>
                                                </div>
                                            </div>
                                        </div>
                                    </div>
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
    <script>
        var coverPreview = document.getElementById('coverPreview');
        var dropZone = document.getElementById('dropZone');
        var coverInput = document.getElementById('coverInput');
        var coverURLInput = document.getElementById('coverURL');

        var PLACEHOLDER = '<%=request.getContextPath()%>/assets/img/book-cover-placeholder.svg';
        var CURRENT_URL = coverURLInput.value.trim();

        function previewFile(file) {
            if (!file) return;
            if (file.size > 2 * 1024 * 1024) {
                setUrlMsg('File is too large. Maximum size is 2 MB.');
                return;
            }
            var ok = /\.(jpe?g|png|webp)$/i.test(file.name);
            if (!ok) {
                setUrlMsg('Invalid file type. Allowed: JPG, JPEG, PNG, WEBP.');
                return;
            }
            coverURLInput.value = '';
            setUrlMsg('');
            var reader = new FileReader();
            reader.onload = function (e) { coverPreview.src = e.target.result; };
            reader.readAsDataURL(file);
        }
        function setUrlMsg(msg) {
            var el = document.getElementById('urlMsg');
            el.textContent = msg;
            el.classList.toggle('d-none', !msg);
        }
        function previewUrl() {
            var val = coverURLInput.value.trim();
            if (!val) { setUrlMsg(''); return; }
            if (!/^https?:\/\/.*\.(jpe?g|png|webp)(\?.*)?$/i.test(val)) {
                setUrlMsg('Please enter a direct image URL (.jpg, .png or .webp).');
                return;
            }
            setUrlMsg('');
            coverInput.value = '';
            var img = new Image();
            img.onload = function () { coverPreview.src = val; };
            img.onerror = function () { setUrlMsg('The image could not be loaded. Please check the URL.'); coverPreview.src = PLACEHOLDER; };
            img.src = val;
        }
        function syncDrop(state) { dropZone.classList.toggle('upload-zone-active', state); }

        dropZone.addEventListener('dragover', function (e) { e.preventDefault(); syncDrop(true); });
        dropZone.addEventListener('dragleave', function () { syncDrop(false); });
        dropZone.addEventListener('drop', function (e) {
            e.preventDefault();
            syncDrop(false);
            if (e.dataTransfer.files && e.dataTransfer.files.length) {
                coverInput.files = e.dataTransfer.files;
                previewFile(e.dataTransfer.files[0]);
            }
        });
        coverInput.addEventListener('change', function () { previewFile(this.files ? this.files[0] : null); });
        coverURLInput.addEventListener('blur', previewUrl);
        coverURLInput.addEventListener('keypress', function (e) { if (e.key === 'Enter') previewUrl(); });
    </script>
</body>
</html>
<% } %>