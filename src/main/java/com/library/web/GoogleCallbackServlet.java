package com.library.web;

import com.library.auth.AuthService;
import com.library.auth.GoogleAuthConfig;
import com.library.auth.GoogleOAuthService;
import org.bson.Document;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;

/**
 * Handles the OAuth 2.0 authorization code callback from Google.
 * Validates state token, exchanges code for access token via backchannel POST,
 * verifies Google identity claims, updates/creates MongoDB user, and sets up session.
 */
@WebServlet("/oauth2callback")
public class GoogleCallbackServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String ctx = request.getContextPath();

        // 1. Handle error response from Google (e.g., user cancelled)
        String googleErrorParam = request.getParameter("error");
        if (googleErrorParam != null && !googleErrorParam.isEmpty()) {
            if ("access_denied".equalsIgnoreCase(googleErrorParam)) {
                response.sendRedirect(ctx + "/index.jsp?googleError=cancelled");
            } else {
                response.sendRedirect(ctx + "/index.jsp?googleError=auth_failed");
            }
            return;
        }

        String code = request.getParameter("code");
        String state = request.getParameter("state");

        HttpSession session = request.getSession(false);
        String savedState = session != null ? (String) session.getAttribute("oauth2_state") : null;
        if (session != null) {
            session.removeAttribute("oauth2_state");
        }

        // 2. Validate CSRF state token
        if (state == null || savedState == null || !state.equals(savedState)) {
            System.err.println("CSRF state token mismatch in Google Callback.");
            response.sendRedirect(ctx + "/index.jsp?googleError=invalid_state");
            return;
        }

        if (code == null || code.trim().isEmpty()) {
            response.sendRedirect(ctx + "/index.jsp?googleError=auth_failed");
            return;
        }

        try {
            String clientId = GoogleAuthConfig.getClientId(getServletContext());
            String clientSecret = GoogleAuthConfig.getClientSecret(getServletContext());
            String redirectUri = GoogleAuthConfig.getRedirectUri(getServletContext(), request);

            // 3. Exchange authorization code for token backchannel
            Document tokenResponse = GoogleOAuthService.exchangeCodeForToken(code, clientId, clientSecret, redirectUri);
            String accessToken = tokenResponse.getString("access_token");

            if (accessToken == null || accessToken.trim().isEmpty()) {
                System.err.println("Failed to obtain access token from Google response.");
                response.sendRedirect(ctx + "/index.jsp?googleError=auth_failed");
                return;
            }

            // 4. Retrieve verified user claims from Google UserInfo endpoint
            Document googleUserInfo = GoogleOAuthService.getUserInfo(accessToken);

            // 5. Authenticate user, find/link/create in MongoDB, and create session
            AuthService.AuthResult result = AuthService.processGoogleLogin(googleUserInfo, request);

            if (result.getStatus() == AuthService.AuthResultStatus.SUCCESS) {
                response.sendRedirect(ctx + "/dashboard.jsp");
            } else if (result.getStatus() == AuthService.AuthResultStatus.DEACTIVATED) {
                response.sendRedirect(ctx + "/index.jsp?googleError=deactivated");
            } else {
                response.sendRedirect(ctx + "/index.jsp?googleError=auth_failed");
            }

        } catch (Exception e) {
            System.err.println("Error processing Google OAuth callback: " + e.getMessage());
            e.printStackTrace();
            response.sendRedirect(ctx + "/index.jsp?googleError=error");
        }
    }
}
