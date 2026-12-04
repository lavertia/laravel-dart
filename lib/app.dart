import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/storage.dart';

import 'app/providers/app_service_provider.dart';
import 'config/identity.dart';
import 'routes/api.dart';
import 'routes/auth.dart';
import 'routes/products.dart';
import 'routes/web.dart';

Application createApp({AppConfig? config, int? maxJsonBodyBytes,
    DatabaseManager? database, IdentityDelivery? identityDelivery,
    SessionConfig? sessionConfig, CacheStore? cacheStore,
    QueueStore? queueStore, StorageManager? storage}) {
  final resolved = config ?? AppConfig();
  final identity = database == null ? null : IdentityService(
      () => database.connection(), roles: appRoles(), delivery: identityDelivery);
  final sessions = sessionConfig ?? localSessionConfig(resolved);

  return Application.configure(
    config: resolved,
    maxJsonBodyBytes: maxJsonBodyBytes,
    providers: [
      const AppServiceProvider(),
      if (database != null) DatabaseServiceProvider(database),
      CacheServiceProvider(cacheStore ?? MemoryCacheStore()),
      if (queueStore != null) QueueServiceProvider(queueStore),
      StorageServiceProvider(storage ?? StorageManager({'private': LocalDisk('storage/private')})),
    ],
    services: (container) {
      if (identity != null) container.instance<IdentityService>(identity);
    },
    middleware: [
      (request, next) async =>
          (await next(request)).withHeader('cache-control', 'no-store'),
    ],
    routes: (router) {
      registerWebRoutes(router);
      router.group('/api', (group) {
        if (demoAuthEnabled(resolved)) registerApiRoutes(group);
        if (database != null && identity != null) {
          group.group('/identity', IdentityRoutes(identity, sessions: sessions).register);
          registerProductRoutes(group, database, IdentityGuard(identity));
          if (demoAuthEnabled(resolved)) registerDemoAuthRoutes(group, database);
        }
      });
    },
  );
}
