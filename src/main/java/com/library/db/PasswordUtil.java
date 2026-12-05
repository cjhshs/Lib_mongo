package com.library.db;

import org.mindrot.jbcrypt.BCrypt;

public class PasswordUtil {

    public static boolean isHashed(String stored) {
        return stored != null && (stored.startsWith("$2a$") || stored.startsWith("$2b$") || stored.startsWith("$2y$"));
    }

    public static String hash(String raw) {
        return BCrypt.hashpw(raw, BCrypt.gensalt());
    }

    public static boolean verify(String raw, String stored) {
        if (stored == null || raw == null) {
            return false;
        }
        if (isHashed(stored)) {
            return BCrypt.checkpw(raw, stored);
        }
        return stored.equals(raw);
    }
}
