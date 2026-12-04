import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

DatabaseManager? loadDatabase(Environment env) {
  final driver = env.string('DB_CONNECTION', fallback: 'disabled');
  if (driver == 'disabled') return null;
  if (driver != 'postgres') {
    throw const FormatException('DB_CONNECTION must be postgres or disabled.');
  }
  final config = PostgresConfig.fromEnvironment(env);
  return DatabaseManager({'default': () => PostgresConnection(config)});
}
