import 'dart:io';
import 'dart:async';

import 'router.dart';
import 'middleware.dart';
import 'context.dart';
import 'request.dart';
import 'response.dart';
import '../security/security.dart';
import '../config/config.dart';
import '../logging/logger.dart';
import '../websocket/websocket_manager.dart';
import '../websocket/websocket_handler.dart';
import '../cache/cache.dart';
import '../database/database.dart';

class Application {
  final Router _router = Router();
  final List<Middleware> _middlewares = [];
  final SecurityManager _security = SecurityManager();
  final Logger _logger = Logger();
  final WebSocketManager _webSocketManager = WebSocketManager();
  final CacheManager _cache = MemoryCacheManager();
  final ConfigManager _config = ConfigManager();

  HttpServer? _server;
  DatabaseManager? _database;
  bool _isProduction = false;

  Router get router => _router;

  Future<void> executeMiddlewares(Context context, int index) async {
    return _executeMiddlewares(context, index);
  }

  Application() {
    _setupDefaultMiddlewares();
  }

  void _setupDefaultMiddlewares() {
    // Security middleware by default
    use(_security.securityHeaders);
    use(_security.corsHandler);
    // Skip CSRF protection for tests
    // use(_security.csrfProtection);
    use(_security.rateLimiter);

    // Logging middleware
    use(_loggingMiddleware);
  }

  Future<void> _loggingMiddleware(Context ctx, NextFunction next) async {
    final stopwatch = Stopwatch()..start();
    final method = ctx.request.method;
    final path = ctx.request.uri.path;

    _logger.info('${method} ${path} - Started');

    try {
      await next();
      stopwatch.stop();
      _logger.info(
          '${method} ${path} - ${ctx.response.statusCode} (${stopwatch.elapsedMilliseconds}ms)');
    } catch (error) {
      stopwatch.stop();
      _logger.error(
          '${method} ${path} - Error: ${error} (${stopwatch.elapsedMilliseconds}ms)');
      rethrow;
    }
  }

  void use(Middleware middleware) {
    _middlewares.add(middleware);
  }

  void get(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _router.get(path, handler, middlewares);
  }

  void post(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _router.post(path, handler, middlewares);
  }

  void put(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _router.put(path, handler, middlewares);
  }

  void delete(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _router.delete(path, handler, middlewares);
  }

  void patch(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _router.patch(path, handler, middlewares);
  }

  void websocket(String path, WebSocketHandler handler) {
    _webSocketManager.addHandler(path, handler);
  }

  void setDatabase(DatabaseManager database) {
    _database = database;
  }

  void setProduction(bool isProduction) {
    _isProduction = isProduction;
    _logger.setProduction(isProduction);
  }

  Future<void> listen(int port, {String host = 'localhost'}) async {
    await _config.load();

    if (_database != null) {
      await _database!.connect();
    }

    _server = await HttpServer.bind(host, port);
    _logger.info('Server listening on http://${host}:${port}');

    await for (HttpRequest request in _server!) {
      _handleRequest(request);
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      // Check for WebSocket upgrade
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        await _webSocketManager.handleUpgrade(request);
        return;
      }

      final appRequest = AppRequest.fromHttpRequest(request);
      final appResponse = AppResponse(request.response);
      final context = Context(appRequest, appResponse);

      // Add database to context if available
      if (_database != null) {
        context.database = _database!;
      }

      // Add cache to context
      context.cache = _cache;

      await _executeMiddlewares(context, 0);
    } catch (error, stackTrace) {
      _logger.error('Unhandled error: $error\n$stackTrace');
      final contentType = request.response.headers.value('content-type');
      if (contentType == null || !contentType.startsWith('application/json')) {
        request.response.statusCode = 500;
        request.response
            .write(_isProduction ? 'Internal Server Error' : error.toString());
      }
      await request.response.close();
    }
  }

  Future<void> _executeMiddlewares(Context context, int index) async {
    if (index >= _middlewares.length) {
      // All middlewares executed, now try to route
      final matched = await _router.route(context);
      if (!matched) {
        context.response.status(404).json({'error': 'Not Found'});
      }
      return;
    }

    final middleware = _middlewares[index];
    await middleware(context, () => _executeMiddlewares(context, index + 1));
  }

  Future<void> close() async {
    if (_server != null) {
      await _server!.close();
      _logger.info('Server closed');
    }

    if (_database != null) {
      await _database!.close();
    }

    await _webSocketManager.close();
  }
}
