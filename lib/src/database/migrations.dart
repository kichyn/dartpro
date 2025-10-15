import 'database.dart';

abstract class Migration {
  String get name;
  Future<void> up(DatabaseManager db);
  Future<void> down(DatabaseManager db);
}

class CreateUsersTable extends Migration {
  @override
  String get name => 'create_users_table';

  @override
  Future<void> up(DatabaseManager db) async {
    await db.execute('''
      CREATE TABLE users (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        email VARCHAR(255) UNIQUE NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        name VARCHAR(255),
        data JSONB DEFAULT '{}',
        roles TEXT[] DEFAULT ARRAY[]::TEXT[],
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('CREATE INDEX idx_users_email ON users(email)');
  }

  @override
  Future<void> down(DatabaseManager db) async {
    await db.execute('DROP TABLE IF EXISTS users CASCADE');
  }
}

class CreatePostsTable extends Migration {
  @override
  String get name => 'create_posts_table';

  @override
  Future<void> up(DatabaseManager db) async {
    await db.execute('''
      CREATE TABLE posts (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        title VARCHAR(255) NOT NULL,
        content TEXT,
        author_id UUID NOT NULL,
        status VARCHAR(50) DEFAULT 'draft',
        published_at TIMESTAMP,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (author_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_posts_author_id ON posts(author_id)');
    await db.execute('CREATE INDEX idx_posts_status ON posts(status)');
  }

  @override
  Future<void> down(DatabaseManager db) async {
    await db.execute('DROP TABLE IF EXISTS posts CASCADE');
  }
}
