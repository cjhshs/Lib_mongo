package com.library.auth;

import org.bson.Document;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.math.BigInteger;

/**
 * Encapsulates Google OAuth 2.0 protocol interactions: authorization URL generation,
 * backchannel authorization code exchange, and profile verification.
 */
public class GoogleOAuthService {

    private static final String AUTH_ENDPOINT = "https://accounts.google.com/o/oauth2/v2/auth";
    private static final String TOKEN_ENDPOINT = "https://oauth2.googleapis.com/token";
    private static final String USERINFO_ENDPOINT = "https://www.googleapis.com/oauth2/v3/userinfo";
    private static final SecureRandom RANDOM = new SecureRandom();

    /**
     * Generates a cryptographically secure random state parameter for CSRF protection.
     */
    public static String generateStateToken() {
        return new BigInteger(130, RANDOM).toString(32);
    }

    /**
     * Constructs the Google OAuth 2.0 authorization URL.
     */
    public static String buildAuthorizationUrl(String clientId, String redirectUri, String stateToken) throws Exception {
        return AUTH_ENDPOINT + "?" +
                "client_id=" + URLEncoder.encode(clientId, "UTF-8") +
                "&redirect_uri=" + URLEncoder.encode(redirectUri, "UTF-8") +
                "&response_type=code" +
                "&scope=" + URLEncoder.encode("openid email profile", "UTF-8") +
                "&state=" + URLEncoder.encode(stateToken, "UTF-8") +
                "&prompt=select_account";
    }

    /**
     * Exchanges the authorization code for access and ID tokens via backchannel POST.
     */
    public static Document exchangeCodeForToken(String code, String clientId, String clientSecret, String redirectUri) throws Exception {
        String postBody = "code=" + URLEncoder.encode(code, "UTF-8") +
                "&client_id=" + URLEncoder.encode(clientId, "UTF-8") +
                "&client_secret=" + URLEncoder.encode(clientSecret, "UTF-8") +
                "&redirect_uri=" + URLEncoder.encode(redirectUri, "UTF-8") +
                "&grant_type=authorization_code";

        URL url = URI.create(TOKEN_ENDPOINT).toURL();
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
        conn.setRequestProperty("Accept", "application/json");
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);

        try (OutputStream os = conn.getOutputStream()) {
            os.write(postBody.getBytes(StandardCharsets.UTF_8));
        }

        int statusCode = conn.getResponseCode();
        InputStream is = (statusCode >= 200 && statusCode < 300) ? conn.getInputStream() : conn.getErrorStream();

        String responseStr = readStream(is);
        if (statusCode < 200 || statusCode >= 300) {
            throw new RuntimeException("Google token endpoint returned error (" + statusCode + "): " + responseStr);
        }

        return Document.parse(responseStr);
    }

    /**
     * Retrieves verified user details directly from Google's UserInfo API using the access token.
     */
    public static Document getUserInfo(String accessToken) throws Exception {
        URL url = URI.create(USERINFO_ENDPOINT).toURL();
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("GET");
        conn.setRequestProperty("Authorization", "Bearer " + accessToken);
        conn.setRequestProperty("Accept", "application/json");
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);

        int statusCode = conn.getResponseCode();
        InputStream is = (statusCode >= 200 && statusCode < 300) ? conn.getInputStream() : conn.getErrorStream();

        String responseStr = readStream(is);
        if (statusCode < 200 || statusCode >= 300) {
            throw new RuntimeException("Google UserInfo endpoint returned error (" + statusCode + "): " + responseStr);
        }

        return Document.parse(responseStr);
    }

    private static String readStream(InputStream is) throws Exception {
        if (is == null) {
            return "";
        }
        StringBuilder sb = new StringBuilder();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line);
            }
        }
        return sb.toString();
    }
}
