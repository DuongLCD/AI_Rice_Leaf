import 'package:postgres/postgres.dart';
import 'package:dotenv/dotenv.dart';

class Database {
  late PostgreSQLConnection connection;
  bool _connected = false;

  Future<void> connect() async {
    if (_connected) return;

    // Load .env
    final env = DotEnv(includePlatformEnvironment: true)..load();

    final host = env['DB_HOST'] ?? 'localhost';
    final port = int.parse(env['DB_PORT'] ?? '5432');
    final dbName = env['DB_NAME'] ?? 'datn_db';
    final username = env['DB_USER'] ?? 'postgres';
    final password = env['DB_PASSWORD'] ?? 'DuongLCD3012';

    connection = PostgreSQLConnection(
      host,
      port,
      dbName,
      username: username,
      password: password,
      useSSL: false,
    );

    try {
      await connection.open();
      _connected = true;
      print('PostgreSQL connected: $host:$port/$dbName');
    } catch (e) {
      print('Database connection failed');
      rethrow;
    }
  }

  Future<void> close() async {
    if (_connected) {
      await connection.close();
      _connected = false;
      print('🔌 Database connection closed');
    }
  }
}

/// Singleton instance
final database = Database();
