import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../app/http/controllers/category_controller.dart';
import '../app/http/controllers/product_controller.dart';

void registerProductRoutes(Router router, DatabaseManager database) {
  final controller = ProductController(database);
  final categories = CategoryController(database);
  router.get('/categories', categories.index);
  router.post('/categories', categories.store);
  router.get('/products', controller.index);
  router.get('/products/{id}', controller.show);
  router.post('/products', controller.store);
  router.patch('/products/{id}', controller.update);
  router.delete('/products/{id}', controller.destroy);
}
