# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-10-14

### Added
- **Complete Backend Framework**: Full-featured Dart backend framework with enterprise-grade capabilities
- **Multi-Database Support**: PostgreSQL, MySQL, SQLite, and MongoDB database drivers
- **HTTP Server & Routing**: Advanced routing with parameter extraction and middleware support
- **Authentication & Authorization**: JWT-based authentication with role-based access control
- **Security Features**: CSRF protection, CORS handling, rate limiting, input sanitization
- **Validation System**: Comprehensive input validation with custom rules
- **WebSocket Support**: Real-time communication with rooms and broadcasting
- **Background Job Processing**: Queue-based job processing with retry logic
- **Caching Layer**: Memory-based caching with TTL support
- **Structured Logging**: Multiple output formats with configurable levels
- **Testing Utilities**: Complete test client and mock implementations
- **Configuration Management**: Environment-based configuration
- **Middleware System**: Flexible request/response processing pipeline

### Features
- Database-agnostic design with factory pattern
- Connection pooling and transaction support
- RESTful API design patterns
- Security headers and HTTPS enforcement
- Password hashing with bcrypt-style algorithm
- File upload handling
- JSON and form data parsing
- Error handling and reporting
- Development and production modes
- Hot reload support for development

### Technical Details
- **Language**: Dart 3.0+
- **Architecture**: Modular with clear separation of concerns
- **Dependencies**: Minimal external dependencies for maximum compatibility
- **Performance**: Optimized for high-throughput applications
- **Security**: Built-in security by default
- **Testing**: Comprehensive test coverage with mocking support

### Breaking Changes
- Initial release - no breaking changes

### Dependencies
- `crypto: ^3.0.3`
- `http: ^1.1.0`
- `postgres: ^3.0.2`
- `mysql1: ^0.20.0`
- `sqlite3: ^2.0.0`
- `mongo_dart: ^0.10.0`
- `yaml: ^3.1.2`
- `args: ^2.4.2`

### Example Usage
```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = DatabaseFactory.create(DatabaseConfig.postgresql(
    host: 'localhost',
    database: 'myapp',
    username: 'user',
    password: 'password',
  ));
  app.setDatabase(db);

  // Routes with middleware
  app.get('/', (ctx) async {
    ctx.ok({'message': 'Hello World!'});
  });

  app.get('/protected', (ctx) async {
    // Protected route logic
  }, [auth.requireAuth()]);

  await app.listen(3000);
}