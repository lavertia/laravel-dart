import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/broadcast.dart';
import 'package:laravel_dart_framework/mail.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/storage.dart';

import 'app/providers/app_service_provider.dart';
import 'config/identity.dart';
import 'routes/api.dart';
import 'routes/auth.dart';
import 'routes/products.dart';
import 'routes/notifications.dart';
import 'routes/inertia.dart';
import 'routes/web.dart';

Application createApp({
  AppConfig? config,
  int? maxJsonBodyBytes,
  DatabaseManager? database,
  IdentityDelivery? identityDelivery,
  SessionConfig? sessionConfig,
  CacheStore? cacheStore,
  QueueStore? queueStore,
  StorageManager? storage,
  MailTransport? mailTransport,
  String? identityMailUrl,
  HttpRuntime? runtime,
  InertiaDemo? inertiaDemo,
  bool bearerBroadcast = false,
  List<Middleware> middleware = const [],
}) {
  final resolved = config ?? AppConfig();
  final delivery =
      identityDelivery ??
      (mailTransport != null && identityMailUrl != null
          ? IdentityMailer(mailTransport, identityMailUrl).deliver
          : null);
  final identity = database == null
      ? null
      : IdentityService(
          () => database.connection(),
          roles: appRoles(),
          delivery: delivery,
        );
  final sessions = sessionConfig ?? localSessionConfig(resolved);
  final notifications = database == null
      ? null
      : DatabaseChannel(() => database.connection());
  final hub = identity == null || sessions == null
      ? null
      : BroadcastHub(sessions.origin.origin, local: demoAuthEnabled(resolved));
  if (bearerBroadcast && hub == null) {
    throw const FormatException(
      'Bearer broadcasting requires a database and trusted AUTH_ORIGIN.',
    );
  }

  return Application.configure(
    config: resolved,
    maxJsonBodyBytes: maxJsonBodyBytes,
    runtime: runtime,
    providers: [
      const AppServiceProvider(),
      if (database != null) DatabaseServiceProvider(database),
      CacheServiceProvider(cacheStore ?? MemoryCacheStore()),
      if (queueStore != null) QueueServiceProvider(queueStore),
      if (mailTransport != null) MailServiceProvider(mailTransport),
      if (hub != null) BroadcastServiceProvider(hub),
      StorageServiceProvider(
        storage ?? StorageManager({'private': LocalDisk('storage/private')}),
      ),
    ],
    services: (container) {
      if (identity != null) container.instance<IdentityService>(identity);
      if (notifications != null)
        container.instance<DatabaseChannel>(notifications);
    },
    middleware: [
      ...middleware,
      (request, next) async =>
          (await next(request)).withHeader('cache-control', 'no-store'),
    ],
    routes: (router) {
      registerWebRoutes(router);
      if (inertiaDemo != null && demoAuthEnabled(resolved))
        inertiaDemo.register(router);
      router.group('/api', (group) {
        if (demoAuthEnabled(resolved)) registerApiRoutes(group);
        if (database != null && identity != null) {
          group.group(
            '/identity',
            IdentityRoutes(identity, sessions: sessions).register,
          );
          registerProductRoutes(group, database, IdentityGuard(identity));
          registerNotificationRoutes(
            group,
            notifications!,
            IdentityGuard(identity),
          );
          if (hub != null && sessions != null)
            registerBroadcastRoutes(
              group,
              hub,
              identity,
              sessions,
              bearer: bearerBroadcast,
            );
          if (demoAuthEnabled(resolved))
            registerDemoAuthRoutes(group, database);
        }
      });
    },
  );
}
