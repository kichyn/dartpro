import 'package:dart_backend_framework/framework.dart';

class CreateUsersTableMigration extends Migration {
  CreateUsersTableMigration() : super('create_users_table');

  @override
  Future<void> up(DatabaseManager db) async {
    // TODO: Implement migration up logic
        await db.execute('''
      CREATE TABLE users (
        id SERIAL PRIMARY KEY,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    ''');
  }

  @override
  Future<void> down(DatabaseManager db) async {
    // TODO: Implement migration down logic
        await db.execute('DROP TABLE IF EXISTS users');
  }
}
