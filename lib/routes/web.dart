import 'package:laravel_dart_framework/laravel.dart';

void registerWebRoutes(Router router) {
  router.get('/', (_) => Response.text('Welcome to Laravel Dart'));
  router.get('/up', (_) => Response.json({'status': 'ok'}));
}
