import 'package:laravel_dart_framework/laravel.dart';

import '../app/http/controllers/user_controller.dart';

void registerApiRoutes(Router router) {
  router.get('/users/me', UserController.me);
  router.get('/users/{id}', UserController.show);
  router.post('/users', UserController.store);
}
