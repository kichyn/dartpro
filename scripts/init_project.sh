#!/bin/bash

# Dart Backend Framework Project Initialization Script
# This script sets up a new Dart backend project with the framework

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

# Check if project name is provided
if [ $# -eq 0 ]; then
    print_error "Project name is required"
    echo "Usage: $0 <project_name> [template]"
    echo "Templates: basic, auth, full"
    exit 1
fi

PROJECT_NAME=$1
TEMPLATE=${2:-basic}

print_info "Creating new Dart Backend Framework project: $PROJECT_NAME"
print_info "Template: $TEMPLATE"

# Check if directory already exists
if [ -d "$PROJECT_NAME" ]; then
    print_error "Directory '$PROJECT_NAME' already exists"
    exit 1
fi

# Create project directory
mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"

print_info "Setting up project structure..."

# Create pubspec.yaml
cat > pubspec.yaml << EOF
name: $PROJECT_NAME
description: A backend application built with Dart Backend Framework
version: 1.0.0

environment:
  sdk: ^3.0.0

dependencies:
  dart_backend_framework: ^1.0.0
  postgres: ^3.0.2
  mysql1: ^0.20.0
  sqlite3: ^2.9.3
  mongo_dart: ^0.10.5

dev_dependencies:
  test: ^1.24.0
  lints: ^3.0.0
EOF

# Create lib directory and main.dart
mkdir -p lib

case $TEMPLATE in
    "auth")
        cat > lib/main.dart << 'EOF'
import 'dart:io';
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = DatabaseFactory.create(DatabaseConfig.postgresql(
    host: Platform.environment['DB_HOST'] ?? 'localhost',
    port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
    database: Platform.environment['DB_NAME'] ?? '${PROJECT_NAME}_db',
    username: Platform.environment['DB_USER'] ?? 'postgres',
    password: Platform.environment['DB_PASSWORD'] ?? 'password',
  ));
  app.setDatabase(db);

  // Authentication setup
  final jwtManager = JWTManager(secretKey: Platform.environment['JWT_SECRET'] ?? 'your-secret-key');
  final userProvider = DatabaseUserProvider(db);
  final auth = AuthenticationManager(
    userProvider: userProvider,
    jwtManager: jwtManager,
  );

  // Middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());
  app.use(CommonMiddleware.cors());
  app.use(CommonMiddleware.securityHeaders());

  // Auth routes
  app.post('/auth/register', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('email', [Validator.required(), Validator.email()])
      ..field('password', [Validator.required(), Validator.password()]);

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

  // Protected routes
  app.get('/profile', auth.requireAuth(), (ctx) async {
    final user = ctx.local<User>('user')!;
    ctx.ok(user.toJson());
  });

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 $PROJECT_NAME server running on port $port');
}
EOF
        ;;
    "full")
        cat > lib/main.dart << 'EOF'
import 'dart:io';
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = DatabaseFactory.create(DatabaseConfig.postgresql(
    host: Platform.environment['DB_HOST'] ?? 'localhost',
    port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
    database: Platform.environment['DB_NAME'] ?? '${PROJECT_NAME}_db',
    username: Platform.environment['DB_USER'] ?? 'postgres',
    password: Platform.environment['DB_PASSWORD'] ?? 'password',
  ));
  app.setDatabase(db);

  // Authentication setup
  final jwtManager = JWTManager(secretKey: Platform.environment['JWT_SECRET'] ?? 'your-secret-key');
  final userProvider = DatabaseUserProvider(db);
  final auth = AuthenticationManager(
    userProvider: userProvider,
    jwtManager: jwtManager,
  );

  // Job queue setup
  final jobQueue = JobQueue();
  final jobWorker = JobWorker(queue: jobQueue, logger: Logger());
  jobWorker.start();

  // Middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());
  app.use(CommonMiddleware.cors());
  app.use(CommonMiddleware.securityHeaders());

  // Auth routes
  app.post('/auth/register', (ctx) async {
    final body = await ctx.json();
    final validator = Validator()
      ..field('email', [Validator.required(), Validator.email()])
      ..field('password', [Validator.required(), Validator.password()]);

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

  // API routes
  app.get('/api/health', (ctx) async {
    ctx.ok({'status': 'healthy', 'timestamp': DateTime.now().toIso8601String()});
  });

  // Protected API routes
  app.get('/api/profile', auth.requireAuth(), (ctx) async {
    final user = ctx.local<User>('user')!;
    ctx.ok(user.toJson());
  });

  app.get('/api/users', auth.requireAuth(), (ctx) async {
    final users = await ctx.database!
        .table('users')
        .select(['id', 'email', 'name', 'created_at'])
        .get();
    ctx.ok(users);
  });

  // Job routes
  app.post('/jobs/email', auth.requireAuth(), (ctx) async {
    final body = await ctx.json();
    final job = EmailJob(
      to: body['to'],
      subject: body['subject'],
      body: body['body'],
    );
    jobQueue.add(job);
    ctx.created({'message': 'Email job queued', 'job_id': job.id});
  });

  // WebSocket support
  app.websocket('/ws', ChatWebSocketHandler());

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 $PROJECT_NAME server running on port $port');
}

// WebSocket handler example
class ChatWebSocketHandler extends BaseWebSocketHandler {
  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    await super.onConnect(connection);
    joinRoom(connection, 'general');
    print('User connected: ${connection.id}');
  }

  @override
  Future<void> onCustomMessage(WebSocketConnection connection, Map<String, dynamic> data) async {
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
EOF
        ;;
    *)
        cat > lib/main.dart << 'EOF'
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Basic middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Routes
  app.get('/', (ctx) async {
    ctx.ok({
      'message': 'Welcome to $PROJECT_NAME!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  app.get('/health', (ctx) async {
    ctx.ok({'status': 'healthy'});
  });

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 $PROJECT_NAME server running on port $port');
}
EOF
        ;;
esac

# Create test directory
mkdir -p test
cat > test/${PROJECT_NAME}_test.dart << EOF
import 'package:test/test.dart';

void main() {
  test('example test', () {
    expect(true, isTrue);
  });
}
EOF

# Create README.md
cat > README.md << EOF
# $PROJECT_NAME

A backend application built with [Dart Backend Framework](https://pub.dev/packages/dart_backend_framework).

## Getting Started

1. Install dependencies:
   ```bash
   dart pub get
   ```

2. Run the application:
   ```bash
   dart run
   ```

## Development

- Use \`dart_backend_cli serve\` to start the development server
- Use \`dart_backend_cli test\` to run tests
- Use \`dart_backend_cli generate\` to generate code

## Environment Variables

Create a \`.env\` file in the root directory:

```
PORT=3000
DB_HOST=localhost
DB_PORT=5432
DB_NAME=${PROJECT_NAME}_db
DB_USER=postgres
DB_PASSWORD=password
JWT_SECRET=your-secret-key
```

## License

This project is licensed under the MIT License.
EOF

# Create .env.example
cat > .env.example << EOF
# Server Configuration
PORT=3000

# Database Configuration
DB_HOST=localhost
DB_PORT=5432
DB_NAME=${PROJECT_NAME}_db
DB_USER=postgres
DB_PASSWORD=password

# Authentication
JWT_SECRET=your-secret-key

# Environment
DART_ENV=development
EOF

# Create .gitignore
cat > .gitignore << EOF
# Dependencies
.dart_tool/
pubspec.lock

# Environment files
.env

# Logs
*.log

# Build artifacts
build/

# IDE files
.vscode/
.idea/
*.swp
*.swo

# OS files
.DS_Store
Thumbs.db
EOF

print_success "Project '$PROJECT_NAME' created successfully!"
echo ""
echo "Next steps:"
echo "  cd $PROJECT_NAME"
echo "  dart pub get"
echo "  cp .env.example .env"
echo "  dart run"
echo ""
echo "For development with hot reload:"
echo "  dart run --enable-vm-service"