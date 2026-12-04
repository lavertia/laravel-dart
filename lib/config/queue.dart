import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/queue.dart';

QueueStore? loadQueue(Environment env, DatabaseManager? database) {
  final driver = env.string('QUEUE_CONNECTION', fallback: 'auto');
  final name = env.string('QUEUE_NAME', fallback: 'default');
  switch (driver) {
    case 'disabled':
      return null;
    case 'auto':
      return database == null
          ? null
          : SqlQueueStore(() => database.connection(), queue: name);
    case 'database':
      if (database == null)
        throw const FormatException('Database queue requires DB_CONNECTION.');
      return SqlQueueStore(() => database.connection(), queue: name);
    case 'redis':
      // Own a separate command connection and allow a dedicated Redis
      // server/credentials rather than coupling durable jobs to cache eviction.
      final tls = env.string('QUEUE_REDIS_TLS', fallback: 'true');
      if (tls != 'true' && tls != 'false')
        throw const FormatException('QUEUE_REDIS_TLS must be true or false.');
      return RedisQueueStore(
        RedisClient(
          RedisConfig(
            host: env.string('QUEUE_REDIS_HOST', fallback: '127.0.0.1'),
            port: env.integer('QUEUE_REDIS_PORT', fallback: 6379),
            tls: tls == 'true',
            username: env.get('QUEUE_REDIS_USERNAME'),
            password: env.get('QUEUE_REDIS_PASSWORD'),
            caFile: env.get('QUEUE_REDIS_SSL_CA'),
            namespace: env.string(
              'QUEUE_REDIS_NAMESPACE',
              fallback: 'laravel_dart_jobs',
            ),
          ),
        ),
        queue: name,
      );
    default:
      throw const FormatException(
        'QUEUE_CONNECTION must be auto, disabled, database or redis.',
      );
  }
}
