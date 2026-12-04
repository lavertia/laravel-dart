import 'package:laravel_dart_framework/laravel.dart';

import 'routes/api.dart';
import 'routes/web.dart';

Application createApp({int maxJsonBodyBytes = 1048576}) =>
    Application.configure(
      maxJsonBodyBytes: maxJsonBodyBytes,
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
