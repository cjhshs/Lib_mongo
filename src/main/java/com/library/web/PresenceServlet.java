package com.library.web;

import com.library.chat.ChatWebSocket;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;

/**
 * Presence helper endpoint.
 *
 * GET /presence/offline - Immediately flushes a user's online status after an
 * explicit logout. Used by logout.jsp (Image-ping, fire-and-forget) so the user
 * does not stay visible as ONLINE for the presence grace period.
 */
@WebServlet(urlPatterns = {"/presence/offline"})
public class PresenceServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        // Prefer the authenticated session identity; fall back to the uid that
        // logout.jsp sends after the session has already been invalidated.
        String uid = null;
        HttpSession session = request.getSession(false);
        if (session != null) {
            uid = (String) session.getAttribute("stdid");
            if (uid == null) {
                uid = (String) session.getAttribute("alogin");
            }
        }
        if (uid == null || uid.isEmpty()) {
            uid = request.getParameter("uid");
        }
        if (uid != null && !uid.isEmpty()) {
            ChatWebSocket.forceOfflineNow(uid);
        }
        response.setStatus(HttpServletResponse.SC_NO_CONTENT);
    }
}