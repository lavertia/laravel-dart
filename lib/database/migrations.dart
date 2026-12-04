import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/auth.dart';

import 'migrations/create_products.dart';
import 'migrations/add_product_categories.dart';

const appMigrations = <Migration>[
  CreateProducts(), AddProductCategories(), CreateAuthTokens(),
  CreateIdentity(), CreateAuthSessions(), CreateRateLimits(),
];

Migrator createMigrator(DatabaseManager manager) =>
    Migrator(manager.connection(), appMigrations);
