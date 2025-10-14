import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class JWTManager {
  final String secretKey;
  final Duration defaultExpiry;
  final String algorithm;

  JWTManager({
    required this.secretKey,
    this.defaultExpiry = const Duration(hours: 24),
    this.algorithm = 'HS256',
  });

  String generateToken(Map<String, dynamic> payload, {Duration? expiry}) {
    final header = {
      'alg': algorithm,
      'typ': 'JWT',
    };

    final now = DateTime.now();
    final exp = now.add(expiry ?? defaultExpiry);

    final enhancedPayload = {
      ...payload,
      'iat': now.millisecondsSinceEpoch ~/ 1000,
      'exp': exp.millisecondsSinceEpoch ~/ 1000,
    };

    final encodedHeader = _base64UrlEncode(jsonEncode(header));
    final encodedPayload = _base64UrlEncode(jsonEncode(enhancedPayload));
    final signature = _sign('$encodedHeader.$encodedPayload');

    return '$encodedHeader.$encodedPayload.$signature';
  }

  Map<String, dynamic>? verifyToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final header = jsonDecode(_base64UrlDecode(parts[0]));
      final payload = jsonDecode(_base64UrlDecode(parts[1]));
      final signature = parts[2];

      // Verify algorithm
      if (header['alg'] != algorithm) return null;

      // Verify signature
      final expectedSignature = _sign('${parts[0]}.${parts[1]}');
      if (signature != expectedSignature) return null;

      // Check expiry
      final exp = payload['exp'] as int?;
      if (exp != null) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        if (DateTime.now().isAfter(expiry)) return null;
      }

      return payload;
    } catch (e) {
      return null;
    }
  }

  String refreshToken(String token, {Duration? newExpiry}) {
    final payload = verifyToken(token);
    if (payload == null) {
      throw JWTException('Invalid token for refresh');
    }

    // Remove old timing fields
    payload.remove('iat');
    payload.remove('exp');

    return generateToken(payload, expiry: newExpiry);
  }

  Map<String, dynamic>? decodeWithoutVerification(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      return jsonDecode(_base64UrlDecode(parts[1]));
    } catch (e) {
      return null;
    }
  }

  String _sign(String data) {
    final key = utf8.encode(secretKey);
    final bytes = utf8.encode(data);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(bytes);
    return _base64UrlEncode(digest.bytes);
  }

  String _base64UrlEncode(dynamic input) {
    List<int> bytes;
    if (input is String) {
      bytes = utf8.encode(input);
    } else if (input is List<int>) {
      bytes = input;
    } else {
      throw ArgumentError('Input must be String or List<int>');
    }

    return base64Url.encode(bytes).replaceAll('=', '');
  }

  String _base64UrlDecode(String input) {
    // Add padding if necessary
    String padded = input;
    while (padded.length % 4 != 0) {
      padded += '=';
    }

    final bytes = base64Url.decode(padded);
    return utf8.decode(bytes);
  }
}

class JWTException implements Exception {
  final String message;
  JWTException(this.message);
  
  @override
  String toString() => 'JWTException: $message';
}