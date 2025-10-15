import 'dart:async';

import 'context.dart';
import 'middleware.dart';

typedef Handler = Future<void> Function(Context context);
typedef RoutePattern = bool Function(String path);

class Route {
  final String method;
  final String path;
  final Handler handler;
  final List<Middleware> middlewares;
  late final RoutePattern _pattern;
  late final List<String> _paramNames;

  Route(this.method, this.path, this.handler, [this.middlewares = const []]) {
    _compilePattern();
  }

  void _compilePattern() {
    _paramNames = [];

    // Convert route pattern to regex
    String pattern = path;

    // Handle parameters like :id, :userId
    final paramRegex = RegExp(r':([a-zA-Z_][a-zA-Z0-9_]*)');
    pattern = pattern.replaceAllMapped(paramRegex, (match) {
      _paramNames.add(match.group(1)!);
      return r'([^/]+)';
    });

    // Handle wildcards
    pattern = pattern.replaceAll('*', r'(.*)');

    // Exact match
    pattern = '^$pattern\$';

    final regex = RegExp(pattern);
    _pattern = (String testPath) => regex.hasMatch(testPath);
  }

  Map<String, String>? extractParams(String path) {
    final regex = RegExp(_getRegexPattern());
    final match = regex.firstMatch(path);

    if (match == null) return null;

    final params = <String, String>{};
    for (int i = 0; i < _paramNames.length; i++) {
      params[_paramNames[i]] = Uri.decodeComponent(match.group(i + 1)!);
    }

    return params;
  }

  String _getRegexPattern() {
    String pattern = path;
    pattern = pattern.replaceAllMapped(
        RegExp(r':([a-zA-Z_][a-zA-Z0-9_]*)'), (match) => r'([^/]+)');
    pattern = pattern.replaceAll('*', r'(.*)');
    return '^$pattern\$';
  }

  bool matches(String method, String path) {
    return this.method.toUpperCase() == method.toUpperCase() && _pattern(path);
  }
}

class Router {
  final List<Route> _routes = [];

  void get(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('GET', path, handler, middlewares));
  }

  void post(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('POST', path, handler, middlewares));
  }

  void put(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('PUT', path, handler, middlewares));
  }

  void delete(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('DELETE', path, handler, middlewares));
  }

  void patch(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('PATCH', path, handler, middlewares));
  }

  void head(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('HEAD', path, handler, middlewares));
  }

  void options(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    _routes.add(Route('OPTIONS', path, handler, middlewares));
  }

  void all(String path, Handler handler,
      [List<Middleware> middlewares = const []]) {
    final methods = [
      'GET',
      'POST',
      'PUT',
      'DELETE',
      'PATCH',
      'HEAD',
      'OPTIONS'
    ];
    for (final method in methods) {
      _routes.add(Route(method, path, handler, middlewares));
    }
  }

  // Middleware support methods
  void use(String path, Middleware middleware) {
    // Add middleware to existing routes that match the path pattern
    for (final route in _routes) {
      if (_matchesPathPattern(route.path, path)) {
        route.middlewares.add(middleware);
      }
    }
  }

  bool _matchesPathPattern(String routePath, String middlewarePath) {
    // Simple pattern matching - could be enhanced
    if (middlewarePath == '*') return true;
    if (middlewarePath.endsWith('*')) {
      final prefix = middlewarePath.substring(0, middlewarePath.length - 1);
      return routePath.startsWith(prefix);
    }
    return routePath == middlewarePath;
  }

  Future<bool> route(Context context) async {
    final method = context.request.method;
    final path = context.request.uri.path;

    for (final route in _routes) {
      if (route.matches(method, path)) {
        // Extract route parameters
        final params = route.extractParams(path);
        if (params != null) {
          context.params.addAll(params);
        }

        // Execute route-specific middlewares
        await _executeRouteMiddlewares(
            context, route.middlewares, 0, route.handler);
        return true;
      }
    }

    return false;
  }

  Future<void> _executeRouteMiddlewares(Context context,
      List<Middleware> middlewares, int index, Handler finalHandler) async {
    if (index >= middlewares.length) {
      await finalHandler(context);
      return;
    }

    final middleware = middlewares[index];
    await middleware(
        context,
        () => _executeRouteMiddlewares(
            context, middlewares, index + 1, finalHandler));
  }

  List<Map<String, dynamic>> getRoutes() {
    return _routes
        .map((route) => {
              'method': route.method,
              'path': route.path,
              'params': route._paramNames,
            })
        .toList();
  }
}
