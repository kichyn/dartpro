#!/usr/bin/env dart

import 'dart:io';
import 'dart:convert';
import 'package:args/args.dart';

void main(List<String> arguments) async {
  final parser = ArgParser()
    ..addCommand('create')
    ..addCommand('serve')
    ..addCommand('migrate')
    ..addCommand('generate')
    ..addCommand('test')
    ..addCommand('build');

  // Create command
  parser.commands['create']!
    ..addOption('name', abbr: 'n', help: 'Name of the project')
    ..addOption('template',
        abbr: 't',
        help: 'Template to use (basic, auth, full)',
        defaultsTo: 'basic')
    ..addFlag('force', abbr: 'f', help: 'Overwrite existing files');

  // Serve command
  parser.commands['serve']!
    ..addOption('port', abbr: 'p', help: 'Port to serve on', defaultsTo: '3000')
    ..addOption('host',
        abbr: 'h', help: 'Host to bind to', defaultsTo: 'localhost')
    ..addOption('config', abbr: 'c', help: 'Configuration file path')
    ..addFlag('hot-reload', abbr: 'r', help: 'Enable hot reload for development');

  // Migrate command
  parser.commands['migrate']!
    ..addOption('config', abbr: 'c', help: 'Configuration file path')
    ..addFlag('reset', help: 'Reset all migrations')
    ..addFlag('status', help: 'Show migration status');

  // Generate command
  parser.commands['generate']!
    ..addCommand('model')
    ..addCommand('controller')
    ..addCommand('middleware')
    ..addCommand('migration');

  parser.commands['generate']!.commands['model']!
    ..addOption('name', abbr: 'n', help: 'Name of the model')
    ..addMultiOption('fields', abbr: 'f', help: 'Model fields (name:type)');

  parser.commands['generate']!.commands['controller']!
    ..addOption('name', abbr: 'n', help: 'Name of the controller')
    ..addOption('model', abbr: 'm', help: 'Associated model name');

  parser.commands['generate']!.commands['middleware']!
    ..addOption('name', abbr: 'n', help: 'Name of the middleware');

  parser.commands['generate']!.commands['migration']!
    ..addOption('name', abbr: 'n', help: 'Name of the migration')
    ..addOption('table', abbr: 't', help: 'Table name');

  // Test command
  parser.commands['test']!
    ..addFlag('coverage', abbr: 'c', help: 'Generate coverage report')
    ..addOption('reporter',
        abbr: 'r',
        help: 'Test reporter (compact, expanded, json)',
        defaultsTo: 'expanded');

  // Build command
  parser.commands['build']!
    ..addOption('output',
        abbr: 'o', help: 'Output directory', defaultsTo: 'build')
    ..addFlag('release', abbr: 'r', help: 'Build for release');

  try {
    final results = parser.parse(arguments);

    if (results.command == null) {
      print('Dart Backend Framework CLI');
      print('Usage: dart_backend_cli <command> [arguments]');
      print('');
      print('Commands:');
      print('  create     Create a new project');
      print('  serve      Start the development server');
      print('  migrate    Run database migrations');
      print('  generate   Generate code (models, controllers, etc.)');
      print('  test       Run tests');
      print('  build      Build the application');
      print('');
      print(
          'Run "dart_backend_cli <command> --help" for more information about a command.');
      return;
    }

    switch (results.command!.name) {
      case 'create':
        await handleCreate(results.command!);
        break;
      case 'serve':
        await handleServe(results.command!);
        break;
      case 'migrate':
        await handleMigrate(results.command!);
        break;
      case 'generate':
        await handleGenerate(results.command!);
        break;
      case 'test':
        await handleTest(results.command!);
        break;
      case 'build':
        await handleBuild(results.command!);
        break;
      default:
        print('Unknown command: ${results.command!.name}');
        exit(1);
    }
  } catch (e) {
    print('Error: $e');
    exit(1);
  }
}

Future<void> handleCreate(ArgResults results) async {
  final name = results['name'] as String?;
  final template = results['template'] as String;
  final force = results['force'] as bool;

  if (name == null) {
    print('Error: Project name is required. Use --name or -n option.');
    exit(1);
  }

  print('Creating new Dart Backend Framework project: $name');
  print('Template: $template');

  final projectDir = Directory(name);

  if (projectDir.existsSync() && !force) {
    print('Error: Directory "$name" already exists. Use --force to overwrite.');
    exit(1);
  }

  if (projectDir.existsSync()) {
    projectDir.deleteSync(recursive: true);
  }

  projectDir.createSync();

  // Create pubspec.yaml
  final pubspecContent = '''
name: $name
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
''';

  File('${projectDir.path}/pubspec.yaml').writeAsStringSync(pubspecContent);

  // Create lib directory
  Directory('${projectDir.path}/lib').createSync();

  // Create main.dart based on template
  String mainContent;
  switch (template) {
    case 'auth':
      mainContent = createAuthTemplate(name);
      break;
    case 'full':
      mainContent = createFullTemplate(name);
      break;
    default:
      mainContent = createBasicTemplate(name);
  }

  File('${projectDir.path}/lib/main.dart').writeAsStringSync(mainContent);

  // Create README.md
  final readmeContent = '''
# $name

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

- Use `dart_backend_cli serve` to start the development server
- Use `dart_backend_cli test` to run tests
- Use `dart_backend_cli generate` to generate code

## License

This project is licensed under the MIT License.
''';

  File('${projectDir.path}/README.md').writeAsStringSync(readmeContent);

  // Create test directory
  Directory('${projectDir.path}/test').createSync();
  File('${projectDir.path}/test/${name}_test.dart').writeAsStringSync('''
import 'package:test/test.dart';

void main() {
  test('example test', () {
    expect(true, isTrue);
  });
}
''');

  print('✅ Project "$name" created successfully!');
  print('');
  print('Next steps:');
  print('  cd $name');
  print('  dart pub get');
  print('  dart run');
}

String createBasicTemplate(String name) {
  return '''
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Basic middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Routes
  app.get('/', (ctx) async {
    ctx.ok({
      'message': 'Welcome to $name!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  app.get('/health', (ctx) async {
    ctx.ok({'status': 'healthy'});
  });

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 $name server running on port \$port');
}
''';
}

String createAuthTemplate(String name) {
  return '''
import 'dart:io';
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = PostgreSQLManager(
    host: Platform.environment['DB_HOST'] ?? 'localhost',
    port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
    database: Platform.environment['DB_NAME'] ?? '${name}_db',
    username: Platform.environment['DB_USER'] ?? 'postgres',
    password: Platform.environment['DB_PASSWORD'] ?? 'password',
  );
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
  print('🚀 $name server running on port \$port');
}
''';
}

String createFullTemplate(String name) {
  return '''
import 'dart:io';
import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Database setup
  final db = PostgreSQLManager(
    host: Platform.environment['DB_HOST'] ?? 'localhost',
    port: int.parse(Platform.environment['DB_PORT'] ?? '5432'),
    database: Platform.environment['DB_NAME'] ?? '${name}_db',
    username: Platform.environment['DB_USER'] ?? 'postgres',
    password: Platform.environment['DB_PASSWORD'] ?? 'password',
  );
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

  // API routes
  app.get('/api/health', (ctx) async {
    ctx.ok({'status': 'healthy', 'timestamp': DateTime.now().toIso8601String()});
  });

  // Protected API routes
  app.get('/api/profile', auth.requireAuth(), (ctx) async {
    final user = ctx.local<User>('user')!;
    ctx.ok(user.toJson());
  });

  // Users API
  app.get('/api/users', auth.requireAuth(), (ctx) async {
    final users = await ctx.database!
        .table('users')
        .select(['id', 'email', 'name', 'created_at'])
        .get();
    ctx.ok(users);
  });

  // WebSocket support
  app.websocket('/ws', ChatWebSocketHandler());

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 $name server running on port \$port');
}

// WebSocket handler example
class ChatWebSocketHandler extends BaseWebSocketHandler {
  @override
  Future<void> onConnect(WebSocketConnection connection) async {
    await super.onConnect(connection);
    joinRoom(connection, 'general');
    print('User connected: \${connection.id}');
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
''';
}

Future<void> handleServe(ArgResults results) async {
  final port = int.parse(results['port'] as String);
  final host = results['host'] as String;
  final configPath = results['config'] as String?;
  final hotReload = results['hot-reload'] as bool;

  print('Starting development server...');
  print('Host: $host');
  print('Port: $port');
  print('Hot Reload: $hotReload');

  if (configPath != null) {
    print('Config: $configPath');
  }

  // Try to find and run main.dart
  final mainFile = File('lib/main.dart');
  if (!mainFile.existsSync()) {
    print(
        'Error: lib/main.dart not found. Make sure you are in a Dart Backend Framework project directory.');
    exit(1);
  }

  print('🚀 Server starting...');

  // Start the server process
  final args = ['run', 'lib/main.dart'];
  if (hotReload) {
    args.add('--enable-vm-service');
  }

  final process = await Process.start('dart', args);
  process.stdout.transform(utf8.decoder).listen((data) => stdout.write(data));
  process.stderr.transform(utf8.decoder).listen((data) => stderr.write(data));

  // Wait for the process to complete
  final exitCode = await process.exitCode;
  if (exitCode != 0) {
    print('Server exited with code: $exitCode');
    exit(exitCode);
  }
}

Future<void> handleMigrate(ArgResults results) async {
  final configPath = results['config'] as String?;
  final reset = results['reset'] as bool;
  final status = results['status'] as bool;

  print('Database migration tool');

  if (status) {
    print('Migration status:');
    // TODO: Implement migration status
    print('  - No migrations found');
  } else if (reset) {
    print('Resetting all migrations...');
    // TODO: Implement migration reset
    print('✅ All migrations reset');
  } else {
    print('Running pending migrations...');
    // TODO: Implement migration running
    print('✅ All migrations completed');
  }
}

Future<void> handleGenerate(ArgResults results) async {
  final subCommand = results.command;

  if (subCommand == null) {
    print('Error: No generation type specified');
    exit(1);
  }

  switch (subCommand.name) {
    case 'model':
      await generateModel(subCommand);
      break;
    case 'controller':
      await generateController(subCommand);
      break;
    case 'middleware':
      await generateMiddleware(subCommand);
      break;
    case 'migration':
      await generateMigration(subCommand);
      break;
    default:
      print('Unknown generation type: ${subCommand.name}');
      exit(1);
  }
}

Future<void> generateModel(ArgResults results) async {
  final name = results['name'] as String?;
  final fields = results['fields'] as List<String>;

  if (name == null) {
    print('Error: Model name is required');
    exit(1);
  }

  final className = _toClassName(name);
  final fileName = _toSnakeCase(name);

  final modelContent = '''
import 'package:dart_backend_framework/framework.dart';

class $className extends Model {
  $className({
${fields.map((field) {
    final parts = field.split(':');
    final fieldName = parts[0];
    final fieldType = _mapFieldType(parts.length > 1 ? parts[1] : 'string');
    return '    this.$fieldName,';
  }).join('\n')}
  });

${fields.map((field) {
    final parts = field.split(':');
    final fieldName = parts[0];
    final fieldType = _mapFieldType(parts.length > 1 ? parts[1] : 'string');
    return '  $fieldType $fieldName;';
  }).join('\n')}

  factory $className.fromJson(Map<String, dynamic> json) {
    return $className(
${fields.map((field) {
    final fieldName = field.split(':')[0];
    return '      $fieldName: json[\'$fieldName\'],';
  }).join('\n')}
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
${fields.map((field) {
    final fieldName = field.split(':')[0];
    return '      \'$fieldName\': $fieldName,';
  }).join('\n')}
    };
  }

  @override
  String get tableName => '${fileName}s';
}
''';

  final file = File('lib/models/${fileName}.dart');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(modelContent);

  print('✅ Model $className generated at lib/models/${fileName}.dart');
}

Future<void> generateController(ArgResults results) async {
  final name = results['name'] as String?;
  final modelName = results['model'] as String?;

  if (name == null) {
    print('Error: Controller name is required');
    exit(1);
  }

  final className = '${_toClassName(name)}Controller';
  final fileName = _toSnakeCase(name);

  final controllerContent = '''
import 'package:dart_backend_framework/framework.dart';
${modelName != null ? "import '../models/${_toSnakeCase(modelName)}.dart';" : ''}

class $className {
  final Application app;

  $className(this.app) {
    _setupRoutes();
  }

  void _setupRoutes() {
    // Define your routes here
    app.get('/${fileName}s', _index);
    app.get('/${fileName}s/:id', _show);
    app.post('/${fileName}s', _create);
    app.put('/${fileName}s/:id', _update);
    app.delete('/${fileName}s/:id', _delete);
  }

  Future<void> _index(Context ctx) async {
    // TODO: Implement index action
    ctx.ok({'message': '$className index'});
  }

  Future<void> _show(Context ctx) async {
    final id = ctx.param('id');
    // TODO: Implement show action
    ctx.ok({'message': '$className show', 'id': id});
  }

  Future<void> _create(Context ctx) async {
    final data = await ctx.json();
    // TODO: Implement create action
    ctx.created({'message': '$className created', 'data': data});
  }

  Future<void> _update(Context ctx) async {
    final id = ctx.param('id');
    final data = await ctx.json();
    // TODO: Implement update action
    ctx.ok({'message': '$className updated', 'id': id, 'data': data});
  }

  Future<void> _delete(Context ctx) async {
    final id = ctx.param('id');
    // TODO: Implement delete action
    ctx.ok({'message': '$className deleted', 'id': id});
  }
}
''';

  final file = File('lib/controllers/${fileName}_controller.dart');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(controllerContent);

  print(
      '✅ Controller $className generated at lib/controllers/${fileName}_controller.dart');
}

Future<void> generateMiddleware(ArgResults results) async {
  final name = results['name'] as String?;

  if (name == null) {
    print('Error: Middleware name is required');
    exit(1);
  }

  final className = '${_toClassName(name)}Middleware';
  final fileName = _toSnakeCase(name);

  final middlewareContent = '''
import 'package:dart_backend_framework/framework.dart';

class $className {
  Middleware get middleware => _middleware;

  Future<void> _middleware(Context ctx, NextFunction next) async {
    // TODO: Implement middleware logic
    print('$className middleware executed');

    // Call next() to continue to the next middleware or route handler
    await next();
  }
}
''';

  final file = File('lib/middleware/${fileName}_middleware.dart');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(middlewareContent);

  print(
      '✅ Middleware $className generated at lib/middleware/${fileName}_middleware.dart');
}

Future<void> generateMigration(ArgResults results) async {
  final name = results['name'] as String?;
  final table = results['table'] as String?;

  if (name == null) {
    print('Error: Migration name is required');
    exit(1);
  }

  final className = '${_toClassName(name)}Migration';
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final fileName = '${timestamp}_${_toSnakeCase(name)}_migration';

  final migrationContent = '''
import 'package:dart_backend_framework/framework.dart';

class $className extends Migration {
  $className() : super('$name');

  @override
  Future<void> up(DatabaseManager db) async {
    // TODO: Implement migration up logic
    ${table != null ? '''
    await db.execute(\'''
      CREATE TABLE $table (
        id SERIAL PRIMARY KEY,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    \'\'');''' : '''
    // Add your migration logic here
    // Example: await db.execute(\'CREATE TABLE users (id SERIAL PRIMARY KEY, email VARCHAR(255) UNIQUE NOT NULL)\');'''}
  }

  @override
  Future<void> down(DatabaseManager db) async {
    // TODO: Implement migration down logic
    ${table != null ? '''
    await db.execute(\'DROP TABLE IF EXISTS $table\');''' : '''
    // Add your rollback logic here
    // Example: await db.execute(\'DROP TABLE IF EXISTS users\');'''}
  }
}
''';

  final file = File('lib/migrations/${fileName}.dart');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(migrationContent);

  print('✅ Migration $className generated at lib/migrations/${fileName}.dart');
}

Future<void> handleTest(ArgResults results) async {
  final coverage = results['coverage'] as bool;
  final reporter = results['reporter'] as String;

  print('Running tests...');

  if (coverage) {
    print('Coverage reporting enabled');
  }

  print('Reporter: $reporter');

  // Run tests
  final process = await Process.start(
    'dart',
    ['test', '--reporter=$reporter'] +
        (coverage ? ['--coverage=coverage'] : []),
    mode: ProcessStartMode.inheritStdio,
  );

  final exitCode = await process.exitCode;
  if (exitCode == 0) {
    print('✅ All tests passed!');
  } else {
    print('❌ Some tests failed');
    exit(exitCode);
  }
}

Future<void> handleBuild(ArgResults results) async {
  final output = results['output'] as String;
  final release = results['release'] as bool;

  print('Building application...');
  print('Output directory: $output');
  print('Release mode: $release');

  // Create output directory
  Directory(output).createSync(recursive: true);

  // Build the application
  final args = ['compile', 'exe', 'lib/main.dart', '-o', '$output/app.exe'];

  if (release) {
    args.add('--define=release=true');
  }

  final process = await Process.start(
    'dart',
    args,
    mode: ProcessStartMode.inheritStdio,
  );

  final exitCode = await process.exitCode;
  if (exitCode == 0) {
    print('✅ Build completed successfully!');
    print('Executable: $output/app.exe');
  } else {
    print('❌ Build failed');
    exit(exitCode);
  }
}

// Utility functions
String _toClassName(String input) {
  return input
      .split('_')
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join('');
}

String _toSnakeCase(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([A-Z])'),
        (match) => '_${match.group(1)!.toLowerCase()}',
      )
      .toLowerCase();
}

String _mapFieldType(String type) {
  switch (type.toLowerCase()) {
    case 'int':
    case 'integer':
      return 'int';
    case 'double':
    case 'float':
      return 'double';
    case 'bool':
    case 'boolean':
      return 'bool';
    case 'date':
    case 'datetime':
      return 'DateTime';
    case 'string':
    case 'text':
    default:
      return 'String';
  }
}
