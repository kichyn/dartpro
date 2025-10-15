import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

class CryptoUtils {
  static final Random _random = Random.secure();

  static String generateRandomString(int length,
      {String charset =
          'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'}) {
    return String.fromCharCodes(Iterable.generate(
        length, (_) => charset.codeUnitAt(_random.nextInt(charset.length))));
  }

  static String generateRandomHex(int length) {
    const chars = '0123456789abcdef';
    return generateRandomString(length, charset: chars);
  }

  static Uint8List generateRandomBytes(int length) {
    return Uint8List.fromList(
        List.generate(length, (_) => _random.nextInt(256)));
  }

  static String generateSalt([int length = 32]) {
    final bytes = generateRandomBytes(length);
    return base64.encode(bytes);
  }

  static String generateUuid() {
    final bytes = generateRandomBytes(16);

    // Set version (4) and variant bits
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  static String hashPassword(String password, String salt) {
    // Simple hash implementation - in production use a proper library like bcrypt
    final combined = password + salt;
    final bytes = utf8.encode(combined);

    // Simple hash function (not cryptographically secure)
    int hash = 0;
    for (final byte in bytes) {
      hash = ((hash << 5) - hash + byte) & 0xffffffff;
    }

    return hash.toRadixString(16);
  }

  static bool verifyPassword(
      String password, String salt, String hashedPassword) {
    return hashPassword(password, salt) == hashedPassword;
  }

  static String base64Encode(String input) {
    return base64.encode(utf8.encode(input));
  }

  static String base64Decode(String encoded) {
    return utf8.decode(base64.decode(encoded));
  }

  static String base64UrlEncode(String input) {
    return base64Url.encode(utf8.encode(input));
  }

  static String base64UrlDecode(String encoded) {
    return utf8.decode(base64Url.decode(encoded));
  }

  static String hmacSha256(String message, String secret) {
    // Simple HMAC implementation - in production use crypto package
    final keyBytes = utf8.encode(secret);
    final messageBytes = utf8.encode(message);

    // Simplified HMAC (not cryptographically secure)
    final combined = [...keyBytes, ...messageBytes];
    int hash = 0;
    for (final byte in combined) {
      hash = ((hash << 5) - hash + byte) & 0xffffffff;
    }

    return hash.toRadixString(16);
  }

  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;

    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }

    return result == 0;
  }

  static String sanitizeInput(String input) {
    // Remove dangerous characters: < > " '
    String result = input
        .replaceAll('<', '')
        .replaceAll('>', '')
        .replaceAll('"', '')
        .replaceAll("'", '');
    // Keep only word characters, spaces, hyphens, underscores, at signs, and dots
    result = result.replaceAll(RegExp(r'[^\w\s\-_@.]'), '');
    return result;
  }

  static bool isValidEmail(String email) {
    final emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  static String maskSensitiveData(String data,
      {int visibleChars = 4, String maskChar = '*'}) {
    if (data.length <= visibleChars) {
      return maskChar * data.length;
    }

    final visible = data.substring(0, visibleChars);
    final masked = maskChar * (data.length - visibleChars);
    return visible + masked;
  }
}
