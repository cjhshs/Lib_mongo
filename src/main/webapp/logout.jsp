<%
    String uid = (String) session.getAttribute("stdid");
    if (uid == null) uid = (String) session.getAttribute("alogin");
    session.invalidate();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8" />
    <meta http-equiv="Cache-Control" content="no-cache, no-store, must-revalidate" />
    <title>Logging out...</title>
</head>
<body>
    <script>
        var ctx = '<%= request.getContextPath() %>';
        var uid = '<%= uid != null ? uid : "" %>';
        if (uid) {
            try {
                new Image().src = ctx + '/presence/offline?uid=' + encodeURIComponent(uid) + '&t=' + Date.now();
                setTimeout(function() { location.replace(ctx + '/index.jsp'); }, 150);
            } catch (e) {
                location.replace(ctx + '/index.jsp');
            }
        } else {
            location.replace(ctx + '/index.jsp');
        }
    </script>
</body>
</html>