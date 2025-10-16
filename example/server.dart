import 'package:dart_backend_framework/framework.dart';

/// Dart Backend Framework Example Server
///
/// This example demonstrates a comprehensive backend application built with
/// the Dart Backend Framework, showcasing all major features including:
/// - Multi-database support (PostgreSQL, MySQL, SQLite, MongoDB)
/// - JWT-based authentication and authorization
/// - WebSocket real-time communication
/// - Background job processing with queues
/// - Caching for performance optimization
/// - Comprehensive logging and configuration management
/// - Input validation and security features
///
/// Run with: dart run example/server.dart
void main() async {
  // Initialize the Dart Backend Framework application
  final app = Application();

  // ============================================================================
  // CONFIGURATION MANAGEMENT
  // ============================================================================
  // Load configuration from config.yaml, environment variables, and .env file
  final config = ConfigManager();
  await config.load();

  // ============================================================================
  // DATABASE CONFIGURATION
  // ============================================================================
  // Configure database connection based on DB_TYPE environment variable
  // Supported: postgresql, mysql, sqlite, mongodb
  final dbType = config.getString('DB_TYPE', defaultValue: 'postgresql');

  DatabaseManager db;
  switch (dbType) {
    case 'postgresql':
      db = DatabaseFactory.create(DatabaseConfig.postgresql(
        host: config.getString('DB_HOST', defaultValue: 'localhost'),
        port: config.getInt('DB_PORT', defaultValue: 5432),
        database: config.getString('DB_NAME', defaultValue: 'myapp'),
        username: config.getString('DB_USER', defaultValue: 'user'),
        password: config.getString('DB_PASSWORD', defaultValue: 'password'),
      ));
      break;
    case 'mysql':
      db = DatabaseFactory.create(DatabaseConfig.mysql(
        host: config.getString('DB_HOST', defaultValue: 'localhost'),
        port: config.getInt('DB_PORT', defaultValue: 3306),
        database: config.getString('DB_NAME', defaultValue: 'myapp'),
        username: config.getString('DB_USER', defaultValue: 'user'),
        password: config.getString('DB_PASSWORD', defaultValue: 'password'),
      ));
      break;
    case 'sqlite':
      db = DatabaseFactory.create(DatabaseConfig.sqlite(
        filePath: config.getString('DB_FILE', defaultValue: 'database.db'),
      ));
      break;
    case 'mongodb':
      db = DatabaseFactory.create(DatabaseConfig.mongodb(
        host: config.getString('DB_HOST', defaultValue: 'localhost'),
        port: config.getInt('DB_PORT', defaultValue: 27017),
        database: config.getString('DB_NAME', defaultValue: 'myapp'),
        username: config.getString('DB_USER', defaultValue: ''),
        password: config.getString('DB_PASSWORD', defaultValue: ''),
      ));
      break;
    default:
      throw UnsupportedError('Unsupported database type: $dbType');
  }

  app.setDatabase(db);

  // ============================================================================
  // AUTHENTICATION & AUTHORIZATION SETUP
  // ============================================================================
  // Configure JWT-based authentication with database-backed user provider
  final jwtManager = JWTManager(
      secretKey: config.getString('JWT_SECRET', defaultValue: 'your-secret-key'));
  final userProvider = DatabaseUserProvider(db);
  final auth = AuthenticationManager(
    userProvider: userProvider,
    jwtManager: jwtManager,
  );

  // ============================================================================
  // BACKGROUND JOB PROCESSING
  // ============================================================================
  // Initialize job queue and worker for background task processing
  final jobQueue = JobQueue();
  final jobWorker = JobWorker(queue: jobQueue, logger: Logger());
  jobWorker.start();

  // ============================================================================
  // MIDDLEWARE CONFIGURATION
  // ============================================================================
  // Apply essential middleware for JSON parsing, error handling, and CORS
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());
  app.use(CommonMiddleware.cors());

  // ============================================================================
  // ROUTE DEFINITIONS
  // ============================================================================

  // Root endpoint - API information
  app.get('/', (ctx) async {
    ctx.ok({
      'message': 'Welcome to Dart Backend Framework!',
      'version': '1.0.0',
      'timestamp': DateTime.now().toIso8601String(),
      'features': [
        'Authentication',
        'Database Support',
        'WebSocket',
        'Job Queue',
        'Caching',
        'Logging',
        'Validation'
      ]
    });
  });

  // Health check endpoint
  app.get('/health', (ctx) async {
    ctx.ok({
      'status': 'healthy',
      'timestamp': DateTime.now().toIso8601String(),
      'database': 'configured'
    });
  });

  // ============================================================================
  // AUTHENTICATION ENDPOINTS
  // ============================================================================

  // User registration endpoint
  app.post('/auth/register', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('email', [Validator.required(), Validator.email()])
      ..field('password', [Validator.required(), Validator.password()])
      ..field('name', [Validator.required()]);

    final validation = validator.validate(body);
    if (!validation.isValid) {
      return ctx.badRequest(validation.errors);
    }

    try {
      final token = await auth.register(
        body['email'],
        body['password'],
        name: body['name'],
      );
      ctx.created({'token': token, 'message': 'User registered successfully'});
    } catch (e) {
      ctx.badRequest({'error': 'Registration failed', 'message': e.toString()});
    }
  });

  app.post('/auth/login', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('email', [Validator.required(), Validator.email()])
      ..field('password', [Validator.required()]);

    final validation = validator.validate(body);
    if (!validation.isValid) {
      return ctx.badRequest(validation.errors);
    }

    final token = await auth.authenticate(body['email'], body['password']);

    if (token != null) {
      ctx.ok({'token': token, 'message': 'Login successful'});
    } else {
      ctx.unauthorized('Invalid credentials');
    }
  });

  // ============================================================================
  // PROTECTED ENDPOINTS (Require Authentication)
  // ============================================================================

  // Get current user profile
  app.get('/profile', (ctx) async {
    final user = ctx.local<User>('user');
    if (user == null) {
      return ctx.unauthorized('Authentication required');
    }
    ctx.ok({
      'user': user.toJson(),
      'message': 'Profile retrieved successfully'
    });
  }, [auth.requireAuth()]);

  app.put('/profile', (ctx) async {
    final user = ctx.local<User>('user');
    if (user == null) {
      return ctx.unauthorized('Authentication required');
    }
    final body = await ctx.json();

    final updates = <String, dynamic>{};
    if (body['name'] != null) updates['name'] = body['name'];
    if (body['data'] != null) updates['data'] = body['data'];

    await userProvider.updateUser(user.id, updates);

    ctx.ok({'message': 'Profile updated successfully'});
  }, [auth.requireAuth()]);

  // ============================================================================
  // USER MANAGEMENT ENDPOINTS
  // ============================================================================

  // Get all users (admin endpoint)
  app.get('/users', (ctx) async {
    final users = await ctx.database!
        .table('users')
        .select(['id', 'email', 'name', 'created_at'])
        .get();
    ctx.ok({'users': users, 'count': users.length});
  }, [auth.requireAuth()]);

  app.get('/users/:id', (ctx) async {
    final id = ctx.param('id');
    if (id == null) {
      return ctx.badRequest({'error': 'User ID is required'});
    }
    final user = await userProvider.findById(id);

    if (user == null) {
      return ctx.notFound('User not found');
    }

    ctx.ok({'user': user.toJson()});
  }, [auth.requireAuth()]);

  // ============================================================================
  // BACKGROUND JOB ENDPOINTS
  // ============================================================================

  // Queue an email job
  app.post('/jobs/email', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('to', [Validator.required(), Validator.email()])
      ..field('subject', [Validator.required()])
      ..field('body', [Validator.required()]);

    final validation = validator.validate(body);
    if (!validation.isValid) {
      return ctx.badRequest(validation.errors);
    }

    final job = EmailJob(
      to: body['to'],
      subject: body['subject'],
      body: body['body'],
    );
    jobQueue.add(job);

    ctx.created({
      'message': 'Email job queued successfully',
      'job_id': job.id
    });
  }, [auth.requireAuth()]);

  app.get('/jobs/status', (ctx) async {
    ctx.ok({
      'queue_length': jobQueue.queueLength,
      'active_jobs': jobQueue.activeJobs,
      'message': 'Job queue status retrieved'
    });
  }, [auth.requireAuth()]);

  // ============================================================================
  // CACHING ENDPOINTS (Demonstration)
  // ============================================================================

  // Get cached value by key
  app.get('/cache/:key', (ctx) async {
    final key = ctx.param('key');
    if (key == null) {
      return ctx.badRequest('Key parameter is required');
    }
    final cached = await ctx.cache!.get(key);

    if (cached != null) {
      ctx.ok({'key': key, 'value': cached, 'source': 'cache'});
    } else {
      ctx.ok({'key': key, 'value': null, 'source': 'not_cached'});
    }
  });

  app.post('/cache/:key', (ctx) async {
    final key = ctx.param('key');
    if (key == null) {
      return ctx.badRequest('Key parameter is required');
    }
    final body = await ctx.json();
    final value = body['value'];
    final duration = body['duration']; // in seconds

    await ctx.cache!.set(key, value, duration: duration != null ? Duration(seconds: duration) : null);

    ctx.created({'message': 'Value cached successfully', 'key': key});
  });

  // ============================================================================
  // WEBSOCKET ENDPOINTS
  // ============================================================================

  // WebSocket chat endpoint for real-time communication
  app.websocket('/ws', ChatWebSocketHandler());

  // ============================================================================
  // SERVER INITIALIZATION
  // ============================================================================

  // Get server configuration
  final port = config.getInt('PORT', defaultValue: 3000);
  final host = config.getString('HOST', defaultValue: 'localhost');

  // Display server startup information
  print('🚀 Dart Backend Framework Server');
  print('📍 Listening on http://$host:$port');
  print('🔧 Environment: ${EnvironmentManager.current.name}');
  print('💾 Database: $dbType');
  print('🔐 JWT: ${jwtManager.secretKey.substring(0, 10)}...');
  print('📊 Job Queue: Running');
  print('🔗 WebSocket: /ws');

  // Start the HTTP server
  await app.listen(port, host: host);
}

/// Example WebSocket handler for chat functionality
///
/// Demonstrates real-time communication features including:
/// - Room-based messaging
/// - Connection management
/// - Custom message handling
/// - Broadcasting to rooms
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
