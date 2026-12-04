import 'package:laravel_dart_framework/database.dart';

final class AddProductCategories extends Migration {
  const AddProductCategories();

  @override
  String get name => '0002_add_product_categories';

  @override
  Future<void> up(DatabaseSession tx) async {
    await Schema(tx).create('categories', (table) {
      table.id();
      table.text('name');
    });
    await tx.execute('ALTER TABLE products ADD COLUMN category_id BIGINT '
        'REFERENCES categories(id) ON DELETE RESTRICT');
    await Schema(tx).index('products_category_idx', 'products', ['category_id']);
  }

  @override
  Future<void> down(DatabaseSession tx) async {
    await tx.execute('ALTER TABLE products DROP COLUMN category_id');
    await Schema(tx).drop('categories');
  }
}
