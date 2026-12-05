package com.library.call;

import com.library.db.dbConnect;
import com.library.model.Call;
import com.library.service.CallService;
import com.mongodb.client.MongoDatabase;
import org.bson.Document;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.io.PrintWriter;
import java.text.SimpleDateFormat;
import java.util.List;

/**
 * Servlet for call history and status.
 * GET  /calls/history       - call history for current user
 * GET  /calls/status        - check if a user is in a call
 * GET  /calls/active        - get the active call for current user
 */
@WebServlet(urlPatterns = {"/calls/history", "/calls/status", "/calls/active"})
public class CallServlet extends HttpServlet {

    private final CallService callService = new CallService();

    private String[] resolveUser(HttpSession session) {
        if (session == null) return null;
        String userId = (String) session.getAttribute("stdid");
        String userType = (String) session.getAttribute("userType");
        if (userId != null) {
            return new String[]{userId, userType != null ? userType : "student"};
        }
        String adminUser = (String) session.getAttribute("alogin");
        if (adminUser != null) {
            return new String[]{adminUser, "admin"};
        }
        return null;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String[] user = resolveUser(session);
        if (user == null) {
            response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }

        String userId = user[0];
        String userType = user[1];
        String path = request.getServletPath();

        response.setContentType("application/json");
        PrintWriter out = response.getWriter();
        SimpleDateFormat sdf = new SimpleDateFormat("MMM dd, yyyy h:mm a");

        if (path.endsWith("/history")) {
            int limit = 50;
            try {
                String limitParam = request.getParameter("limit");
                if (limitParam != null) limit = Integer.parseInt(limitParam);
            } catch (NumberFormatException ignored) {}

            List<Call> calls = callService.getCallHistory(userId, limit);
            out.print("[");
            for (int i = 0; i < calls.size(); i++) {
                Call c = calls.get(i);
                if (i > 0) out.print(",");

                boolean isOutgoing = userId.equals(c.getCallerId());
                String otherId = isOutgoing ? c.getReceiverId() : c.getCallerId();
                String otherName = isOutgoing ? c.getReceiverName() : c.getCallerName();
                String otherType = isOutgoing ? c.getReceiverType() : c.getCallerType();

                out.print("{");
                out.print("\"callId\":\"" + esc(c.getCallId()) + "\",");
                out.print("\"otherId\":\"" + esc(otherId) + "\",");
                out.print("\"otherName\":\"" + esc(otherName != null ? otherName : otherId) + "\",");
                out.print("\"otherType\":\"" + esc(otherType != null ? otherType : "student") + "\",");
                out.print("\"callType\":\"" + c.getCallType().name() + "\",");
                out.print("\"status\":\"" + c.getStatus().name() + "\",");
                out.print("\"isOutgoing\":" + isOutgoing + ",");
                out.print("\"startedAt\":\"" + (c.getStartedAt() != null ? sdf.format(c.getStartedAt()) : "") + "\",");
                out.print("\"answeredAt\":\"" + (c.getAnsweredAt() != null ? sdf.format(c.getAnsweredAt()) : "") + "\",");
                out.print("\"endedAt\":\"" + (c.getEndedAt() != null ? sdf.format(c.getEndedAt()) : "") + "\",");
                out.print("\"duration\":" + c.getDuration());
                out.print("}");
            }
            out.print("]");
            out.flush();
            return;
        }

        if (path.endsWith("/status")) {
            String targetId = request.getParameter("userId");
            if (targetId == null || targetId.isEmpty()) {
                out.print("{\"error\":\"Missing userId\"}");
                out.flush();
                return;
            }
            boolean inCall = callService.isInActiveCall(targetId);
            Call activeCall = inCall ? callService.getActiveCall(targetId) : null;
            out.print("{\"inCall\":" + inCall
                    + (activeCall != null ? ",\"callType\":\"" + activeCall.getCallType().name() + "\"" : "")
                    + "}");
            out.flush();
            return;
        }

        if (path.endsWith("/active")) {
            Call activeCall = callService.getActiveCall(userId);
            if (activeCall == null) {
                out.print("{\"active\":false}");
            } else {
                boolean isOutgoing = userId.equals(activeCall.getCallerId());
                out.print("{\"active\":true,"
                        + "\"callId\":\"" + activeCall.getCallId() + "\","
                        + "\"callType\":\"" + activeCall.getCallType().name() + "\","
                        + "\"status\":\"" + activeCall.getStatus().name() + "\","
                        + "\"isOutgoing\":" + isOutgoing + ","
                        + "\"startedAt\":\"" + (activeCall.getStartedAt() != null ? sdf.format(activeCall.getStartedAt()) : "") + "\""
                        + "}");
            }
            out.flush();
            return;
        }

        out.print("{\"error\":\"Unknown endpoint\"}");
        out.flush();
    }

    private String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", "\\n").replace("\r", "\\r");
    }
}
