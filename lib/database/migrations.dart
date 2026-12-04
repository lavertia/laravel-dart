import 'package:laravel_dart_framework/database.dart';

import 'migrations/create_products.dart';

const appMigrations = <Migration>[CreateProducts()];

Migrator createMigrator(DatabaseManager manager) =>
    Migrator(manager.connection(), appMigrations);
