import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

import 'app/providers/app_service_provider.dart';
import 'database/migrations.dart';

Console createConsole(Application app, {
  void Function(String)? write,
  void Function(String)? error,
}) =>
    Console(app, write: write, error: error, commands: [
      ConsoleCommand('app:ping', 'Check the example service binding.', (ctx) {
        if (ctx.arguments.isNotEmpty) {
          ctx.error('app:ping takes no arguments.');
          return 2;
        }
        ctx.write(ctx.app.container.make<HealthService>().ping());
        return 0;
      }),
      ConsoleCommand('migrate', 'Run pending database migrations.', (ctx) async {
        final manager = _database(ctx);
        if (manager == null) return 2;
        if (!_validForce(ctx.arguments)) return _invalidArguments(ctx);
        if (ctx.app.config.environment != 'local' &&
            ctx.app.config.environment != 'testing' &&
            !ctx.arguments.contains('--force')) {
          ctx.error('Use --force to migrate outside local/testing.');
          return 2;
        }
        final applied = await createMigrator(manager).migrate();
        ctx.write(applied.isEmpty ? 'Nothing to migrate.' : 'Applied: ' + applied.join(', '));
        return 0;
      }),
      ConsoleCommand('migrate:status', 'Show registered migration status.', (ctx) async {
        final manager = _database(ctx);
        if (manager == null) return 2;
        if (ctx.arguments.isNotEmpty) return _invalidArguments(ctx);
        for (final migration in await createMigrator(manager).status()) {
          ctx.write((migration.applied ? '[applied] ' : '[pending] ') + migration.name);
        }
        return 0;
      }),
      ConsoleCommand('migrate:rollback', 'Roll back the latest migration batch (--force required).', (ctx) async {
        final manager = _database(ctx);
        if (manager == null) return 2;
        if (ctx.arguments.length != 1 || ctx.arguments.single != '--force') {
          ctx.error('Rollback requires --force and can destroy data.');
          return 2;
        }
        final names = await createMigrator(manager).rollback();
        ctx.write(names.isEmpty ? 'Nothing to roll back.' : 'Rolled back: ' + names.join(', '));
        return 0;
      }),
    ]);

bool _validForce(List<String> args) =>
    args.isEmpty || (args.length == 1 && args.single == '--force');

int _invalidArguments(CommandContext ctx) {
  ctx.error('Invalid migration command arguments.');
  return 2;
}

DatabaseManager? _database(CommandContext ctx) {
  final container = ctx.app.container;
  if (!container.has<DatabaseManager>()) {
    ctx.error('Database disabled. Set DB_CONNECTION=postgres or sqlite.');
    return null;
  }
  return container.make<DatabaseManager>();
}
