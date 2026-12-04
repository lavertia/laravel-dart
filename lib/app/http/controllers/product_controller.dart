import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../../models/product.dart';

/// Demonstration endpoints, not an authenticated product management API.
final class ProductController {
  const ProductController(this.db);
  final DatabaseManager db;

  QueryBuilder get _table => db.table('products');
  ModelQuery<Product> get _products => ModelQuery(_table, Product.fromRow);

  int _id(Request request) {
    final id = int.tryParse(request.params['id'] ?? '');
    if (id == null || id <= 0) {
      throw const HttpFailure(404, 'Product not found.');
    }
    return id;
  }

  int _positive(Request request, String key, int fallback, int max) {
    final values = request.query[key];
    if (values == null) return fallback;
    final value = values.length == 1 ? int.tryParse(values.single) : null;
    if (value == null || value < 1 || value > max) {
      throw ValidationFailure({key: ['Invalid pagination value.']});
    }
    return value;
  }

  Future<Response> index(Request request) async {
    final page = await _products.orderBy('id').paginate(
        page: _positive(request, 'page', 1, 1000000),
        perPage: _positive(request, 'per_page', 25, 100));
    return Response.json({
      'data': page.items.map((product) => product.toJson()).toList(),
      'total': page.total,
      'current_page': page.page,
      'per_page': page.perPage,
      'last_page': page.lastPage,
    });
  }

  Future<Response> show(Request request) async {
    final product = await _products.where('id', _id(request)).first();
    if (product == null) throw const HttpFailure(404, 'Product not found.');
    return Response.json(product.toJson());
  }

  Future<Map<String, Object?>> _attributes(Request request) async {
    final input = Input(await request.json());
    final name = input.string('name', min: 1, max: 200);
    final sku = input.string('sku', min: 1, max: 64);
    input.validate();
    return {'name': name!.trim(), 'sku': sku!.trim()};
  }

  Future<Response> store(Request request) async {
    final attributes = await _attributes(request);
    // Database uniqueness is authoritative. This trusted SQL handles conflict
    // atomically instead of a check-then-insert race.
    final result = await db.connection().execute(
        r'INSERT INTO products (name, sku) VALUES ($1, $2) '
        'ON CONFLICT (sku) DO NOTHING RETURNING id, name, sku',
        parameters: [attributes['name'], attributes['sku']]);
    if (result.rows.isEmpty) throw const HttpFailure(409, 'SKU already exists.');
    return Response.json(Product.fromRow(result.rows.single).toJson(), status: 201);
  }

  Future<Response> update(Request request) async {
    final id = _id(request);
    final input = Input(await request.json());
    final name = input.string('name', min: 1, max: 200);
    input.validate();
    // PATCH changes the name only; SKU is immutable.
    final current = await db.connection().execute(
        r'UPDATE products SET name = $1 WHERE id = $2 RETURNING id, name, sku',
        parameters: [name!.trim(), id]);
    if (current.rows.isEmpty) throw const HttpFailure(404, 'Product not found.');
    return Response.json(Product.fromRow(current.rows.single).toJson());
  }

  Future<Response> destroy(Request request) async {
    final deleted = await _table.where('id', _id(request)).delete();
    if (deleted == 0) throw const HttpFailure(404, 'Product not found.');
    return Response.json(null, status: 204);
  }
}
