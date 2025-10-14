import 'dart:convert';

import 'request.dart';
import 'response.dart';
import '../database/database.dart';
import '../cache/cache.dart';

class Context {
  final AppRequest request;
  final AppResponse response;
  final Map<String, String> params = {};
  final Map<String, dynamic> locals = {};
  
  DatabaseManager? database;
  CacheManager? cache;

  Context(this.request, this.response);

  String? param(String name) => params[name];

  T? local<T>(String key) => locals[key] as T?;

  void setLocal<T>(String key, T value) {
    locals[key] = value;
  }

  Future<Map<String, dynamic>> json() async {
    return await request.json();
  }

  Map<String, String> get query => request.query;
  Map<String, String> get headers => request.headers;
  String get method => request.method;
  Uri get uri => request.uri;
  String get path => request.uri.path;

  // Helper methods for common responses
  void ok([dynamic data]) {
    if (data != null) {
      response.json(data);
    } else {
      response.status(200).send('OK');
    }
  }

  void created([dynamic data]) {
    response.status(201);
    if (data != null) {
      response.json(data);
    } else {
      response.send('Created');
    }
  }

  void noContent() {
    response.status(204).send('');
  }

  void badRequest([dynamic message]) {
    response.status(400);
    if (message is Map<String, List<String>>) {
      response.json({'errors': message});
    } else if (message is String) {
      response.json({
        'error': 'Bad Request',
        'message': message
      });
    } else {
      response.json({
        'error': 'Bad Request',
        'message': 'The request was malformed'
      });
    }
  }

  void unauthorized([String? message]) {
    response.status(401).json({
      'error': 'Unauthorized',
      'message': message ?? 'Authentication required'
    });
  }

  void forbidden([String? message]) {
    response.status(403).json({
      'error': 'Forbidden',
      'message': message ?? 'Access denied'
    });
  }

  void notFound([String? message]) {
    response.status(404).json({
      'error': 'Not Found',
      'message': message ?? 'Resource not found'
    });
  }

  void conflict([String? message]) {
    response.status(409).json({
      'error': 'Conflict',
      'message': message ?? 'Resource conflict'
    });
  }

  void internalServerError([String? message]) {
    response.status(500).json({
      'error': 'Internal Server Error',
      'message': message ?? 'An unexpected error occurred'
    });
  }
}