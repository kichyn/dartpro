import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

import '../core/middleware.dart';
import '../core/context.dart';
import 'csrf.dart';
import 'cors.dart';
import 'rate_limiter.dart';

class SecurityManager {
  final CSRFProtection _csrf = CSRFProtection();
  final CORSHandler _cors = CORSHandler();
  final RateLimiter _rateLimiter = RateLimiter();

  Middleware get securityHeaders => _securityHeaders;
  Middleware get corsHandler => _cors.middleware();
  Middleware get csrfProtection => _csrf.middleware();
  Middleware get rateLimiter => _rateLimiter.middleware();

  Future<void> _securityHeaders(Context context, NextFunction next) async {
    // Security headers
    context.response.headers({
      'X-Content-Type-Options': 'nosniff',
      'X-Frame-Options': 'DENY',
      'X-XSS-Protection': '1; mode=block',
      'Strict-Transport-Security': 'max-age=31536000; includeSubDomains',
      'Referrer-Policy': 'strict-origin-when-cross-origin',
      'Content-Security-Policy': _getDefaultCSP(),
      'Permissions-Policy': 'geolocation=(), microphone=(), camera=()',
    });

    await next();
  }

  String _getDefaultCSP() {
    return [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline' 'unsafe-eval'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data: https:",
      "connect-src 'self'",
      "font-src 'self'",
      "object-src 'none'",
      "media-src 'self'",
      "frame-src 'none'"
    ].join('; ');
  }
}

class InputSanitizer {
  static String sanitizeHtml(String input) {
    // Basic HTML sanitization - remove dangerous tags and attributes
    String sanitized = input
        .replaceAll(
            RegExp(r'<script[^>]*>.*?</script>',
                caseSensitive: false, multiLine: true),
            '')
        .replaceAll(
            RegExp(r'<iframe[^>]*>.*?</iframe>',
                caseSensitive: false, multiLine: true),
            '')
        .replaceAll(
            RegExp(r'<object[^>]*>.*?</object>',
                caseSensitive: false, multiLine: true),
            '')
        .replaceAll(
            RegExp(r'<embed[^>]*>.*?</embed>',
                caseSensitive: false, multiLine: true),
            '')
        .replaceAll(RegExp(r'on\w+\s*=\s*"[^"]*"', caseSensitive: false), '')
        .replaceAll(RegExp(r"on\w+\s*=\s*'[^']*'", caseSensitive: false), '')
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '');

    return sanitized;
  }

  static String sanitizeSQL(String input) {
    // Basic SQL injection prevention - escape single quotes
    return input.replaceAll("'", "''");
  }

  static String sanitizeFilename(String filename) {
    // Remove dangerous characters from filenames
    return filename
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '')
        .replaceAll(RegExp(r'\.\.+'), '.')
        .trim();
  }

  static Map<String, dynamic> sanitizeJson(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    for (final entry in data.entries) {
      if (entry.value is String) {
        sanitized[entry.key] = sanitizeHtml(entry.value);
      } else if (entry.value is Map<String, dynamic>) {
        sanitized[entry.key] = sanitizeJson(entry.value);
      } else if (entry.value is List) {
        sanitized[entry.key] = _sanitizeList(entry.value);
      } else {
        sanitized[entry.key] = entry.value;
      }
    }

    return sanitized;
  }

  static List<dynamic> _sanitizeList(List<dynamic> list) {
    return list.map((item) {
      if (item is String) {
        return sanitizeHtml(item);
      } else if (item is Map<String, dynamic>) {
        return sanitizeJson(item);
      } else if (item is List) {
        return _sanitizeList(item);
      } else {
        return item;
      }
    }).toList();
  }
}

class SecureRandom {
  static final Random _random = Random.secure();

  static String generateToken(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(length, (_) => chars[_random.nextInt(chars.length)])
        .join();
  }

  static String generateUUID() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // Version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // Variant bits

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  static List<int> generateBytes(int length) {
    return List<int>.generate(length, (_) => _random.nextInt(256));
  }
}

class PasswordHasher {
  static const int _defaultRounds = 12;

  static String hashPassword(String password, [int rounds = _defaultRounds]) {
    final salt = _generateSalt();
    return _hashWithSalt(password, salt, rounds);
  }

  static bool verifyPassword(String password, String hashedPassword) {
    try {
      final parts = hashedPassword.split('\$');
      if (parts.length != 4) return false;

      final rounds = int.parse(parts[1]);
      final salt = parts[2];
      final hash = parts[3];

      final computedHash = _hashWithSalt(password, salt, rounds);
      return computedHash == hashedPassword;
    } catch (e) {
      return false;
    }
  }

  static String _generateSalt() {
    final bytes = SecureRandom.generateBytes(16);
    return base64.encode(bytes).substring(0, 22);
  }

  static String _hashWithSalt(String password, String salt, int rounds) {
    String hash = password + salt;

    for (int i = 0; i < (1 << rounds); i++) {
      final bytes = utf8.encode(hash);
      final digest = sha256.convert(bytes);
      hash = digest.toString();
    }

    return '\$2b\$$rounds\$$salt\$$hash';
  }
}
