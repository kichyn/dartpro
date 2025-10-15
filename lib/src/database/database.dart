import 'dart:async';
import 'package:postgres/postgres.dart';
// Note: Database drivers will be imported conditionally based on usage
// import 'package:mysql1/mysql1.dart' as mysql;
// import 'package:sqlite3/sqlite3.dart' as sqlite;
// import 'package:mongo_dart/mongo_dart.dart' as mongo;

import 'query_builder.dart';
import 'migrations.dart';

abstract class DatabaseManager {
  Future<void> connect();
  Future<void> close();
  Future<List<Map<String, dynamic>>> query(String sql,
      [List<dynamic>? parameters]);
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<dynamic>? parameters]);
  Future<int> execute(String sql, [List<dynamic>? parameters]);
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action);
  QueryBuilder table(String tableName);
}

// MySQL Database Manager (Stub implementation - requires mysql1 package)
class MySQLManager implements DatabaseManager {
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;

  MySQLManager({
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
  });

  @override
  Future<void> connect() async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  Future<void> close() async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  Future<List<Map<String, dynamic>>> query(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  Future<int> execute(String sql, [List<dynamic>? parameters]) async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action) async {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }

  @override
  QueryBuilder table(String tableName) {
    throw UnimplementedError('MySQL support requires mysql1 package');
  }
}

// SQLite Database Manager (Stub implementation - requires sqlite3 package)
class SQLiteManager implements DatabaseManager {
  final String filePath;

  SQLiteManager({required this.filePath});

  @override
  Future<void> connect() async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  Future<void> close() async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  Future<List<Map<String, dynamic>>> query(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  Future<int> execute(String sql, [List<dynamic>? parameters]) async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action) async {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }

  @override
  QueryBuilder table(String tableName) {
    throw UnimplementedError('SQLite support requires sqlite3 package');
  }
}

// MongoDB Database Manager (Stub implementation - requires mongo_dart package)
class MongoDBManager implements DatabaseManager {
  final String host;
  final int port;
  final String databaseName;
  final String username;
  final String password;

  MongoDBManager({
    required this.host,
    required this.port,
    required this.databaseName,
    required this.username,
    required this.password,
  });

  @override
  Future<void> connect() async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  Future<void> close() async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  Future<List<Map<String, dynamic>>> query(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<dynamic>? parameters]) async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  Future<int> execute(String sql, [List<dynamic>? parameters]) async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action) async {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }

  @override
  QueryBuilder table(String tableName) {
    throw UnimplementedError('MongoDB support requires mongo_dart package');
  }
}

class PostgreSQLManager implements DatabaseManager {
  late Connection _connection;
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;

  PostgreSQLManager({
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
  });

  @override
  Future<void> connect() async {
    _connection = await Connection.open(
      Endpoint(
        host: host,
        port: port,
        database: database,
        username: username,
        password: password,
      ),
      settings: ConnectionSettings(
        sslMode: useSSL ? SslMode.require : SslMode.disable,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _connection.close();
  }

  @override
  Future<List<Map<String, dynamic>>> query(String sql,
      [List<dynamic>? parameters]) async {
    final result = await _connection.execute(sql, parameters: parameters);
    return result.map((row) => row.toColumnMap()).toList();
  }

  @override
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<dynamic>? parameters]) async {
    final results = await query(sql, parameters);
    return results.isNotEmpty ? results.first : null;
  }

  @override
  Future<int> execute(String sql, [List<dynamic>? parameters]) async {
    final result = await _connection.execute(sql, parameters: parameters);
    return result.affectedRows;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action) async {
    await _connection.execute('BEGIN');
    try {
      final result = await action(this);
      await _connection.execute('COMMIT');
      return result;
    } catch (e) {
      await _connection.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  QueryBuilder table(String tableName) {
    return QueryBuilder(tableName, this);
  }

  Future<void> runMigrations(List<Migration> migrations) async {
    // Create migrations table if it doesn't exist
    await execute('''
      CREATE TABLE IF NOT EXISTS migrations (
        id SERIAL PRIMARY KEY,
        name VARCHAR(255) UNIQUE NOT NULL,
        executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    for (final migration in migrations) {
      final existing = await queryOne(
          'SELECT name FROM migrations WHERE name = ?', [migration.name]);

      if (existing == null) {
        print('Running migration: ${migration.name}');
        await transaction((db) async {
          await migration.up(db);
          await execute(
              'INSERT INTO migrations (name) VALUES (?)', [migration.name]);
        });
        print('Migration completed: ${migration.name}');
      }
    }
  }
}

// Database driver types
enum DatabaseType {
  postgresql,
  mysql,
  sqlite,
  mongodb,
}

// Database configuration
class DatabaseConfig {
  final DatabaseType type;
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;
  final String? filePath; // For SQLite

  DatabaseConfig({
    required this.type,
    required this.host,
    this.port = 5432,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
    this.filePath,
  });

  factory DatabaseConfig.postgresql({
    required String host,
    int port = 5432,
    required String database,
    required String username,
    required String password,
    bool useSSL = false,
  }) {
    return DatabaseConfig(
      type: DatabaseType.postgresql,
      host: host,
      port: port,
      database: database,
      username: username,
      password: password,
      useSSL: useSSL,
    );
  }

  factory DatabaseConfig.mysql({
    required String host,
    int port = 3306,
    required String database,
    required String username,
    required String password,
    bool useSSL = false,
  }) {
    return DatabaseConfig(
      type: DatabaseType.mysql,
      host: host,
      port: port,
      database: database,
      username: username,
      password: password,
      useSSL: useSSL,
    );
  }

  factory DatabaseConfig.sqlite({
    required String filePath,
  }) {
    return DatabaseConfig(
      type: DatabaseType.sqlite,
      host: '',
      database: '',
      username: '',
      password: '',
      filePath: filePath,
    );
  }

  factory DatabaseConfig.mongodb({
    required String host,
    int port = 27017,
    required String database,
    String username = '',
    String password = '',
  }) {
    return DatabaseConfig(
      type: DatabaseType.mongodb,
      host: host,
      port: port,
      database: database,
      username: username,
      password: password,
    );
  }
}

// Database factory
class DatabaseFactory {
  static DatabaseManager create(DatabaseConfig config) {
    switch (config.type) {
      case DatabaseType.postgresql:
        return PostgreSQLManager(
          host: config.host,
          port: config.port,
          database: config.database,
          username: config.username,
          password: config.password,
          useSSL: config.useSSL,
        );
      case DatabaseType.mysql:
        return MySQLManager(
          host: config.host,
          port: config.port,
          database: config.database,
          username: config.username,
          password: config.password,
          useSSL: config.useSSL,
        );
      case DatabaseType.sqlite:
        return SQLiteManager(
          filePath: config.filePath!,
        );
      case DatabaseType.mongodb:
        return MongoDBManager(
          host: config.host,
          port: config.port,
          databaseName: config.database,
          username: config.username,
          password: config.password,
        );
    }
  }
}

class DatabaseException implements Exception {
  final String message;
  final dynamic originalError;

  DatabaseException(this.message, [this.originalError]);

  @override
  String toString() =>
      'DatabaseException: $message${originalError != null ? ' (${originalError})' : ''}';
}
