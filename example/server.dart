import 'dart:io';
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup - Choose your database type
  final dbType = Platform.environment['DB_TYPE'] ?? 'postgresql';

  DatabaseManager db;
  switch (dbType) {
    case 'postgresql':
      db = DatabaseFactory.create(DatabaseConfig.postgresql(
        host: Platform.environment['DB_HOST'] ?? 'localhost',
        port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
        database: Platform.environment['DB_NAME'] ?? 'myapp',
        username: Platform.environment['DB_USER'] ?? 'user',
        password: Platform.environment['DB_PASSWORD'] ?? 'password',
      ));
      break;
    case 'mysql':
      db = DatabaseFactory.create(DatabaseConfig.mysql(
        host: Platform.environment['DB_HOST'] ?? 'localhost',
        port: int.parse(Platform.environment['DB_PORT'] ?? '3306'),
        database: Platform.environment['DB_NAME'] ?? 'myapp',
        username: Platform.environment['DB_USER'] ?? 'user',
        password: Platform.environment['DB_PASSWORD'] ?? 'password',
      ));
      break;
    case 'sqlite':
      db = DatabaseFactory.create(DatabaseConfig.sqlite(
        filePath: Platform.environment['DB_FILE'] ?? 'database.db',
      ));
      break;
    case 'mongodb':
      db = DatabaseFactory.create(DatabaseConfig.mongodb(
        host: Platform.environment['DB_HOST'] ?? 'localhost',
        port: int.parse(Platform.environment['DB_PORT'] ?? '27017'),
        database: Platform.environment['DB_NAME'] ?? 'myapp',
        username: Platform.environment['DB_USER'] ?? '',
        password: Platform.environment['DB_PASSWORD'] ?? '',
      ));
      break;
    default:
      throw UnsupportedError('Unsupported database type: $dbType');
  }

  app.setDatabase(db);

  // Authentication setup
  final jwtManager = JWTManager(
      secretKey: Platform.environment['JWT_SECRET'] ?? 'your-secret-key');
  final userProvider =
      InMemoryUserProvider(); // Replace with your user provider
  final auth = AuthenticationManager(
    userProvider: userProvider,
    jwtManager: jwtManager,
  );

  // Middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Routes
  app.get('/', (ctx) async {
    ctx.response.json({
      'message': 'Welcome to Dart Backend Framework!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  app.post('/auth/register', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('email', [Validator.required(), Validator.email()])
      ..field('password', [Validator.required(), Validator.password()]);

    final validation = validator.validate(body);
    if (!validation.isValid) {
      return ctx.badRequest('Validation failed');
    }

    try {
      final token = await auth.register(
        body['email'],
        body['password'],
        name: body['name'],
      );
      ctx.created({'token': token});
    } catch (e) {
      ctx.badRequest(e.toString());
    }
  });

  app.post('/auth/login', (ctx) async {
    final body = await ctx.json();
    final token = await auth.authenticate(body['email'], body['password']);

    if (token != null) {
      ctx.ok({'token': token});
    } else {
      ctx.unauthorized('Invalid credentials');
    }
  });

  app.get('/protected', (ctx) async {
    final user = ctx.local<User>('user');
    if (user == null) {
      return ctx.unauthorized('Authentication required');
    }
    ctx.ok({
      'message': 'Hello ${user.email}!',
      'user': user.toJson(),
    });
  }, [auth.requireAuth()]);

  app.get('/users', (ctx) async {
    final users = await ctx.database!
        .table('users')
        .select(['id', 'email', 'name']).get();
    ctx.ok(users);
  }, [auth.requireAuth()]);

  // WebSocket example
  app.websocket('/ws', ChatWebSocketHandler());

  // Start server
  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
}

// Example WebSocket handler
class ChatWebSocketHandler extends BaseWebSocketHandler {
  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    await super.onConnect(connection);
    joinRoom(connection, 'general');
  }

  @override
  Future<void> onCustomMessage(
      WebSocketConnection connection, Map<String, dynamic> data) async {
    if (data['type'] == 'chat_message') {
      broadcastToRoom('general', {
        'type': 'message',
        'user': connection.id,
        'message': data['message'],
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }
}

// Example in-memory user provider (replace with database implementation)
class InMemoryUserProvider implements UserProvider {
  final Map<String, User> _users = {};
  final Map<String, String> _passwords = {};

  @override
  Future<User?> findById(String id) async {
    return _users[id];
  }

  @override
  Future<User?> findByEmail(String email) async {
    return _users.values.where((user) => user.email == email).firstOrNull;
  }

  @override
  Future<User> create(String email, String password,
      {String? name, Map<String, dynamic>? data}) async {
    final user = User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: email,
      name: name,
      data: data ?? {},
    );

    _users[user.id] = user;
    _passwords[email] = PasswordHasher.hashPassword(password);

    return user;
  }

  @override
  Future<bool> verifyPassword(String email, String password) async {
    final hashedPassword = _passwords[email];
    if (hashedPassword == null) return false;
    return PasswordHasher.verifyPassword(password, hashedPassword);
  }

  @override
  Future<void> updatePassword(String id, String newPassword) async {
    final user = _users[id];
    if (user != null) {
      _passwords[user.email] = PasswordHasher.hashPassword(newPassword);
    }
  }

  @override
  Future<void> updateUser(String id, Map<String, dynamic> updates) async {
    final user = _users[id];
    if (user != null) {
      _users[id] = User(
        id: user.id,
        email: updates['email'] ?? user.email,
        name: updates['name'] ?? user.name,
        data: {...user.data, ...updates},
        roles: List<String>.from(updates['roles'] ?? user.roles),
      );
    }
  }
}
