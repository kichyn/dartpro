import 'dart:io';
import 'dart:convert';
import 'dart:async';

abstract class WebSocketHandler {
  Future<void> onConnect(WebSocketConnection connection);
  Future<void> onMessage(WebSocketConnection connection, dynamic message);
  Future<void> onDisconnect(WebSocketConnection connection);
}

class WebSocketConnection {
  final WebSocket _webSocket;
  final String id;
  final Map<String, dynamic> metadata = {};
  
  WebSocketConnection(this._webSocket, this.id);

  void send(dynamic message) {
    if (_webSocket.readyState == WebSocket.open) {
      if (message is String) {
        _webSocket.add(message);
      } else {
        _webSocket.add(jsonEncode(message));
      }
    }
  }

  void sendJson(Map<String, dynamic> data) {
    send(jsonEncode(data));
  }

  void sendError(String message, {String? code}) {
    sendJson({
      'type': 'error',
      'message': message,
      'code': code,
    });
  }

  void close([int? code, String? reason]) {
    _webSocket.close(code, reason);
  }

  bool get isOpen => _webSocket.readyState == WebSocket.open;
  
  Stream get stream => _webSocket;
}

class Room {
  final String name;
  final Map<String, WebSocketConnection> _connections = {};
  final Map<String, dynamic> metadata = {};

  Room(this.name);

  void addConnection(WebSocketConnection connection) {
    _connections[connection.id] = connection;
  }

  void removeConnection(String connectionId) {
    _connections.remove(connectionId);
  }

  void broadcast(dynamic message, {String? exceptConnectionId}) {
    final messageStr = message is String ? message : jsonEncode(message);
    
    for (final connection in _connections.values) {
      if (connection.id != exceptConnectionId && connection.isOpen) {
        connection.send(messageStr);
      }
    }
  }

  void broadcastToUser(String connectionId, dynamic message) {
    final connection = _connections[connectionId];
    if (connection != null && connection.isOpen) {
      connection.send(message);
    }
  }

  List<WebSocketConnection> get connections => _connections.values.toList();
  int get connectionCount => _connections.length;
  bool get isEmpty => _connections.isEmpty;
}

class BaseWebSocketHandler extends WebSocketHandler {
  final Map<String, Room> _rooms = {};

  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    print('WebSocket connected: ${connection.id}');
  }

  @override
  Future<void> onMessage(WebSocketConnection connection, dynamic message) async {
    try {
      final data = message is String ? jsonDecode(message) : message;
      
      if (data is Map<String, dynamic>) {
        await handleMessage(connection, data);
      }
    } catch (e) {
      connection.sendError('Invalid message format');
    }
  }

  @override
  Future<void> onDisconnect(WebSocketConnection connection) async {
    // Remove connection from all rooms
    for (final room in _rooms.values) {
      room.removeConnection(connection.id);
    }
    
    // Clean up empty rooms
    _rooms.removeWhere((name, room) => room.isEmpty);
    
    print('WebSocket disconnected: ${connection.id}');
  }

  Future<void> handleMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
    final type = data['type'] as String?;
    
    switch (type) {
      case 'join_room':
        final roomName = data['room'] as String?;
        if (roomName != null) {
          joinRoom(connection, roomName);
        }
        break;
      case 'leave_room':
        final roomName = data['room'] as String?;
        if (roomName != null) {
          leaveRoom(connection, roomName);
        }
        break;
      case 'room_message':
        final roomName = data['room'] as String?;
        final message = data['message'];
        if (roomName != null && message != null) {
          broadcastToRoom(roomName, message, exceptConnectionId: connection.id);
        }
        break;
      default:
        await onCustomMessage(connection, data);
    }
  }

  Future<void> onCustomMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
    // Override in subclasses for custom message handling
  }

  void joinRoom(WebSocketConnection connection, String roomName) {
    final room = _rooms.putIfAbsent(roomName, () => Room(roomName));
    room.addConnection(connection);
    
    connection.sendJson({
      'type': 'room_joined',
      'room': roomName,
    });
  }

  void leaveRoom(WebSocketConnection connection, String roomName) {
    final room = _rooms[roomName];
    if (room != null) {
      room.removeConnection(connection.id);
      
      if (room.isEmpty) {
        _rooms.remove(roomName);
      }
      
      connection.sendJson({
        'type': 'room_left',
        'room': roomName,
      });
    }
  }

  void broadcastToRoom(String roomName, dynamic message, {String? exceptConnectionId}) {
    final room = _rooms[roomName];
    if (room != null) {
      room.broadcast(message, exceptConnectionId: exceptConnectionId);
    }
  }

  Room? getRoom(String name) => _rooms[name];
  List<Room> get rooms => _rooms.values.toList();
}