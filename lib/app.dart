import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import 'app/providers/app_service_provider.dart';
import 'routes/api.dart';
import 'routes/auth.dart';
import 'routes/products.dart';
import 'routes/web.dart';

Application createApp({AppConfig? config, int? maxJsonBodyBytes,
    DatabaseManager? database}) =>
    Application.configure(
      config: config,
      maxJsonBodyBytes: maxJsonBodyBytes,
      providers: [
        const AppServiceProvider(),
        if (database != null) DatabaseServiceProvider(database),
      ],
      middleware: [
        (request, next) async {
          final response = await next(request);
          return response.withHeader('cache-control', 'no-store');
        },
      ],
      routes: (router) {
        registerWebRoutes(router);
        router.group('/api', (group) {
          registerApiRoutes(group);
          if (database != null) {
            registerProductRoutes(group, database);
            if (demoAuthEnabled(config ?? AppConfig())) {
              registerDemoAuthRoutes(group, database);
            }
          }
        });
      },
    );
