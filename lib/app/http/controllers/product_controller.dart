import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../../models/category.dart';
import '../../models/product.dart';

/// Shared sample catalog; routes enforce real identity and server abilities.
final class ProductController {
  const ProductController(this.db);
  final DatabaseManager db;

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
      throw ValidationFailure({
        key: ['Invalid pagination value.'],
      });
    }
    return value;
  }

  Map<String, Object?> _json(Related<Product, Category?> loaded) => {
    ...loaded.model.toJson(),
    'category': loaded.related?.toJson(),
  };

  Future<Response> index(Request request) async {
    final session = db.connection();
    final page = await Product.model
        .query(session)
        .orderBy('id')
        .paginate(
          page: _positive(request, 'page', 1, 1000000),
          perPage: _positive(request, 'per_page', 25, 100),
        );
    final products = await loadRelation(session, page.items, Product.category);
    return Response.json({
      'data': products.map(_json).toList(),
      'total': page.total,
      'current_page': page.page,
      'per_page': page.perPage,
      'last_page': page.lastPage,
    });
  }

  Future<Response> show(Request request) async {
    final session = db.connection();
    final product = await Product.model.using(session).find(_id(request));
    if (product == null) throw const HttpFailure(404, 'Product not found.');
    final loaded = await loadRelation(session, [product], Product.category);
    return Response.json(_json(loaded.single));
  }

  Future<Response> store(Request request) async {
    final body = await request.json();
    final input = Input(body);
    final name = input.string('name', min: 1, max: 200);
    final sku = input.string('sku', min: 1, max: 64);
    input.validate();
    final categoryId = body['category_id'];
    if (categoryId != null && (categoryId is! int || categoryId <= 0)) {
      throw ValidationFailure({
        'category_id': ['Expected a positive integer or null.'],
      });
    }

    // The uniqueness constraint is authoritative. Lock the chosen category
    // against deletion until the insert commits.
    return db.connection().transaction((tx) async {
      final dialect = dialectOf(tx);
      if (categoryId != null) {
        // SQLite's BEGIN IMMEDIATE already serializes competing writers.
        final category = await tx.execute(
          'SELECT id FROM categories WHERE id = ' +
              dialect.parameter(1) +
              (dialect == SqlDialect.postgres
                  ? ' FOR KEY SHARE'
                  : dialect == SqlDialect.mysql
                  ? ' FOR SHARE'
                  : ''),
          parameters: [categoryId],
        );
        if (category.rows.isEmpty) {
          throw ValidationFailure({
            'category_id': ['Category does not exist.'],
          });
        }
      }
      if (dialect == SqlDialect.mysql) {
        try {
          final product = await Product.model.using(tx).create({
            'name': name!.trim(),
            'sku': sku!.trim(),
            'category_id': categoryId,
          });
          return Response.json(product.toJson(), status: 201);
        } on MysqlFailure catch (error) {
          if (error.code == 1062)
            throw const HttpFailure(409, 'SKU already exists.');
          rethrow;
        }
      }
      final result = await tx.execute(
        'INSERT INTO products (name, sku, category_id) VALUES (' +
            List.generate(3, (i) => dialect.parameter(i + 1)).join(', ') +
            ') ON CONFLICT (sku) DO NOTHING RETURNING *',
        parameters: [name!.trim(), sku!.trim(), categoryId],
      );
      if (result.rows.isEmpty)
        throw const HttpFailure(409, 'SKU already exists.');
      return Response.json(
        Product.fromRow(result.rows.single).toJson(),
        status: 201,
      );
    });
  }

  Future<Response> update(Request request) async {
    final id = _id(request);
    final input = Input(await request.json());
    final name = input.string('name', min: 1, max: 200);
    input.validate();
    // PATCH preserves SKU and category. Return the updated row while its
    // transaction still owns the update lock.
    return db.connection().transaction((tx) async {
      final repository = Product.model.using(tx);
      if (!await repository.update(id, {'name': name!.trim()})) {
        throw const HttpFailure(404, 'Product not found.');
      }
      final product = await repository.find(id);
      if (product == null) throw StateError('Updated product disappeared.');
      return Response.json(product.toJson());
    });
  }

  Future<Response> destroy(Request request) async {
    final deleted = await Product.model
        .using(db.connection())
        .delete(_id(request));
    if (!deleted) throw const HttpFailure(404, 'Product not found.');
    return Response.json(null, status: 204);
  }
}
