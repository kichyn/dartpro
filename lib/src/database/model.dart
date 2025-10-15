import 'database.dart';
import 'query_builder.dart';

abstract class Model {
  Map<String, dynamic> get attributes;
  String get tableName;
  String get primaryKey => 'id';

  dynamic get id => attributes[primaryKey];

  bool get exists => id != null;

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(attributes);

  Future<void> save(DatabaseManager db) async {
    if (exists) {
      await _update(db);
    } else {
      await _insert(db);
    }
  }

  Future<void> delete(DatabaseManager db) async {
    if (!exists) {
      throw StateError('Cannot delete model that doesn\'t exist');
    }

    await db.table(tableName).where(primaryKey, id).delete();
  }

  Future<void> _insert(DatabaseManager db) async {
    final data = Map<String, dynamic>.from(attributes);
    data['created_at'] = DateTime.now().toUtc().toIso8601String();
    data['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await db.table(tableName).insert(data);
  }

  Future<void> _update(DatabaseManager db) async {
    final data = Map<String, dynamic>.from(attributes);
    data['updated_at'] = DateTime.now().toUtc().toIso8601String();
    data.remove(primaryKey); // Don't update the primary key

    await db.table(tableName).where(primaryKey, id).update(data);
  }

  static Future<T?> find<T extends Model>(
    DatabaseManager db,
    String tableName,
    dynamic id,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final result = await db.table(tableName).where('id', id).first();
    return result != null ? fromJson(result) : null;
  }

  static Future<List<T>> all<T extends Model>(
    DatabaseManager db,
    String tableName,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final results = await db.table(tableName).get();
    return results.map(fromJson).toList();
  }

  static QueryBuilder query(DatabaseManager db, String tableName) {
    return db.table(tableName);
  }
}

class User extends Model {
  @override
  final Map<String, dynamic> attributes;

  @override
  String get tableName => 'users';

  User(this.attributes);

  factory User.fromJson(Map<String, dynamic> json) => User(json);

  String get email => attributes['email'];
  String? get name => attributes['name'];
  List<String> get roles => List<String>.from(attributes['roles'] ?? []);
  DateTime get createdAt => DateTime.parse(attributes['created_at']);

  bool hasRole(String role) => roles.contains(role);

  static Future<User?> findByEmail(DatabaseManager db, String email) async {
    final result = await db.table('users').where('email', email).first();
    return result != null ? User.fromJson(result) : null;
  }

  static Future<List<User>> findByRole(DatabaseManager db, String role) async {
    final results =
        await db.query('SELECT * FROM users WHERE ? = ANY(roles)', [role]);
    return results.map(User.fromJson).toList();
  }
}

class Post extends Model {
  @override
  final Map<String, dynamic> attributes;

  @override
  String get tableName => 'posts';

  Post(this.attributes);

  factory Post.fromJson(Map<String, dynamic> json) => Post(json);

  String get title => attributes['title'];
  String? get content => attributes['content'];
  String get authorId => attributes['author_id'];
  String get status => attributes['status'] ?? 'draft';
  DateTime? get publishedAt => attributes['published_at'] != null
      ? DateTime.parse(attributes['published_at'])
      : null;

  bool get isPublished => status == 'published';
  bool get isDraft => status == 'draft';

  Future<User?> getAuthor(DatabaseManager db) async {
    return await Model.find(db, 'users', authorId, User.fromJson);
  }

  static Future<List<Post>> published(DatabaseManager db) async {
    final results = await db
        .table('posts')
        .where('status', 'published')
        .orderBy('published_at', 'DESC')
        .get();
    return results.map(Post.fromJson).toList();
  }

  static Future<List<Post>> byAuthor(
      DatabaseManager db, String authorId) async {
    final results = await db
        .table('posts')
        .where('author_id', authorId)
        .orderBy('created_at', 'DESC')
        .get();
    return results.map(Post.fromJson).toList();
  }
}
