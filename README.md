# Dart Backend Framework

A comprehensive, secure-by-default backend framework for Dart that provides all the modern features you'd expect from frameworks like Express.js, Django, and FastAPI.

## Features

### Core Framework
- **HTTP Server & Routing**: Advanced routing with parameter extraction, middleware support, and method-specific handlers
- **Middleware System**: Flexible middleware pipeline with built-in security, logging, and error handling
- **Request/Response Handling**: Type-safe request parsing with JSON, form data, and file upload support
- **Context System**: Rich context object with database access, caching, and local storage

### Security (Built-in)
- **Authentication & Authorization**: JWT-based auth with role-based access control
- **Input Sanitization**: HTML, SQL injection, and XSS protection
- **CSRF Protection**: Cross-site request forgery prevention
- **CORS Handling**: Flexible cross-origin resource sharing
- **Rate Limiting**: Configurable request rate limiting
- **Security Headers**: Automatic security headers (HSTS, CSP, etc.)
- **Password Hashing**: Secure bcrypt-style password hashing

### Database
- **Query Builder**: Fluent query builder with joins, aggregations, and pagination
- **Migrations**: Database schema versioning and migration system
- **Models**: Active Record pattern with relationships
- **Connection Pooling**: Efficient database connection management
- **Transaction Support**: Database transaction handling

### Validation
- **Input Validation**: Comprehensive validation rules (required, email, numeric, etc.)
- **Custom Rules**: Support for custom validation logic
- **Error Messages**: Detailed validation error reporting

### Real-time Communication
- **WebSocket Support**: Built-in WebSocket handling with rooms and broadcasting
- **Message Routing**: Event-based message handling
- **Connection Management**: Automatic connection lifecycle management

### Background Processing
- **Job Queues**: Asynchronous job processing
- **Scheduling**: Cron-like job scheduling
- **Worker Management**: Multi-threaded job processing

### Caching
- **Memory Cache**: In-memory caching with TTL support
- **Cache Abstraction**: Pluggable cache backends
- **Cache Invalidation**: Automatic and manual cache invalidation

### Development Tools
- **Logging**: Structured logging with multiple levels
- **Error Handling**: Comprehensive error handling and reporting
- **Testing Utilities**: Built-in testing helpers and mock objects
- **Configuration**: Environment-based configuration management

## Quick Start

### Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  dart_backend_framework: ^1.0.0
  postgres: ^3.0.2  # or your preferred database driver
```

### Basic Server

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Basic route
  app.get('/', (ctx) async {
    ctx.ok({'message': 'Hello World!'});
  });

  // JSON endpoint
  app.post('/api/users', (ctx) async {
    final data = await ctx.json();
    // Process user data
    ctx.created(data);
  });

  await app.listen(3000);
}
```

### With Database

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Setup database
  final db = PostgreSQLManager(
    host: 'localhost',
    port: 5432,
    database: 'myapp',
    username: 'user',
    password: 'password',
  );
  app.setDatabase(db);

  // Route with database access
  app.get('/users', (ctx) async {
    final users = await ctx.database!
        .table('users')
        .select(['id', 'name', 'email'])
        .get();
    ctx.ok(users);
  });

  await app.listen(3000);
}
```

### Authentication

```dart
// Setup authentication
final jwtManager = JWTManager(secretKey: 'your-secret-key');
final userProvider = DatabaseUserProvider(db);
final auth = AuthenticationManager(
  userProvider: userProvider,
  jwtManager: jwtManager,
);

// Login endpoint
app.post('/auth/login', (ctx) async {
  final body = await ctx.json();
  final token = await auth.authenticate(body['email'], body['password']);
  
  if (token != null) {
    ctx.ok({'token': token});
  } else {
    ctx.unauthorized('Invalid credentials');
  }
});

// Protected route
app.get('/profile', auth.requireAuth(), (ctx) async {
  final user = ctx.local<User>('user')!;
  ctx.ok(user.toJson());
});
```

### Validation

```dart
app.post('/users', (ctx) async {
  final body = await ctx.json();
  
  final validator = Validator()
    ..field('email', [Validator.required(), Validator.email()])
    ..field('password', [Validator.required(), Validator.password()])
    ..field('name', [Validator.required(), Validator.min(2)]);

  final validation = validator.validate(body);
  if (!validation.isValid) {
    return ctx.badRequest(validation.errors);
  }

  // Create user...
});
```

### WebSockets

```dart
// Custom WebSocket handler
class ChatHandler extends BaseWebSocketHandler {
  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    joinRoom(connection, 'general');
  }

  @override
  Future<void> onCustomMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
    if (data['type'] == 'chat') {
      broadcastToRoom('general', {
        'user': connection.id,
        'message': data['message'],
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }
}

app.websocket('/chat', ChatHandler());
```

## Architecture

The framework follows a modular architecture with clear separation of concerns:

- **Application Layer**: Main application class and configuration
- **Routing Layer**: URL routing and parameter extraction
- **Middleware Layer**: Request/response processing pipeline
- **Security Layer**: Authentication, authorization, and security features
- **Database Layer**: ORM, query builder, and migrations
- **Validation Layer**: Input validation and sanitization
- **WebSocket Layer**: Real-time communication
- **Caching Layer**: Performance optimization
- **Logging Layer**: Monitoring and debugging

## Security Features

### Built-in Security
- HTTPS enforcement
- Security headers (HSTS, CSP, X-Frame-Options)
- CSRF protection
- XSS prevention
- SQL injection protection
- Rate limiting
- Input sanitization

### Authentication
- JWT token-based authentication
- Password hashing with salt
- Session management
- Role-based access control
- Account lockout protection

## Performance

- Connection pooling for database operations
- Query optimization with prepared statements
- Memory-efficient request handling
- Caching layer for frequently accessed data
- Background job processing for heavy operations

## Testing

```dart
import 'package:dart_backend_framework/testing.dart';

void main() {
  group('API Tests', () {
    late TestClient client;
    
    setUp(() async {
      client = TestClient(app);
    });

    test('should return user profile', () async {
      final response = await client.get('/profile')
          .authenticate(token);
      
      expect(response.statusCode, 200);
      expect(response.json['email'], 'user@example.com');
    });
  });
}
```

## Documentation

For detailed documentation, examples, and best practices, visit: [Documentation Link]

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to our GitHub repository.

## License

This project is licensed under the MIT License - see the LICENSE file for details.