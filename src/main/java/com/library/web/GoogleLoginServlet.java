package com.library.web;

import com.library.auth.GoogleAuthConfig;
import com.library.auth.GoogleOAuthService;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;

/**
 * Initiates the Google OAuth 2.0 flow by generating a secure CSRF state token
 * and redirecting the browser to Google's OAuth 2.0 authorization server.
 */
@WebServlet("/google-login")
public class GoogleLoginServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        processRequest(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        processRequest(request, response);
    }

    private void processRequest(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (!GoogleAuthConfig.isConfigured(getServletContext())) {
            System.err.println("Google OAuth is not configured. Please set GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET.");
            response.sendRedirect(request.getContextPath() + "/index.jsp?googleError=unconfigured");
            return;
        }

        try {
            String clientId = GoogleAuthConfig.getClientId(getServletContext());
            String redirectUri = GoogleAuthConfig.getRedirectUri(getServletContext(), request);
            String stateToken = GoogleOAuthService.generateStateToken();

            HttpSession session = request.getSession(true);
            session.setAttribute("oauth2_state", stateToken);

            String authUrl = GoogleOAuthService.buildAuthorizationUrl(clientId, redirectUri, stateToken);
            response.sendRedirect(authUrl);

        } catch (Exception e) {
            System.err.println("Failed to initiate Google login: " + e.getMessage());
            response.sendRedirect(request.getContextPath() + "/index.jsp?googleError=init_failed");
        }
    }
}
