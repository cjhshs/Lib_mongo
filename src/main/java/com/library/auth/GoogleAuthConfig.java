package com.library.auth;

import javax.servlet.ServletContext;
import javax.servlet.http.HttpServletRequest;
import java.io.InputStream;
import java.util.Properties;

/**
 * Configuration manager for Google OAuth 2.0 settings.
 * Secret keys and client IDs are loaded safely from environment variables
 * or server-side properties files without exposing secrets to JSP or client JavaScript.
 */
public class GoogleAuthConfig {

    private static String clientId;
    private static String clientSecret;
    private static String redirectUri;
    private static boolean initialized = false;

    public static synchronized void init(ServletContext context) {
        if (initialized) {
            return;
        }

        // 1. Try Environment Variables
        clientId = System.getenv("GOOGLE_CLIENT_ID");
        clientSecret = System.getenv("GOOGLE_CLIENT_SECRET");
        redirectUri = System.getenv("GOOGLE_REDIRECT_URI");

        // 2. Fall back to WEB-INF/google-oauth.properties
        // Also load the redirect URI when the env var is missing, so GOOGLE_REDIRECT_URI
        // is always honored (e.g. behind an ngrok https tunnel) instead of deriving
        // an http:// URL from the request URI.
        if (isNullOrEmpty(clientId) || isNullOrEmpty(clientSecret) || isNullOrEmpty(redirectUri)) {
            Properties props = new Properties();
            if (context != null) {
                try (InputStream is = context.getResourceAsStream("/WEB-INF/google-oauth.properties")) {
                    if (is != null) {
                        props.load(is);
                    }
                } catch (Exception ignored) {
                }
            }

            // 3. Fall back to classpath google-oauth.properties if not in WEB-INF
            if (props.isEmpty()) {
                try (InputStream is = GoogleAuthConfig.class.getClassLoader().getResourceAsStream("google-oauth.properties")) {
                    if (is != null) {
                        props.load(is);
                    }
                } catch (Exception ignored) {
                }
            }

            if (isNullOrEmpty(clientId)) {
                clientId = props.getProperty("GOOGLE_CLIENT_ID");
            }
            if (isNullOrEmpty(clientSecret)) {
                clientSecret = props.getProperty("GOOGLE_CLIENT_SECRET");
            }
            if (isNullOrEmpty(redirectUri)) {
                redirectUri = props.getProperty("GOOGLE_REDIRECT_URI");
            }
        }

        initialized = true;
    }

    public static String getClientId(ServletContext context) {
        if (!initialized) {
            init(context);
        }
        return clientId != null ? clientId.trim() : "";
    }

    public static String getClientSecret(ServletContext context) {
        if (!initialized) {
            init(context);
        }
        return clientSecret != null ? clientSecret.trim() : "";
    }

    public static String getRedirectUri(ServletContext context, HttpServletRequest request) {
        if (!initialized) {
            init(context);
        }
        if (redirectUri != null && !redirectUri.trim().isEmpty() && !redirectUri.contains("your-google")) {
            return redirectUri.trim();
        }

        // Dynamically build localhost callback URI if not explicitly configured
        if (request != null) {
            String scheme = request.getScheme();
            String serverName = request.getServerName();
            int serverPort = request.getServerPort();
            String contextPath = request.getContextPath();

            StringBuilder sb = new StringBuilder();
            sb.append(scheme).append("://").append(serverName);
            if (("http".equals(scheme) && serverPort != 80) || ("https".equals(scheme) && serverPort != 443)) {
                sb.append(":").append(serverPort);
            }
            sb.append(contextPath).append("/oauth2callback");
            return sb.toString();
        }

        return "http://localhost:8080/Library/oauth2callback";
    }

    public static boolean isConfigured(ServletContext context) {
        String id = getClientId(context);
        String secret = getClientSecret(context);
        return !isNullOrEmpty(id) && !isNullOrEmpty(secret)
                && !id.contains("your-google-client-id")
                && !secret.contains("your-google-client-secret");
    }

    private static boolean isNullOrEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }
}
