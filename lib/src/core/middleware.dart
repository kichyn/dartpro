import 'dart:async';
import 'context.dart';

typedef NextFunction = Future<void> Function();
typedef Middleware = Future<void> Function(Context context, NextFunction next);

class MiddlewareStack {
  final List<Middleware> _middlewares = [];

  void use(Middleware middleware) {
    _middlewares.add(middleware);
  }

  Future<void> execute(Context context) async {
    await _executeMiddleware(context, 0);
  }

  Future<void> _executeMiddleware(Context context, int index) async {
    if (index >= _middlewares.length) {
      return;
    }

    final middleware = _middlewares[index];
    await middleware(context, () => _executeMiddleware(context, index + 1));
  }
}

// Common middleware functions
class CommonMiddleware {
  static Middleware cors({
    List<String> origins = const ['*'],
    List<String> methods = const ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    List<String> allowedHeaders = const ['Content-Type', 'Authorization'],
    bool credentials = false,
  }) {
    return (Context context, NextFunction next) async {
      final origin = context.request.header('origin');
      
      if (origins.contains('*') || (origin != null && origins.contains(origin))) {
        context.response.header('access-control-allow-origin', origin ?? '*');
      }
      
      context.response.headers({
        'access-control-allow-methods': methods.join(', '),
        'access-control-allow-headers': allowedHeaders.join(', '),
      });
      
      if (credentials) {
        context.response.header('access-control-allow-credentials', 'true');
      }
      
      if (context.request.method == 'OPTIONS') {
        context.response.status(200);
        await context.response.send('');
        return;
      }
      
      await next();
    };
  }

  static Middleware jsonParser({int maxSize = 1024 * 1024}) {
    return (Context context, NextFunction next) async {
      if (context.request.isJson) {
        final contentLength = context.request.contentLength;
        if (contentLength != null && contentLength > maxSize) {
          context.response.status(413).json({'error': 'Payload too large'});
          return;
        }
        
        try {
          // Pre-parse JSON and store in context
          final jsonData = await context.request.json();
          context.locals['jsonBody'] = jsonData;
        } catch (e) {
          context.response.status(400).json({'error': 'Invalid JSON'});
          return;
        }
      }
      
      await next();
    };
  }

  static Middleware logging() {
    return (Context context, NextFunction next) async {
      final stopwatch = Stopwatch()..start();
      final method = context.request.method;
      final path = context.request.uri.path;
      
      print('${DateTime.now()}: ${method} ${path}');
      
      try {
        await next();
        stopwatch.stop();
        print('${DateTime.now()}: ${method} ${path} - ${context.response.statusCode} (${stopwatch.elapsedMilliseconds}ms)');
      } catch (error) {
        stopwatch.stop();
        print('${DateTime.now()}: ${method} ${path} - Error: ${error} (${stopwatch.elapsedMilliseconds}ms)');
        rethrow;
      }
    };
  }

  static Middleware errorHandler() {
    return (Context context, NextFunction next) async {
      try {
        await next();
      } catch (error, stackTrace) {
        print('Unhandled error: $error\n$stackTrace');
        
        if (context.response.statusCode == 200) {
          context.response.status(500);
        }
        
        context.response.json({
          'error': 'Internal Server Error',
          'message': error.toString(),
        });
      }
    };
  }
}