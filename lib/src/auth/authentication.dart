import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

import '../core/middleware.dart';
import '../core/context.dart';
import '../cache/cache.dart';
import 'jwt.dart';

class User {
  final String id;
  final String email;
  final String? name;
  final Map<String, dynamic> data;
  final List<String> roles;

  User({
    required this.id,
    required this.email,
    this.name,
    this.data = const {},
    this.roles = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      data: json['data'] ?? {},
      roles: List<String>.from(json['roles'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'data': data,
      'roles': roles,
    };
  }

  bool hasRole(String role) => roles.contains(role);
  bool hasAnyRole(List<String> checkRoles) => checkRoles.any((role) => roles.contains(role));
}

abstract class UserProvider {
  Future<User?> findById(String id);
  Future<User?> findByEmail(String email);
  Future<User> create(String email, String password, {String? name, Map<String, dynamic>? data});
  Future<bool> verifyPassword(String email, String password);
  Future<void> updatePassword(String id, String newPassword);
  Future<void> updateUser(String id, Map<String, dynamic> updates);
}

class AuthenticationManager {
  final UserProvider userProvider;
  final JWTManager jwtManager;
  final CacheManager? cache;
  final Duration sessionDuration;
  final int maxLoginAttempts;
  final Duration lockoutDuration;

  AuthenticationManager({
    required this.userProvider,
    required this.jwtManager,
    this.cache,
    this.sessionDuration = const Duration(hours: 24),
    this.maxLoginAttempts = 5,
    this.lockoutDuration = const Duration(minutes: 15),
  });

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  String _generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64.encode(saltBytes);
  }

  Future<String?> authenticate(String email, String password) async {
    // Check for rate limiting
    if (await _isAccountLocked(email)) {
      throw AuthenticationException('Account temporarily locked due to too many failed attempts');
    }

    try {
      if (await userProvider.verifyPassword(email, password)) {
        final user = await userProvider.findByEmail(email);
        if (user != null) {
          await _resetLoginAttempts(email);
          return jwtManager.generateToken(user.toJson());
        }
      }
    } catch (e) {
      // Password verification failed
    }

    await _recordFailedAttempt(email);
    return null;
  }

  Future<User?> validateToken(String token) async {
    try {
      final payload = jwtManager.verifyToken(token);
      if (payload != null) {
        return User.fromJson(payload);
      }
    } catch (e) {
      // Token validation failed
    }
    return null;
  }

  Future<String> register(String email, String password, {String? name, Map<String, dynamic>? data}) async {
    // Check if user already exists
    final existingUser = await userProvider.findByEmail(email);
    if (existingUser != null) {
      throw AuthenticationException('User already exists');
    }

    final user = await userProvider.create(email, password, name: name, data: data);
    return jwtManager.generateToken(user.toJson());
  }

  Future<void> _recordFailedAttempt(String email) async {
    if (cache == null) return;

    final key = 'failed_attempts:$email';
    final attempts = await cache!.get<int>(key) ?? 0;
    await cache!.set(key, attempts + 1, duration: lockoutDuration);
  }

  Future<void> _resetLoginAttempts(String email) async {
    if (cache == null) return;

    final key = 'failed_attempts:$email';
    await cache!.delete(key);
  }

  Future<bool> _isAccountLocked(String email) async {
    if (cache == null) return false;

    final key = 'failed_attempts:$email';
    final attempts = await cache!.get<int>(key) ?? 0;
    return attempts >= maxLoginAttempts;
  }

  Middleware requireAuth() {
    return (Context context, NextFunction next) async {
      final authHeader = context.request.authorization;
      
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        context.unauthorized('Authentication token required');
        return;
      }

      final token = authHeader.substring(7);
      final user = await validateToken(token);
      
      if (user == null) {
        context.unauthorized('Invalid or expired token');
        return;
      }

      context.setLocal('user', user);
      await next();
    };
  }

  Middleware requireRoles(List<String> requiredRoles) {
    return (Context context, NextFunction next) async {
      final user = context.local<User>('user');
      
      if (user == null) {
        context.unauthorized('Authentication required');
        return;
      }

      if (!user.hasAnyRole(requiredRoles)) {
        context.forbidden('Insufficient permissions');
        return;
      }

      await next();
    };
  }
}

class AuthenticationException implements Exception {
  final String message;
  AuthenticationException(this.message);
  
  @override
  String toString() => 'AuthenticationException: $message';
}