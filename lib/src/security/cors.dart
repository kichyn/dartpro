import '../core/middleware.dart';
import '../core/context.dart';

class CORSHandler {
  final List<String> allowedOrigins;
  final List<String> allowedMethods;
  final List<String> allowedHeaders;
  final List<String> exposedHeaders;
  final bool allowCredentials;
  final Duration maxAge;

  CORSHandler({
    this.allowedOrigins = const ['*'],
    this.allowedMethods = const [
      'GET',
      'POST',
      'PUT',
      'DELETE',
      'PATCH',
      'OPTIONS'
    ],
    this.allowedHeaders = const [
      'Content-Type',
      'Authorization',
      'X-Requested-With'
    ],
    this.exposedHeaders = const [],
    this.allowCredentials = false,
    this.maxAge = const Duration(hours: 24),
  });

  Middleware middleware() {
    return (Context context, NextFunction next) async {
      final origin = context.request.header('origin');
      final method = context.request.method;

      // Check if origin is allowed
      if (origin != null && _isOriginAllowed(origin)) {
        context.response.header('access-control-allow-origin', origin);
      } else if (allowedOrigins.contains('*')) {
        context.response.header('access-control-allow-origin', '*');
      }

      // Set CORS headers
      context.response.headers({
        'access-control-allow-methods': allowedMethods.join(', '),
        'access-control-allow-headers': allowedHeaders.join(', '),
        'access-control-max-age': maxAge.inSeconds.toString(),
      });

      if (exposedHeaders.isNotEmpty) {
        context.response
            .header('access-control-expose-headers', exposedHeaders.join(', '));
      }

      if (allowCredentials) {
        context.response.header('access-control-allow-credentials', 'true');
      }

      // Handle preflight request
      if (method == 'OPTIONS') {
        context.response.status(204);
        await context.response.send('');
        return;
      }

      await next();
    };
  }

  bool _isOriginAllowed(String origin) {
    if (allowedOrigins.contains('*')) return true;

    for (final allowedOrigin in allowedOrigins) {
      if (allowedOrigin == origin) return true;

      // Support wildcard subdomains like *.example.com
      if (allowedOrigin.startsWith('*.')) {
        final domain = allowedOrigin.substring(2);
        if (origin.endsWith('.$domain') || origin == domain) {
          return true;
        }
      }
    }

    return false;
  }
}
