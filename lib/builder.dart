/// Code generation utilities for the Dart Backend Framework
///
/// This file provides utilities for automatic code generation.
/// To use build_runner for code generation, add these dependencies to your pubspec.yaml:
///
/// ```yaml
/// dev_dependencies:
///   build_runner: ^2.4.0
///   json_serializable: ^6.7.0
///   source_gen: ^1.4.0
///   dart_backend_framework: ^1.0.0
/// ```
///
/// Then create a build.yaml file in your project root:
///
/// ```yaml
/// targets:
///   \$default:
///     builders:
///       json_serializable:
///         generate_for:
///           include:
///             - lib/models/*.dart
///       dart_backend_framework:controller_builder:
///         generate_for:
///           include:
///             - lib/controllers/*.dart
///       dart_backend_framework:migration_builder:
///         generate_for:
///           include:
///             - lib/migrations/*.dart
/// ```
///
/// Run code generation:
/// ```bash
/// dart run build_runner build
/// ```
///
/// For watch mode:
/// ```bash
/// dart run build_runner watch
/// ```

/// Example of how to use generated controller methods
///
/// After running build_runner, your controllers will have generated CRUD methods:
///
/// ```dart
/// class UserController {
///   // Your custom methods here
/// }
///
/// // Generated extension will be available:
/// // extension UserControllerGenerated on UserController {
/// //   Future<void> index(Context ctx) async { ... }
/// //   Future<void> show(Context ctx) async { ... }
/// //   Future<void> create(Context ctx) async { ... }
/// //   Future<void> update(Context ctx) async { ... }
/// //   Future<void> destroy(Context ctx) async { ... }
/// // }
/// ```
///
/// Usage in routes:
/// ```dart
/// final userController = UserController();
///
/// app.get('/users', userController.index);
/// app.get('/users/:id', userController.show);
/// app.post('/users', userController.create);
/// app.put('/users/:id', userController.update);
/// app.delete('/users/:id', userController.destroy);
/// ```

/// Example of how to use generated migration helpers
///
/// After running build_runner, your migrations will have helper methods:
///
/// ```dart
/// class CreateUsersTableMigration extends Migration {
///   @override
///   String get name => 'create_users_table';
///
///   @override
///   Future<void> up(DatabaseManager db) async {
///     // Use generated helper
///     await db.execute(upSql);
///     await db.execute(createIndex('email', unique: true));
///   }
///
///   @override
///   Future<void> down(DatabaseManager db) async {
///     await db.execute(downSql);
///   }
/// }
///
/// // Generated extension will provide:
/// // extension CreateUsersTableMigrationHelpers on CreateUsersTableMigration {
/// //   String get upSql => '...';
/// //   String get downSql => '...';
/// //   String createIndex(String column, {bool unique = false}) => '...';
/// // }
/// ```

/// Example of how to use JSON serializable models
///
/// Add annotations to your models:
///
/// ```dart
/// import 'package:json_annotation/json_annotation.dart';
///
/// part 'user.g.dart';
///
/// @JsonSerializable()
/// class User extends Model {
///   User({
///     required this.id,
///     required this.email,
///     this.name,
///   });
///
///   final String id;
///   final String email;
///   final String? name;
///
///   factory User.fromJson(Map<String, dynamic> json) => _\$UserFromJson(json);
///   Map<String, dynamic> toJson() => _\$UserToJson(this);
///
///   @override
///   Map<String, dynamic> get attributes => toJson();
///
///   @override
///   String get tableName => 'users';
/// }
/// ```
///
/// Run build_runner to generate the serialization code.

/// Utility function to generate basic CRUD routes for a controller
///
/// This function automatically registers standard REST routes for a controller
/// that has the generated CRUD methods.
///
/// ```dart
/// final userController = UserController();
/// registerCrudRoutes(app, '/users', userController);
/// ```
void registerCrudRoutes<T>(
  dynamic app,
  String basePath,
  T controller, {
  List<dynamic> middleware = const [],
}) {
  final path = basePath.endsWith('/') ? basePath.substring(0, basePath.length - 1) : basePath;

  // GET /resource - List all resources
  app.get('$path', (controller as dynamic).index, middleware);

  // POST /resource - Create new resource
  app.post('$path', (controller as dynamic).create, middleware);

  // GET /resource/:id - Show single resource
  app.get('$path/:id', (controller as dynamic).show, middleware);

  // PUT /resource/:id - Update resource
  app.put('$path/:id', (controller as dynamic).update, middleware);

  // DELETE /resource/:id - Delete resource
  app.delete('$path/:id', (controller as dynamic).destroy, middleware);
}

/// Utility function to generate basic API documentation
///
/// This function generates OpenAPI/Swagger compatible documentation
/// for the registered routes.
///
/// ```dart
/// final docs = generateApiDocs(app, title: 'My API', version: '1.0.0');
/// app.get('/docs', (ctx) async => ctx.ok(docs));
/// ```
Map<String, dynamic> generateApiDocs(
  dynamic app, {
  required String title,
  required String version,
  String description = '',
}) {
  return {
    'openapi': '3.0.0',
    'info': {
      'title': title,
      'version': version,
      'description': description,
    },
    'paths': {
      // This would be populated with actual route information
      // In a real implementation, you'd need to extract routes from the Application
    },
    'components': {
      'schemas': {
        // Common schemas would be defined here
      }
    }
  };
}