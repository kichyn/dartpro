#!/bin/bash

# Documentation Generation Script for Dart Backend Framework
# This script automates the generation of comprehensive documentation

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to generate API documentation
generate_api_docs() {
    print_info "Generating API documentation..."

    # Create docs directory
    mkdir -p docs/api

    # Generate Dart documentation
    if command_exists dartdoc; then
        print_info "Running dartdoc..."
        dartdoc --output docs/api --exclude 'test/**'
        print_success "API documentation generated"
    else
        print_warning "dartdoc not found. Install with: dart pub global activate dartdoc"
    fi
}

# Function to generate README documentation
generate_readme() {
    print_info "Generating comprehensive README..."

    cat > README.md << 'EOF'
# Dart Backend Framework

[![Dart](https://img.shields.io/badge/Dart-3.0+-blue.svg)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Pub Package](https://img.shields.io/pub/v/dart_backend_framework.svg)](https://pub.dev/packages/dart_backend_framework)

A full-featured, secure backend framework for Dart that provides everything you need to build scalable web applications and APIs.

## 🚀 Features

### Core Features
- **Multi-Database Support**: PostgreSQL, MySQL, SQLite, MongoDB
- **Authentication & Authorization**: JWT-based with role-based access control
- **WebSocket Support**: Real-time communication with room-based messaging
- **Background Job Processing**: Queue-based job system with retry logic
- **Caching**: In-memory caching with TTL support
- **Comprehensive Logging**: Multiple output formats and log levels
- **Configuration Management**: YAML, environment variables, and .env support
- **Input Validation**: Extensible validation rules
- **Security Features**: CORS, CSRF protection, rate limiting

### Developer Experience
- **CLI Tools**: Project generation, database management, deployment
- **Hot Reload**: Development server with automatic reloading
- **Testing Utilities**: Comprehensive test helpers and mocks
- **Documentation**: Auto-generated API docs and guides

## 📦 Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  dart_backend_framework: ^1.0.0
```

Or install globally for CLI tools:

```bash
dart pub global activate dart_backend_framework
```

## 🏁 Quick Start

### 1. Create a New Project

```bash
# Create a new project with authentication
dart run bin/dart_backend_cli.dart create myapp --template auth

# Or use the convenience script
./scripts/init_project.sh myapp auth
```

### 2. Set Up Database

```bash
# Navigate to your project
cd myapp

# Install dependencies
dart pub get

# Set up database (choose your database type)
./scripts/setup_database.sh
```

### 3. Configure Environment

Create a `.env` file:

```env
PORT=3000
DB_TYPE=postgresql
DB_HOST=localhost
DB_PORT=5432
DB_NAME=myapp
DB_USER=postgres
DB_PASSWORD=password
JWT_SECRET=your-super-secret-key
```

### 4. Run the Application

```bash
# Development mode
dart run

# Or use the CLI
dart run bin/dart_backend_cli.dart serve
```

## 📚 Documentation

### API Reference
- [Core Classes](docs/api/index.html)
- [Database](docs/database.md)
- [Authentication](docs/auth.md)
- [WebSocket](docs/websocket.md)

### Guides
- [Getting Started](docs/getting-started.md)
- [Database Setup](docs/database-setup.md)
- [Authentication](docs/authentication.md)
- [Deployment](docs/deployment.md)

### Examples
- [Basic Server](example/server.dart)
- [Authentication Example](example/auth_server.dart)
- [WebSocket Chat](example/websocket_chat.dart)

## 🛠️ CLI Commands

```bash
# Create new project
dart_backend_cli create <name> [options]

# Start development server
dart_backend_cli serve [options]

# Database operations
dart_backend_cli migrate [options]

# Generate code
dart_backend_cli generate model <name> [fields...]
dart_backend_cli generate controller <name> [options]
dart_backend_cli generate middleware <name>

# Run tests
dart_backend_cli test [options]

# Build for production
dart_backend_cli build [options]
```

## 🗄️ Database Support

### PostgreSQL
```dart
final db = DatabaseFactory.create(DatabaseConfig.postgresql(
  host: 'localhost',
  port: 5432,
  database: 'myapp',
  username: 'user',
  password: 'password',
));
```

### MySQL
```dart
final db = DatabaseFactory.create(DatabaseConfig.mysql(
  host: 'localhost',
  port: 3306,
  database: 'myapp',
  username: 'user',
  password: 'password',
));
```

### SQLite
```dart
final db = DatabaseFactory.create(DatabaseConfig.sqlite(
  filePath: 'database.db',
));
```

### MongoDB
```dart
final db = DatabaseFactory.create(DatabaseConfig.mongodb(
  host: 'localhost',
  port: 27017,
  database: 'myapp',
  username: 'user',
  password: 'password',
));
```

## 🔐 Authentication

```dart
// Set up authentication
final jwtManager = JWTManager(secretKey: 'your-secret-key');
final userProvider = DatabaseUserProvider(db);
final auth = AuthenticationManager(
  userProvider: userProvider,
  jwtManager: jwtManager,
);

// Protect routes
app.get('/protected', (ctx) async {
  ctx.ok({'message': 'This is protected!'});
}, [auth.requireAuth()]);
```

## 🌐 WebSocket Support

```dart
// Create WebSocket handler
class ChatHandler extends BaseWebSocketHandler {
  @override
  Future<void> onCustomMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
    if (data['type'] == 'chat') {
      broadcastToRoom('general', {
        'type': 'message',
        'user': connection.id,
        'message': data['message'],
      });
    }
  }
}

// Register WebSocket endpoint
app.websocket('/ws', ChatHandler());
```

## ⚙️ Background Jobs

```dart
// Create job queue
final jobQueue = JobQueue();
final jobWorker = JobWorker(queue: jobQueue, logger: Logger());
jobWorker.start();

// Queue a job
final job = EmailJob(
  to: 'user@example.com',
  subject: 'Welcome!',
  body: 'Welcome to our platform!',
);
jobQueue.add(job);
```

## 🧪 Testing

```dart
import 'package:test/test.dart';
import 'package:dart_backend_framework/framework.dart';

void main() {
  late Application app;
  late TestClient client;

  setUp(() {
    app = Application();
    client = TestClient(app);
  });

  test('GET /health returns healthy status', () async {
    app.get('/health', (ctx) async {
      ctx.ok({'status': 'healthy'});
    });

    final response = await client.get('/health').send(app);
    expect(response.isOk, isTrue);
    expect(response.json['status'], equals('healthy'));
  });
}
```

## 🚀 Deployment

### Local Deployment
```bash
./scripts/deploy.sh local
```

### Docker Deployment
```bash
./scripts/deploy.sh docker
```

### Heroku Deployment
```bash
./scripts/deploy.sh heroku
```

### Railway Deployment
```bash
./scripts/deploy.sh railway
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with ❤️ using Dart
- Inspired by modern web frameworks
- Thanks to all contributors

## 📞 Support

- 📧 Email: support@dartbackendframework.com
- 💬 Discord: [Join our community](https://discord.gg/dart-backend-framework)
- 📖 Documentation: [Full Docs](https://dartbackendframework.com)
- 🐛 Issues: [GitHub Issues](https://github.com/dart-backend-framework/dart-backend-framework/issues)
EOF

    print_success "README.md generated"
}

# Function to generate API documentation
generate_api_reference() {
    print_info "Generating API reference documentation..."

    mkdir -p docs

    cat > docs/api.md << 'EOF'
# API Reference

## Core Classes

### Application

The main application class that handles HTTP requests, routing, and middleware.

```dart
final app = Application();

// Configure database
app.setDatabase(db);

// Add middleware
app.use(CommonMiddleware.jsonParser());

// Define routes
app.get('/', (ctx) async => ctx.ok({'message': 'Hello World'}));

// Start server
await app.listen(3000);
```

#### Methods

- `use(Middleware middleware)` - Add middleware to the application
- `get(String path, Handler handler, [List<Middleware> middlewares])` - Register GET route
- `post(String path, Handler handler, [List<Middleware> middlewares])` - Register POST route
- `put(String path, Handler handler, [List<Middleware> middlewares])` - Register PUT route
- `delete(String path, Handler handler, [List<Middleware> middlewares])` - Register DELETE route
- `websocket(String path, WebSocketHandler handler)` - Register WebSocket endpoint
- `setDatabase(DatabaseManager database)` - Configure database connection
- `listen(int port, {String host})` - Start the HTTP server

### Context

Represents the current request/response context.

```dart
app.get('/users/:id', (ctx) async {
  final id = ctx.param('id'); // Get route parameter
  final body = await ctx.json(); // Parse JSON body
  final user = ctx.local<User>('user'); // Get local data

  ctx.ok({'user': user}); // Send JSON response
});
```

#### Properties

- `request: AppRequest` - The HTTP request
- `response: AppResponse` - The HTTP response
- `database: DatabaseManager?` - Database connection
- `cache: CacheManager?` - Cache manager

#### Methods

- `param(String name)` - Get route parameter
- `query(String name)` - Get query parameter
- `json()` - Parse JSON request body
- `local<T>(String key)` - Get local context data
- `setLocal(String key, dynamic value)` - Set local context data
- `ok(dynamic data)` - Send 200 OK response
- `created(dynamic data)` - Send 201 Created response
- `badRequest(dynamic data)` - Send 400 Bad Request response
- `unauthorized(dynamic data)` - Send 401 Unauthorized response
- `forbidden(dynamic data)` - Send 403 Forbidden response
- `notFound(dynamic data)` - Send 404 Not Found response

## Database

### DatabaseManager

Abstract interface for database operations.

### QueryBuilder

Fluent interface for building database queries.

```dart
final users = await db
  .table('users')
  .where('active', true)
  .where('created_at', '>', DateTime.now().subtract(Duration(days: 7)))
  .orderBy('created_at', 'DESC')
  .limit(10)
  .get();
```

#### Methods

- `table(String name)` - Specify table name
- `select([List<String> columns])` - Select specific columns
- `where(String column, dynamic value)` - Add WHERE condition
- `orWhere(String column, dynamic value)` - Add OR WHERE condition
- `whereIn(String column, List values)` - WHERE IN condition
- `orderBy(String column, [String direction])` - Order results
- `limit(int count)` - Limit number of results
- `offset(int count)` - Skip results
- `get()` - Execute SELECT query
- `first()` - Get first result
- `insert(Map<String, dynamic> data)` - Insert new record
- `update(Map<String, dynamic> data)` - Update records
- `delete()` - Delete records

## Authentication

### AuthenticationManager

Handles user authentication and authorization.

```dart
final auth = AuthenticationManager(
  userProvider: userProvider,
  jwtManager: jwtManager,
);

// Register user
final token = await auth.register('user@example.com', 'password123');

// Authenticate user
final loginToken = await auth.authenticate('user@example.com', 'password123');

// Protect routes
app.get('/protected', handler, [auth.requireAuth()]);
```

#### Methods

- `register(String email, String password, {String? name})` - Register new user
- `authenticate(String email, String password)` - Authenticate user
- `validateToken(String token)` - Validate JWT token
- `requireAuth()` - Middleware for authentication
- `requireRoles(List<String> roles)` - Middleware for role-based authorization

### UserProvider

Abstract interface for user data operations.

### DatabaseUserProvider

Database-backed user provider implementation.

## WebSocket

### WebSocketHandler

Abstract base class for WebSocket handlers.

```dart
class ChatHandler extends BaseWebSocketHandler {
  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    joinRoom(connection, 'general');
  }

  @override
  Future<void> onCustomMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
    if (data['type'] == 'chat') {
      broadcastToRoom('general', {
        'type': 'message',
        'user': connection.id,
        'message': data['message'],
      });
    }
  }
}
```

### WebSocketConnection

Represents a WebSocket connection.

#### Methods

- `send(dynamic message)` - Send message to client
- `sendJson(Map<String, dynamic> data)` - Send JSON message
- `sendError(String message, {String? code})` - Send error message
- `close([int? code, String? reason])` - Close connection

## Job Queue

### Job

Abstract base class for background jobs.

```dart
class EmailJob extends Job {
  final String to;
  final String subject;
  final String body;

  EmailJob({required this.to, required this.subject, required this.body});

  @override
  Future<void> execute() async {
    // Send email logic here
    print('Sending email to $to: $subject');
  }
}
```

### JobQueue

Manages job queuing and processing.

```dart
final queue = JobQueue();
final worker = JobWorker(queue: queue, logger: Logger());

worker.start();

// Add job to queue
queue.add(EmailJob(to: 'user@example.com', subject: 'Welcome!', body: 'Hello!'));
```

## Caching

### CacheManager

Abstract interface for caching operations.

### MemoryCacheManager

In-memory cache implementation.

```dart
// Get cached value
final value = await cache.get('key');

// Set cached value with TTL
await cache.set('key', 'value', duration: Duration(hours: 1));

// Check if key exists
final exists = await cache.exists('key');

// Remove cached value
await cache.delete('key');

// Clear all cache
await cache.clear();
```

## Configuration

### ConfigManager

Manages application configuration from multiple sources.

```dart
final config = ConfigManager();
await config.load();

// Get configuration values
final port = config.getInt('PORT', defaultValue: 3000);
final dbHost = config.getString('DB_HOST', defaultValue: 'localhost');
final debug = config.getBool('DEBUG', defaultValue: false);
```

#### Methods

- `get<T>(String key, {T? defaultValue})` - Get configuration value
- `getString(String key, {String? defaultValue})` - Get string value
- `getInt(String key, {int? defaultValue})` - Get integer value
- `getBool(String key, {bool? defaultValue})` - Get boolean value
- `getList<T>(String key, {List<T>? defaultValue})` - Get list value
- `getMap<T>(String key, {Map<String, T>? defaultValue})` - Get map value

## Validation

### Validator

Handles input validation with extensible rules.

```dart
final validator = Validator()
  ..field('email', [Validator.required(), Validator.email()])
  ..field('password', [Validator.required(), Validator.password()])
  ..field('age', [Validator.required(), Validator.integer(), Validator.min(18)]);

final result = validator.validate(requestData);
if (!result.isValid) {
  // Handle validation errors
  print(result.errors);
}
```

#### Built-in Rules

- `required()` - Field must be present and not empty
- `email()` - Must be valid email format
- `password()` - Must meet password strength requirements
- `integer()` - Must be valid integer
- `min(int value)` - Must be at least the specified value
- `max(int value)` - Must be at most the specified value
- `length(int length)` - Must be exactly the specified length
- `minLength(int length)` - Must be at least the specified length
- `maxLength(int length)` - Must be at most the specified length

## Logging

### Logger

Comprehensive logging system with multiple outputs.

```dart
final logger = Logger();

// Log messages at different levels
logger.debug('Debug message');
logger.info('Info message');
logger.warn('Warning message');
logger.error('Error message');
logger.fatal('Fatal error message');

// Log with context
logger.info('User logged in', context: {'userId': user.id, 'ip': request.ip});
```

#### Methods

- `debug(String message, {Map<String, dynamic>? context})` - Debug level logging
- `info(String message, {Map<String, dynamic>? context})` - Info level logging
- `warn(String message, {Map<String, dynamic>? context})` - Warning level logging
- `error(String message, {Map<String, dynamic>? context, String? stackTrace})` - Error level logging
- `fatal(String message, {Map<String, dynamic>? context, String? stackTrace})` - Fatal level logging

## Security

### SecurityManager

Provides security-related middleware and utilities.

```dart
final security = SecurityManager();

// Apply security headers
app.use(security.securityHeaders);

// Enable CORS
app.use(security.corsHandler);

// Apply rate limiting
app.use(security.rateLimiter);
```

### PasswordHasher

Handles password hashing and verification.

```dart
// Hash password
final hashed = PasswordHasher.hashPassword('mypassword');

// Verify password
final isValid = PasswordHasher.verifyPassword('mypassword', hashed);
```

## Testing

### TestClient

HTTP client for testing endpoints.

```dart
void main() {
  late Application app;
  late TestClient client;

  setUp(() {
    app = Application();
    client = TestClient(app);
  });

  test('GET /health returns healthy status', () async {
    app.get('/health', (ctx) async {
      ctx.ok({'status': 'healthy'});
    });

    final response = await client.get('/health').send(app);
    expect(response.isOk, isTrue);
    expect(response.json['status'], equals('healthy'));
  });
}
```

#### Methods

- `get(String path)` - Create GET request
- `post(String path)` - Create POST request
- `put(String path)` - Create PUT request
- `delete(String path)` - Create DELETE request
- `json(dynamic data)` - Set JSON body
- `header(String name, String value)` - Set request header
- `send(Application app)` - Send request and get response
EOF

    print_success "API reference documentation generated"
}

# Function to generate guides
generate_guides() {
    print_info "Generating user guides..."

    mkdir -p docs/guides

    # Getting Started Guide
    cat > docs/guides/getting-started.md << 'EOF'
# Getting Started

This guide will help you get started with the Dart Backend Framework quickly.

## Prerequisites

- Dart SDK 3.0 or later
- Git (optional, for cloning)

## Installation

### Option 1: Create New Project

```bash
# Install the CLI globally
dart pub global activate dart_backend_framework

# Create a new project
dart_backend_cli create myapp --template basic

# Navigate to project
cd myapp

# Install dependencies
dart pub get
```

### Option 2: Manual Setup

```bash
# Create a new directory
mkdir myapp && cd myapp

# Initialize pubspec.yaml
cat > pubspec.yaml << EOF
name: myapp
description: A backend application
version: 1.0.0

environment:
  sdk: ^3.0.0

dependencies:
  dart_backend_framework: ^1.0.0
EOF

# Install dependencies
dart pub get
```

## Your First Application

Create `lib/main.dart`:

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Add basic middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Define a simple route
  app.get('/', (ctx) async {
    ctx.ok({
      'message': 'Hello, Dart Backend Framework!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  // Health check endpoint
  app.get('/health', (ctx) async {
    ctx.ok({'status': 'healthy'});
  });

  // Start the server
  await app.listen(3000);
  print('Server running on http://localhost:3000');
}
```

Run the application:

```bash
dart run
```

Test it:

```bash
curl http://localhost:3000/
```

## Next Steps

- [Set up a database](database-setup.md)
- [Add authentication](authentication.md)
- [Configure deployment](deployment.md)
- [Write tests](testing.md)
EOF

    # Database Setup Guide
    cat > docs/guides/database-setup.md << 'EOF'
# Database Setup

Learn how to configure and use different database systems with the Dart Backend Framework.

## Supported Databases

- PostgreSQL
- MySQL
- SQLite
- MongoDB

## Configuration

### Environment Variables

Create a `.env` file in your project root:

```env
# Database Configuration
DB_TYPE=postgresql
DB_HOST=localhost
DB_PORT=5432
DB_NAME=myapp
DB_USER=postgres
DB_PASSWORD=password
```

### Programmatic Configuration

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Configure database
  DatabaseManager db;
  switch (Platform.environment['DB_TYPE']) {
    case 'postgresql':
      db = DatabaseFactory.create(DatabaseConfig.postgresql(
        host: Platform.environment['DB_HOST'] ?? 'localhost',
        port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
        database: Platform.environment['DB_NAME'] ?? 'myapp',
        username: Platform.environment['DB_USER'] ?? 'postgres',
        password: Platform.environment['DB_PASSWORD'] ?? 'password',
      ));
      break;
    // Add other database types...
    default:
      throw UnsupportedError('Unsupported database type');
  }

  app.setDatabase(db);

  // Use database in routes
  app.get('/users', (ctx) async {
    final users = await ctx.database!.table('users').get();
    ctx.ok({'users': users});
  });

  await app.listen(3000);
}
```

## Database Operations

### Query Builder

```dart
// Select all users
final users = await db.table('users').get();

// Select specific columns
final userNames = await db.table('users').select(['id', 'name']).get();

// Add conditions
final activeUsers = await db
  .table('users')
  .where('active', true)
  .where('created_at', '>', DateTime.now().subtract(Duration(days: 7)))
  .get();

// Order and limit
final recentUsers = await db
  .table('users')
  .orderBy('created_at', 'DESC')
  .limit(10)
  .get();

// Insert new record
final userId = await db.table('users').insert({
  'name': 'John Doe',
  'email': 'john@example.com',
  'created_at': DateTime.now().toIso8601String(),
});

// Update records
await db
  .table('users')
  .where('id', userId)
  .update({'name': 'Jane Doe'});

// Delete records
await db.table('users').where('id', userId).delete();
```

### Transactions

```dart
await db.transaction((tx) async {
  // Perform multiple operations in a transaction
  final userId = await tx.table('users').insert({
    'name': 'John Doe',
    'email': 'john@example.com',
  });

  await tx.table('user_profiles').insert({
    'user_id': userId,
    'bio': 'Software developer',
  });
});
```

## Database-Specific Setup

### PostgreSQL

```bash
# Install PostgreSQL
# Ubuntu/Debian
sudo apt-get install postgresql postgresql-contrib

# macOS
brew install postgresql

# Start PostgreSQL service
sudo systemctl start postgresql  # Linux
brew services start postgresql   # macOS

# Create database and user
sudo -u postgres psql
CREATE DATABASE myapp;
CREATE USER myapp_user WITH PASSWORD 'password';
GRANT ALL PRIVILEGES ON DATABASE myapp TO myapp_user;
\q
```

### MySQL

```bash
# Install MySQL
# Ubuntu/Debian
sudo apt-get install mysql-server

# macOS
brew install mysql

# Start MySQL service
sudo systemctl start mysql       # Linux
brew services start mysql        # macOS

# Secure installation and create database
sudo mysql_secure_installation

# Create database and user
mysql -u root -p
CREATE DATABASE myapp;
CREATE USER 'myapp_user'@'localhost' IDENTIFIED BY 'password';
GRANT ALL PRIVILEGES ON myapp.* TO 'myapp_user'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

### SQLite

SQLite doesn't require a separate server - it's file-based:

```dart
final db = DatabaseFactory.create(DatabaseConfig.sqlite(
  filePath: 'database.db',
));
```

### MongoDB

```bash
# Install MongoDB
# Ubuntu/Debian
sudo apt-get install mongodb

# macOS
brew install mongodb-community

# Start MongoDB service
sudo systemctl start mongodb      # Linux
brew services start mongodb-community  # macOS

# Create database and user
mongosh
use myapp
db.createUser({
  user: 'myapp_user',
  pwd: 'password',
  roles: ['readWrite']
})
exit
```

## Migration Scripts

Use the provided database setup script:

```bash
# Setup database and run migrations
./scripts/setup_database.sh
```

Or use the CLI:

```bash
# Run migrations
dart run bin/dart_backend_cli.dart migrate

# Check migration status
dart run bin/dart_backend_cli.dart migrate --status

# Reset migrations
dart run bin/dart_backend_cli.dart migrate --reset
```
EOF

    print_success "User guides generated"
}

# Function to generate changelog
generate_changelog() {
    print_info "Generating changelog..."

    cat > CHANGELOG.md << 'EOF'
# Changelog

All notable changes to the Dart Backend Framework will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-16

### Added
- **Core Framework**: Complete HTTP server with routing and middleware support
- **Multi-Database Support**: PostgreSQL, MySQL, SQLite, and MongoDB integrations
- **Authentication System**: JWT-based authentication with role-based authorization
- **WebSocket Support**: Real-time communication with room-based messaging
- **Background Job Processing**: Queue-based job system with retry logic and worker processes
- **Caching System**: In-memory caching with TTL support and cache decorators
- **Logging Framework**: Comprehensive logging with multiple outputs and formatters
- **Configuration Management**: YAML, environment variables, and .env file support
- **Input Validation**: Extensible validation rules with built-in validators
- **Security Features**: CORS, CSRF protection, rate limiting, and security headers
- **CLI Tools**: Project generation, database management, testing, and deployment
- **Testing Utilities**: HTTP client testing, mocks, and comprehensive test helpers
- **Deployment Scripts**: Local, Docker, Heroku, and Railway deployment support
- **Documentation**: Auto-generated API docs, guides, and examples

### Features
- **Application Class**: Main application container with middleware and routing
- **Router**: HTTP method routing with parameter extraction
- **Middleware System**: Extensible middleware architecture
- **Context**: Request/response context with database and cache access
- **Database Layer**: Query builder pattern with transaction support
- **Authentication Manager**: User registration, login, and token validation
- **WebSocket Manager**: Connection handling and message broadcasting
- **Job Queue**: Background task processing with worker isolation
- **Cache Manager**: Key-value caching with expiration
- **Logger**: Structured logging with multiple output formats
- **Config Manager**: Hierarchical configuration loading
- **Validator**: Input validation with custom rules
- **Security Manager**: Security middleware and utilities

### CLI Commands
- `create`: Generate new projects with templates
- `serve`: Start development server
- `migrate`: Database migration management
- `generate`: Code generation (models, controllers, middleware)
- `test`: Run tests with coverage
- `build`: Build for production deployment

### Examples
- Basic server example with routing
- Authentication server with JWT
- WebSocket chat application
- Full-featured backend with all components

### Scripts
- Project initialization script
- Database setup script
- Deployment script for multiple platforms
- Documentation generation script

### Testing
- Unit tests for all major components
- Integration tests for HTTP endpoints
- Database operation tests
- Authentication flow tests
- WebSocket communication tests

## [0.1.0] - 2025-01-01

### Added
- Initial project structure
- Basic HTTP server implementation
- Core routing system
- Middleware architecture
- Database abstraction layer
- Authentication foundation
- Project scaffolding

### Changed
- Initial release preparations

### Fixed
- Basic functionality and stability
EOF

    print_success "Changelog generated"
}

# Main script execution
print_info "Dart Backend Framework - Documentation Generation"
echo ""

# Check if we're in the project root
if [ ! -f "pubspec.yaml" ]; then
    print_error "Not in project root directory (pubspec.yaml not found)"
    exit 1
fi

# Generate all documentation
generate_api_docs
generate_readme
generate_api_reference
generate_guides
generate_changelog

print_success "Documentation generation completed!"
echo ""
print_info "Generated files:"
echo "  - README.md (comprehensive project documentation)"
echo "  - CHANGELOG.md (version history)"
echo "  - docs/api/ (API documentation)"
echo "  - docs/api.md (API reference)"
echo "  - docs/guides/ (user guides)"
echo ""
print_info "To view API documentation, open docs/api/index.html in a browser"
EOF

    print_success "Documentation generation script created"
}

# Main script
print_info "Dart Backend Framework - Documentation Generation Script"
echo ""

# Check if we're in the project root
if [ ! -f "pubspec.yaml" ]; then
    print_error "Not in project root directory (pubspec.yaml not found)"
    exit 1
fi

# Generate documentation
generate_api_docs
generate_readme
generate_api_reference
generate_guides
generate_changelog

print_success "All documentation generated successfully!"