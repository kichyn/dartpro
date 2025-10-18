# Getting Started

Welcome to the Dart Backend Framework! This guide will help you get up and running quickly.

## Prerequisites

- [Dart SDK](https://dart.dev/get-dart) (version 3.0 or higher)
- A database (PostgreSQL, MySQL, SQLite, or MongoDB)

## Installation

### 1. Install the Framework

```bash
# Add to your project
dart pub add dart_backend_framework

# Or install globally for CLI tools
dart pub global activate dart_backend_framework
```

### 2. Create a New Project

Use the CLI to create a new project:

```bash
# Create a basic project
dart run bin/dart_backend_cli.dart create myapp

# Create a project with authentication
dart run bin/dart_backend_cli.dart create myapp --template auth

# Create a full-featured project
dart run bin/dart_backend_cli.dart create myapp --template full
```

Or use the convenience script:

```bash
./scripts/init_project.sh myapp auth
```

### 3. Navigate to Your Project

```bash
cd myapp
```

### 4. Install Dependencies

```bash
dart pub get
```

### 5. Set Up Environment Variables

Create a `.env` file in your project root:

```env
# Server Configuration
PORT=3000

# Database Configuration
DB_TYPE=postgresql
DB_HOST=localhost
DB_PORT=5432
DB_NAME=myapp
DB_USER=postgres
DB_PASSWORD=password

# Authentication
JWT_SECRET=your-super-secret-key-here
```

### 6. Set Up Database

Run the database setup script:

```bash
./scripts/setup_database.sh
```

This will:
- Create the database if it doesn't exist
- Run migrations to set up tables
- Seed initial data if needed

### 7. Run the Application

```bash
# Development mode
dart run

# Or use the CLI
dart run bin/dart_backend_cli.dart serve
```

Your server should now be running at `http://localhost:3000`!

## Your First API

Let's create a simple API endpoint. Open `lib/main.dart` and add:

```dart
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Basic middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Your first route
  app.get('/api/hello', (ctx) async {
    ctx.ok({
      'message': 'Hello from Dart Backend Framework!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  // Start server
  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 Server running on port $port');
}
```

Test your API:

```bash
curl http://localhost:3000/api/hello
```

You should see:

```json
{
  "message": "Hello from Dart Backend Framework!",
  "timestamp": "2025-01-18T12:00:00.000Z"
}
```

## Next Steps

- [Set up authentication](authentication.md)
- [Configure your database](database-setup.md)
- [Add WebSocket support](websocket.md)
- [Learn about testing](testing.md)
- [Deploy your application](deployment.md)

## Project Structure

After creating a new project, you'll have this structure:

```
myapp/
├── lib/
│   ├── main.dart          # Main application file
│   ├── controllers/       # Request controllers
│   ├── models/           # Data models
│   └── migrations/       # Database migrations
├── test/                 # Test files
├── pubspec.yaml         # Project configuration
├── .env                 # Environment variables
└── README.md           # Project documentation
```

## Development Workflow

### Running Tests

```bash
dart test
```

### Code Generation

If you have build_runner configured:

```bash
# Generate code once
dart run build_runner build

# Watch for changes
dart run build_runner watch
```

### Database Migrations

```bash
# Run pending migrations
dart run bin/dart_backend_cli.dart migrate

# Create a new migration
dart run bin/dart_backend_cli.dart generate migration create_users_table
```

### Hot Reload

For development with hot reload:

```bash
dart run --enable-vm-service
```

## Troubleshooting

### Common Issues

1. **Port already in use**: Change the PORT in your `.env` file
2. **Database connection failed**: Check your database credentials in `.env`
3. **Dependencies not found**: Run `dart pub get` again

### Getting Help

- Check the [documentation](https://dartbackendframework.com)
- Open an issue on [GitHub](https://github.com/Ancillary-AGI/dartpro/issues)
- Join our community discussions

## What's Next?

Now that you have a basic setup, you can:

- [Add authentication](authentication.md) to secure your API
- [Set up WebSocket connections](websocket.md) for real-time features
- [Configure caching](caching.md) for better performance
- [Add background jobs](jobs.md) for async processing
- [Write tests](testing.md) for your application
- [Deploy to production](deployment.md)

Happy coding with Dart Backend Framework! 🎉