import 'dart:math';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../core/middleware.dart';
import '../core/context.dart';

class CSRFProtection {
  final String _secret;
  final String tokenHeader;
  final String tokenParam;
  final List<String> safeMethods;

  CSRFProtection({
    String? secret,
    this.tokenHeader = 'x-csrf-token',
    this.tokenParam = '_token',
    this.safeMethods = const ['GET', 'HEAD', 'OPTIONS'],
  }) : _secret = secret ?? _generateSecret();

  static String _generateSecret() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64.encode(bytes);
  }

  String generateToken() {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    
    final data = '${base64.encode(salt)}:$timestamp';
    final signature = _sign(data);
    
    return '${base64.encode(utf8.encode(data))}.$signature';
  }

  bool verifyToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 2) return false;

      final data = utf8.decode(base64.decode(parts[0]));
      final signature = parts[1];
      
      // Verify signature
      if (_sign(data) != signature) return false;

      // Parse data
      final dataParts = data.split(':');
      if (dataParts.length != 2) return false;

      final timestamp = int.parse(dataParts[1]);
      final tokenAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      
      // Token expires after 1 hour
      return tokenAge < 3600000;
    } catch (e) {
      return false;
    }
  }

  String _sign(String data) {
    final key = utf8.encode(_secret);
    final bytes = utf8.encode(data);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(bytes);
    return digest.toString();
  }

  Middleware middleware() {
    return (Context context, NextFunction next) async {
      final method = context.request.method;
      
      // Skip CSRF check for safe methods
      if (safeMethods.contains(method)) {
        return await next();
      }

      // Get token from header or form data
      String? token = context.request.header(tokenHeader);
      
      if (token == null && context.request.isFormData) {
        try {
          final formData = await context.request.formData();
          token = formData[tokenParam];
        } catch (e) {
          // Ignore form data parsing errors
        }
      }

      if (token == null || !verifyToken(token)) {
        context.response.status(403).json({
          'error': 'CSRF token missing or invalid',
        });
        return;
      }

      await next();
    };
  }
}