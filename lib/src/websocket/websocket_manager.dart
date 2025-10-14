import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'websocket_handler.dart';
import '../security/security.dart';

class WebSocketManager {
  final Map<String, WebSocketHandler> _handlers = {};
  final Map<String, WebSocketConnection> _connections = {};

  void addHandler(String path, WebSocketHandler handler) {
    _handlers[path] = handler;
  }

  Future<void> handleUpgrade(HttpRequest request) async {
    try {
      final path = request.uri.path;
      final handler = _handlers[path];
      
      if (handler == null) {
        request.response.statusCode = 404;
        request.response.write('WebSocket handler not found');
        await request.response.close();
        return;
      }

      final webSocket = await WebSocketTransformer.upgrade(request);
      final connectionId = SecureRandom.generateUUID();
      final connection = WebSocketConnection(webSocket, connectionId);
      
      _connections[connectionId] = connection;
      
      // Handle connection
      await handler.onConnect(connection);
      
      // Listen for messages
      webSocket.listen(
        (message) async {
          try {
            await handler.onMessage(connection, message);
          } catch (e) {
            print('WebSocket message error: $e');
            connection.sendError('Message processing failed');
          }
        },
        onDone: () async {
          _connections.remove(connectionId);
          await handler.onDisconnect(connection);
        },
        onError: (error) async {
          print('WebSocket error: $error');
          _connections.remove(connectionId);
          await handler.onDisconnect(connection);
        },
      );
    } catch (e) {
      print('WebSocket upgrade error: $e');
      request.response.statusCode = 500;
      request.response.write('WebSocket upgrade failed');
      await request.response.close();
    }
  }

  void broadcast(dynamic message, {String? exceptConnectionId}) {
    final messageStr = message is String ? message : jsonEncode(message);
    
    for (final connection in _connections.values) {
      if (connection.id != exceptConnectionId && connection.isOpen) {
        connection.send(messageStr);
      }
    }
  }

  void sendToConnection(String connectionId, dynamic message) {
    final connection = _connections[connectionId];
    if (connection != null && connection.isOpen) {
      connection.send(message);
    }
  }

  List<WebSocketConnection> get connections => _connections.values.toList();
  int get connectionCount => _connections.length;

  Future<void> close() async {
    for (final connection in _connections.values) {
      connection.close();
    }
    _connections.clear();
  }
}