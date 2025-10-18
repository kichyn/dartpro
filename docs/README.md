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
- **Code Generation**: Automatic CRUD operations and migrations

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
JWT_SECRET=your-secret-key
```

### 4. Run the Application

```bash
# Development mode
dart run

# Or use the CLI
dart run bin/dart_backend_cli.dart serve
```

## 📚 Documentation

- [Getting Started](getting-started.md)
- [Database Setup](database-setup.md)
- [Authentication](authentication.md)
- [WebSocket Support](websocket.md)
- [Background Jobs](jobs.md)
- [Caching](caching.md)
- [Configuration](configuration.md)
- [Testing](testing.md)
- [Deployment](deployment.md)
- [API Reference](api/)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](../LICENSE) file for details.