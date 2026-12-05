<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import= "static com.mongodb.client.model.Filters.*"
	import= "static com.mongodb.client.model.Updates.*"
	import="com.library.db.dbConnect"%>
<%
	MongoDatabase db = dbConnect.getDatabase();

	if(session.getAttribute("alogin")==null)
	{
		response.sendRedirect("../index.jsp");
	}
	else
	{
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Add Book</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Add Book</h4>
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
                                <div class="mb-3">
                                    <label class="form-label">Book Name<span class="text-danger">*</span></label>
                                    <input class="form-control" type="text" name="bookname" autocomplete="off" required />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Category<span class="text-danger">*</span></label>
                                    <select class="form-select" name="category" required="required">
                                        <option value=""> Select Category</option>
                                    <%
                                        MongoCollection<Document> collectionCat = db.getCollection("categories");
                                        MongoCursor<Document> cursor = collectionCat.find().iterator();
                                        while(cursor.hasNext())
                                        {
                                            Document myDoc = cursor.next();
                                    %>
                                        <option value="<%=myDoc.get("category")%>"><%=myDoc.get("category")%></option>
                                    <% } cursor.close(); %>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Author<span class="text-danger">*</span></label>
                                    <select class="form-select" name="author" required="required">
                                        <option value=""> Select Author</option>
                                    <%
                                        MongoCollection<Document> collectionAut = db.getCollection("authors");
                                        MongoCursor<Document> cursor2 = collectionAut.find().iterator();
                                        while(cursor2.hasNext())
                                        {
                                            Document myDoc2 = cursor2.next();
                                    %>
                                        <option value="<%=myDoc2.get("author")%>"><%=myDoc2.get("author")%></option>
                                    <%
                                        }
                                        cursor2.close();
                                    %>
                                    </select>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">ISBN Number<span class="text-danger">*</span></label>
                                    <input class="form-control" type="text" name="isbn" required="required" autocomplete="off" />
                                    <div class="form-text">An ISBN is an International Standard Book Number. ISBN must be unique.</div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Publisher</label>
                                    <input class="form-control" type="text" name="publisher" autocomplete="off" />
                                </div>
                                <div class="row">
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Publication Year</label>
                                        <input class="form-control" type="number" min="1000" max="2200" name="publicationYear" autocomplete="off" />
                                    </div>
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Language</label>
                                        <input class="form-control" type="text" name="language" autocomplete="off" placeholder="e.g. English" />
                                    </div>
                                    <div class="col-md-4 mb-3">
                                        <label class="form-label">Total Copies<span class="text-danger">*</span></label>
                                        <input class="form-control" type="number" min="1" name="totalCopies" value="1" autocomplete="off" required="required" />
                                    </div>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Shelf Location</label>
                                    <input class="form-control" type="text" name="shelfLocation" autocomplete="off" placeholder="e.g. A-12" />
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Description</label>
                                    <textarea class="form-control" name="description" rows="3" autocomplete="off"></textarea>
                                </div>

                                <!-- Book Cover -->
                                <div class="mb-3">
                                    <label class="form-label">Book Cover</label>
                                    <div class="card cover-card">
                                        <div class="card-body">
                                            <div class="row g-3">
                                                <div class="col-md-5 text-center">
                                                    <img id="coverPreview" class="book-cover book-cover-lg" src="../assets/img/book-cover-placeholder.svg" alt="Cover preview" />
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
                                                    <input class="form-control form-control-sm" type="url" id="coverURL" name="coverURL" placeholder="https://example.com/book-cover.jpg" autocomplete="off" />
                                                    <div id="urlMsg" class="form-text text-danger d-none"></div>
                                                </div>
                                            </div>
                                        </div>
                                    </div>
                                </div>

                                <button type="submit" name="add" value="add" class="btn btn-primary"><i class="bi bi-plus-circle me-2"></i>Add</button>
                            </form>
                    </div>
                </div>
            </div>
        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="../assets/js/custom.js"></script>
    <script>
        var coverPreview = document.getElementById('coverPreview');
        var dropZone = document.getElementById('dropZone');
        var coverInput = document.getElementById('coverInput');
        var coverURLInput = document.getElementById('coverURL');

        var PLACEHOLDER = '<%=request.getContextPath()%>/assets/img/book-cover-placeholder.svg';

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
            if (!/^https?:\/\/.*\.(jpe?g|png|webp)(\?.*)?$/i.test(val)) {
                setUrlMsg('Please enter a direct image URL (.jpg, .png or .webp).');
                coverPreview.src = PLACEHOLDER;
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
<%
}
%>