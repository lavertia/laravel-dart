import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/laravel.dart';

CacheStore loadCache(Environment env) {
  switch (env.string('CACHE_STORE', fallback: 'memory')) {
    case 'memory':
      return MemoryCacheStore();
    case 'redis':
      return RedisCacheStore(RedisClient(RedisConfig.fromEnvironment(env)));
    default:
      throw const FormatException('CACHE_STORE must be memory or redis.');
  }
}
