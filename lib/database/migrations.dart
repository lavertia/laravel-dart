import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/mail.dart';

import 'migrations/create_products.dart';
import 'migrations/add_product_categories.dart';

const appMigrations = <Migration>[
  CreateProducts(),
  AddProductCategories(),
  CreateAuthTokens(),
  CreateIdentity(),
  CreateAuthSessions(),
  CreateRateLimits(),
  CreateQueueJobs(),
  CreateNotifications(),
];

Migrator createMigrator(DatabaseManager manager) =>
    Migrator(manager.connection(), appMigrations);
