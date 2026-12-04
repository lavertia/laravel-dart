import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

DatabaseManager? loadDatabase(Environment env) {
  final driver = env.string('DB_CONNECTION', fallback: 'disabled');
  switch (driver) {
    case 'disabled':
      return null;
    case 'sqlite':
      final config = SqliteConfig.fromEnvironment(env);
      if (config.path == ':memory:') {
        throw const FormatException(
          'Starter requires a persistent SQLite file for separate Artisan commands.',
        );
      }
      return DatabaseManager({'default': () => SqliteConnection(config)});
    case 'postgres':
      final config = PostgresConfig.fromEnvironment(env);
      return DatabaseManager({'default': () => PostgresConnection(config)});
    case 'mysql':
      final config = MysqlConfig.fromEnvironment(env);
      return DatabaseManager({'default': () => MysqlConnection(config)});
    default:
      throw const FormatException(
        'DB_CONNECTION must be postgres, sqlite, mysql or disabled.',
      );
  }
}
