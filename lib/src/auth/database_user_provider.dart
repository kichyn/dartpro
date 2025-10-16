import '../database/database.dart';
import '../security/security.dart';
import 'authentication.dart';

class DatabaseUserProvider implements UserProvider {
  final DatabaseManager database;
  final String tableName;

  DatabaseUserProvider(this.database, {this.tableName = 'users'});

  @override
  Future<User?> findById(String id) async {
    final result = await database
        .table(tableName)
        .where('id', id)
        .first();

    if (result == null) return null;

    return User.fromJson(result);
  }

  @override
  Future<User?> findByEmail(String email) async {
    final result = await database
        .table(tableName)
        .where('email', email)
        .first();

    if (result == null) return null;

    return User.fromJson(result);
  }

  @override
  Future<User> create(String email, String password,
      {String? name, Map<String, dynamic>? data}) async {
    final hashedPassword = PasswordHasher.hashPassword(password);

    final userData = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'email': email,
      'password_hash': hashedPassword,
      'name': name,
      'data': data ?? {},
      'roles': [],
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    await database.table(tableName).insert(userData);

    return User(
      id: userData['id'] as String,
      email: email,
      name: name,
      data: data ?? {},
      roles: [],
    );
  }

  @override
  Future<bool> verifyPassword(String email, String password) async {
    final result = await database
        .table(tableName)
        .where('email', email)
        .select(['password_hash'])
        .first();

    if (result == null) return false;

    final hashedPassword = result['password_hash'] as String;
    return PasswordHasher.verifyPassword(password, hashedPassword);
  }

  @override
  Future<void> updatePassword(String id, String newPassword) async {
    final hashedPassword = PasswordHasher.hashPassword(newPassword);

    await database.table(tableName).where('id', id).update({
      'password_hash': hashedPassword,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> updateUser(String id, Map<String, dynamic> updates) async {
    final updateData = Map<String, dynamic>.from(updates);
    updateData['updated_at'] = DateTime.now().toIso8601String();

    await database.table(tableName).where('id', id).update(updateData);
  }
}