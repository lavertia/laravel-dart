import 'package:laravel_dart_framework/laravel.dart';

import 'app/providers/app_service_provider.dart';
import 'routes/api.dart';
import 'routes/web.dart';

Application createApp({AppConfig? config, int? maxJsonBodyBytes}) =>
    Application.configure(
      config: config,
      maxJsonBodyBytes: maxJsonBodyBytes,
      providers: [const AppServiceProvider()],
      middleware: [
        (request, next) async {
          final response = await next(request);
          return response.withHeader('cache-control', 'no-store');
        },
      ],
      routes: (router) {
        registerWebRoutes(router);
        router.group('/api', registerApiRoutes);
      },
    );
