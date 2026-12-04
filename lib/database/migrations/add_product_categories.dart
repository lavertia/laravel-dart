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
    if (dialectOf(tx) == SqlDialect.mysql) {
      await tx.execute(
        'ALTER TABLE products ADD COLUMN category_id BIGINT NULL, '
        'ADD CONSTRAINT products_category_fk FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT',
      );
    } else {
      final type = dialectOf(tx) == SqlDialect.sqlite ? 'INTEGER' : 'BIGINT';
      await tx.execute(
        'ALTER TABLE products ADD COLUMN category_id ' +
            type +
            ' REFERENCES categories(id) ON DELETE RESTRICT',
      );
    }
    await Schema(tx)
        .index('products_category_idx', 'products', ['category_id']);
  }

  @override
  Future<void> down(DatabaseSession tx) async {
    // SQLite requires removing dependent indexes before DROP COLUMN.
    if (dialectOf(tx) == SqlDialect.mysql) {
      await tx.execute(
        'ALTER TABLE products DROP FOREIGN KEY products_category_fk',
      );
      await tx.execute('DROP INDEX products_category_idx ON products');
    } else if (dialectOf(tx) == SqlDialect.sqlite) {
      await tx.execute('DROP INDEX products_category_idx');
    }
    await tx.execute('ALTER TABLE products DROP COLUMN category_id');
    await Schema(tx).drop('categories');
  }
}
