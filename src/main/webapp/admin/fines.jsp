<%@page 
	import="com.mongodb.client.*,org.bson.Document" 
	import="org.bson.*,java.util.Date,java.text.SimpleDateFormat"
	import= "static com.mongodb.client.model.Filters.*"
	import= "static com.mongodb.client.model.Updates.*"
	import= "org.bson.types.ObjectId,com.mongodb.client.model.Aggregates,com.mongodb.client.model.Accumulators,java.util.Arrays"
 	import="com.library.db.dbConnect"%>
<%
	MongoDatabase db = dbConnect.getDatabase();	
	int sum = 0 ;
%>
<%
if(session.getAttribute("alogin")==null)
{ 
	response.sendRedirect("../index.jsp");
}
else
{
	MongoCollection<Document> collection = db.getCollection("students");
	MongoCursor<Document> cursor = collection.find().iterator();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="../assets/img/logo1.svg">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Chris Library | Fines</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet" />
    <link href="https://cdn.datatables.net/1.13.8/css/dataTables.bootstrap5.min.css" rel="stylesheet" />
    <link href="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/css/select2.min.css" rel="stylesheet" />
    <link href="../assets/css/style.css" rel="stylesheet" />
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    <main class="content-wrapper">
        <div class="container py-4">
            <h4 class="header-line mb-4">Total Fine Paid by the Student</h4>
            <div class="row justify-content-center">
                <div class="col-lg-8 col-md-10 col-12">
                    <div class="card shadow-sm">
                        <div class="card-header"><i class="bi bi-cash-coin me-2"></i>Select Student and Duration</div>
                        <div class="card-body">
                            <form role="form" method="post">
                                <div class="mb-3">
                                    <label class="form-label">Search / Select Student<span class="text-danger">*</span></label>
                                    <select class="form-select" id="stdname" name="stdname" required>
                                    <%
                                        while(cursor.hasNext())
                                        {
                                            Document myDoc = cursor.next();
                                            String sname = myDoc.get("fullName",String.class);
                                            String sid = myDoc.get("studentID",String.class);
                                    %>
                                    <option value="<%=sid %>"><%=sname %> (<%=sid %>)</option>
                                    <%
                                        }
                                        cursor.close();
                                    %>
                                    </select>
                                </div>
                                <div class="row">
                                    <div class="col-md-6 mb-3">
                                        <label class="form-label">From<span class="text-danger">*</span></label>
                                        <input class="form-control" type="date" id="from" name="from" min="1900-01-01" max="2200-01-01" required>
                                    </div>
                                    <div class="col-md-6 mb-3">
                                        <label class="form-label">To<span class="text-danger">*</span></label>
                                        <input class="form-control" type="date" id="to" name="to" min="1900-01-01" max="2200-01-01" required>
                                    </div>
                                </div>
                                <button type="submit" name="genReport" value="genReport" id="submit" class="btn btn-primary"><i class="bi bi-file-earmark-text me-2"></i>Generate Report</button>
                            </form>
                        </div>
                    </div>
                </div>
            </div>
    <%
        String sid=request.getParameter("stdname");
    	String from=request.getParameter("from");
    	String to=request.getParameter("to");

		SimpleDateFormat sdt = new SimpleDateFormat("yyyy-MM-dd");
        
    	MongoCollection<Document> collectionBooks = db.getCollection("issuedbooks");

    	if(from != null && to != null){
    		Date fromDate = sdt.parse(from);
            java.util.Calendar cal = java.util.Calendar.getInstance();
            cal.setTime(sdt.parse(to));
            cal.add(java.util.Calendar.DAY_OF_MONTH, 1);
            Date toDate = cal.getTime();

            FindIterable<Document> findIterable = collectionBooks.find(and(gte("issuedDate", fromDate), lt("issuedDate", toDate),eq("studentID.studentID",sid)));
            FindIterable<Document> sumiter = collectionBooks.find(and(gte("issuedDate", fromDate), lt("issuedDate", toDate),eq("studentID.studentID",sid)));

            MongoCursor<Document> fineSum = sumiter.iterator();
            while(fineSum.hasNext()){
            	Document d = fineSum.next();
            	if(d.get("fine") != null){
            		sum = ((Number)d.get("fine")).intValue() + sum;
            	}
            }
            fineSum.close();

        	MongoCursor<Document> cursorbook = findIterable.iterator();
     %>
            <div class="card shadow-sm mt-4">
                <div class="card-header"><i class="bi bi-cash-stack me-2"></i>Total Fine</div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="table table-striped table-hover align-middle" id="dataTables-example">
                            <thead>
                                <tr>
                                    <th>Student ID</th>
                                    <th>Student Name</th>
                                    <th>Email</th>
                                    <th>Mobile Number</th>
                                    <th>Total Fine (PHP)</th>
                                </tr>
                            </thead>
                            <tbody>
<%
	if(cursorbook.hasNext())
	{
		Document myBooks = cursorbook.next();
		Document myDoc2 = myBooks.get("studentID", Document.class);
%>
                                <tr>
                                    <td><%=myDoc2.get("studentID")%></td>
                                    <td><%=myDoc2.getString("fullName")%></td>
                                    <td><%=myDoc2.get("email")%></td>
                                    <td><%=myDoc2.get("mobile")%></td>
                                    <td><%=sum%></td>
                                </tr>
<% } cursorbook.close(); %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
<%  }  %>

        </div>
    </main>
    <jsp:include page="includes/footer.jsp" />
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/js/select2.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="https://cdn.datatables.net/1.13.8/js/jquery.dataTables.min.js"></script>
    <script src="https://cdn.datatables.net/1.13.8/js/dataTables.bootstrap5.min.js"></script>
    <script>
        $(document).ready(function () {
            $('#stdname').select2({
                placeholder: 'Search student by name, ID or email...',
                allowClear: true,
                width: '100%'
            });
            $('#stdname').on('select2:open', function () {
                setTimeout(function () {
                    $('.select2-search__field').prop('placeholder', 'Type to search student...');
                }, 0);
            });
        });
    </script>
    <script src="../assets/js/custom.js"></script>
</body>
</html>
<% } %>