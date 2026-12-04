import 'package:laravel_dart_framework/database.dart';

import 'category.dart';

final class Product {
  const Product({
    required this.id,
    required this.name,
    required this.sku,
    this.categoryId,
  });

  final int id;
  final String name;
  final String sku;
  final int? categoryId;

  static final model = Model<Product>(
    table: 'products',
    decode: Product.fromRow,
    fillable: ['name', 'sku', 'category_id'],
  );

  static final category = BelongsTo<Product, Category>(
    Category.model,
    foreignKey: (product) => product.categoryId,
  );

  factory Product.fromRow(Row row) => Product(
    id: row['id'] as int,
    name: row['name'] as String,
    sku: row['sku'] as String,
    categoryId: row['category_id'] as int?,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'sku': sku,
    'category_id': categoryId,
  };
}
