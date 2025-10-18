# Dart Backend Framework

> A full-featured, secure backend framework for Dart

[Get Started](getting-started.md)
[GitHub](https://github.com/Ancillary-AGI/dartpro)

![logo](https://img.shields.io/badge/Dart-3.0+-blue.svg)
![license](https://img.shields.io/badge/License-MIT-yellow.svg)
![pub](https://img.shields.io/pub/v/dart_backend_framework.svg)

## Features

- 🚀 **Multi-Database Support** - PostgreSQL, MySQL, SQLite, MongoDB
- 🔐 **Authentication & Authorization** - JWT-based with role-based access
- 🌐 **WebSocket Support** - Real-time communication with room-based messaging
- ⚡ **Background Job Processing** - Queue-based job system with retry logic
- 💾 **Caching** - In-memory caching with TTL support
- 📝 **Comprehensive Logging** - Multiple output formats and log levels
- ⚙️ **Configuration Management** - YAML, environment variables, and .env support
- ✅ **Input Validation** - Extensible validation rules
- 🛡️ **Security Features** - CORS, CSRF protection, rate limiting
- 🛠️ **CLI Tools** - Project generation, database management, deployment
- 🧪 **Testing Utilities** - Comprehensive test helpers and mocks
- 📚 **Documentation** - Auto-generated API docs and guides
- 🔧 **Code Generation** - Automatic CRUD operations and migrations

## Quick Example

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = DatabaseFactory.create(DatabaseConfig.postgresql(
    host: 'localhost',
    database: 'myapp',
    username: 'postgres',
    password: 'password',
  ));
  app.setDatabase(db);

  // Authentication
  final auth = AuthenticationManager(
    userProvider: DatabaseUserProvider(db),
    jwtManager: JWTManager(secretKey: 'secret'),
  );

  // Routes
  app.get('/', (ctx) => ctx.ok({'message': 'Hello World!'}));
  app.post('/auth/login', (ctx) async {
    final body = await ctx.json();
    final token = await auth.authenticate(body['email'], body['password']);
    return ctx.ok({'token': token});
  });

  await app.listen(3000);
}
```

---

Made with ❤️ for the Dart community