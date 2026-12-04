import 'package:laravel_dart_framework/laravel.dart';

import 'app.dart';
import 'config/cache.dart';
import 'config/cors.dart';
import 'config/database.dart';
import 'config/identity.dart';
import 'config/mail.dart';
import 'config/queue.dart';
import 'config/runtime.dart';
import 'config/storage.dart';
import 'routes/auth.dart';
import 'routes/inertia.dart';

/// Each AOT worker constructs its own providers and connection pools.
Future<Application> createConfiguredApp() async {
  final env = Environment.load();
  final config = AppConfig.fromEnvironment(env);
  final local = demoAuthEnabled(config);
  final inertia = await loadInertiaDemo(env, local: local);
  final database = loadDatabase(env);
  final cors = loadCors(env, local: local);
  final trusted = env.string('TRUSTED_PROXIES', fallback: '').trim();
  final proxy = trusted.isEmpty
      ? null
      : TrustedProxies(
          trusted.split(',').map((address) => address.trim()).toList(),
        );
  return createApp(
    config: config,
    middleware: [
      if (proxy != null) proxy.middleware,
      if (cors != null) cors.middleware,
    ],
    database: database,
    queueStore: loadQueue(env, database),
    storage: loadStorage(env, local: local),
    mailTransport: loadMail(env, local: local),
    identityMailUrl: env.get('AUTH_MAIL_URL'),
    runtime: loadRuntime(env),
    inertiaDemo: inertia,
    sessionConfig: loadSessionConfig(env, config),
    bearerBroadcast: loadBearerBroadcast(env),
    cacheStore: loadCache(env),
  );
}
