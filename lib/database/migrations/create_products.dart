import 'package:laravel_dart_framework/database.dart';

final class CreateProducts extends Migration {
  const CreateProducts();

  @override
  String get name => '0001_create_products';

  @override
  Future<void> up(DatabaseSession tx) async {
    await Schema(tx).create('products', (table) {
      table.id();
      // Keep historical PostgreSQL and SQLite schema intact.
      if (dialectOf(tx) == SqlDialect.mysql) {
        table.string('name', length: 200);
        table.string('sku', length: 64, unique: true);
      } else {
        table.text('name');
        table.text('sku', unique: true);
      }
    });
    await Schema(tx).index('products_name_idx', 'products', ['name']);
  }

  @override
  Future<void> down(DatabaseSession tx) => Schema(tx).drop('products');
}
