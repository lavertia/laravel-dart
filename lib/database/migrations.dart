import 'package:laravel_dart_framework/database.dart';

import 'migrations/create_products.dart';
import 'migrations/add_product_categories.dart';

const appMigrations = <Migration>[CreateProducts(), AddProductCategories()];

Migrator createMigrator(DatabaseManager manager) =>
    Migrator(manager.connection(), appMigrations);
