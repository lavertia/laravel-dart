import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../../models/category.dart';

/// Local, unauthenticated ORM demonstration.
final class CategoryController {
  const CategoryController(this.db);
  final DatabaseManager db;

  Future<Response> index(Request request) async {
    final page = await Category.model
        .query(db.connection())
        .orderBy('id')
        .paginate(perPage: 100);
    return Response.json({
      'data': page.items.map((category) => category.toJson()).toList(),
      'total': page.total,
      'current_page': page.page,
      'per_page': page.perPage,
      'last_page': page.lastPage,
    });
  }

  Future<Response> store(Request request) async {
    final input = Input(await request.json());
    final name = input.string('name', min: 1, max: 200);
    input.validate();
    final category = await Category.model.using(db.connection()).create({
      'name': name!.trim(),
    });
    return Response.json(category.toJson(), status: 201);
  }
}
