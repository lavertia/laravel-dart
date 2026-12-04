import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../app/http/controllers/category_controller.dart';
import '../app/http/controllers/product_controller.dart';

/// Shared example catalog, not a multi-tenant resource.
void registerProductRoutes(
  Router router,
  DatabaseManager database,
  IdentityGuard guard,
) {
  final controller = ProductController(database);
  final categories = CategoryController(database);
  final read = [guard.middleware, Gate.ability('products:read')];
  final write = [guard.middleware, Gate.ability('products:write')];
  router.get('/categories', categories.index, middleware: read);
  router.post('/categories', categories.store, middleware: write);
  router.get('/products', controller.index, middleware: read);
  router.get('/products/{id}', controller.show, middleware: read);
  router.post('/products', controller.store, middleware: write);
  router.patch('/products/{id}', controller.update, middleware: write);
  router.delete('/products/{id}', controller.destroy, middleware: write);
}
