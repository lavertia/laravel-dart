import 'package:laravel_dart_framework/database.dart';

final class Product {
  const Product({required this.id, required this.name, required this.sku});
  final int id;
  final String name;
  final String sku;

  factory Product.fromRow(Row row) => Product(
      id: row['id'] as int, name: row['name'] as String, sku: row['sku'] as String);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'sku': sku};
}
