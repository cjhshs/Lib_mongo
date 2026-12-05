<footer class="site-footer py-4 mt-auto">
    <div class="container">
        <div class="row align-items-center">
            <div class="col-md-6 text-center text-md-start">
                <p class="mb-0">&copy; 2026 Chris Library. Admin Panel. All rights reserved.</p>
            </div>
            <div class="col-md-6 text-center text-md-end">
                <a href="../index.jsp">View Site</a>
                <span class="mx-2 text-muted">|</span>
                <a href="logout.jsp">Log Out</a>
            </div>
        </div>
    </div>
</footer>
<script>
    document.addEventListener('DOMContentLoaded', function () {
        var tooltipTriggerList = [].slice.call(document.querySelectorAll('[data-bs-toggle="tooltip"]'));
        tooltipTriggerList.forEach(function (el) { new bootstrap.Tooltip(el); });
    });
</script>