import 'dart:io';
import 'dart:convert';

import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/storage.dart';
import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/generators.dart';
import 'package:laravel_dart_framework/laravel.dart';

import 'app/providers/app_service_provider.dart';
import 'app/jobs/demo_report.dart';
import 'database/migrations.dart';
import 'routes/auth.dart';

Console createConsole(
  Application app, {
  void Function(String)? write,
  void Function(String)? error,
  String? Function()? readPassword,
  bool enableDemoSchedule = false,
}) => Console(
  app,
  write: write,
  error: error,
  commands: [
    ...GeneratorCommands().commands,
    if (app.container.has<QueueStore>())
      ..._queueCommands(app, enableDemoSchedule),
    ConsoleCommand(
      'storage:probe',
      'Verify the configured private disk with a temporary object.',
      (ctx) async {
        if (ctx.arguments.isNotEmpty) return 2;
        final disk = ctx.app.container.make<StorageManager>().disk();
        final key = 'probe/' + jobRandomId() + '.txt';
        try {
          await disk.put(key, utf8.encode('ok'));
          if (utf8.decode((await disk.get(key))!) != 'ok')
            throw StateError('Storage probe failed.');
        } finally {
          await disk.delete(key);
        }
        ctx.write('Storage probe passed.');
        return 0;
      },
    ),
    ConsoleCommand(
      'auth:create-user',
      'Provision a verified local account: email role (password via stdin).',
      (ctx) async {
        if (ctx.arguments.length != 2 || !demoAuthEnabled(ctx.app.config)) {
          ctx.error(
            'Use auth:create-user email role in local/testing on loopback.',
          );
          return 2;
        }
        final container = ctx.app.container;
        if (!container.has<IdentityService>()) {
          ctx.error('Configure a database and migrate first.');
          return 2;
        }
        final identity = container.make<IdentityService>();
        if (!identity.roles.contains(ctx.arguments[1])) {
          ctx.error('Unknown role. Use member or admin.');
          return 2;
        }
        final password = (readPassword ?? _readPassword)();
        if (password == null) {
          ctx.error('Password input required.');
          return 2;
        }
        final account = await identity.provision(
          ctx.arguments[0],
          password,
          role: ctx.arguments[1],
        );
        ctx.write('Created user: ' + account.id.toString());
        return 0;
      },
    ),
    ConsoleCommand(
      'auth:prune',
      'Remove expired rate limit buckets and auth proofs/credentials.',
      (ctx) async {
        if (ctx.arguments.isNotEmpty) return _invalidArguments(ctx);
        final manager = _database(ctx);
        if (manager == null) return 2;
        final identity = ctx.app.container.make<IdentityService>();
        var removed = await identity.limiter.pruneExpired();
        final now = DateTime.now().millisecondsSinceEpoch;
        for (final table in [
          'auth_tokens',
          'auth_sessions',
          'identity_challenges',
        ]) {
          removed += await QueryBuilder(manager.connection(), table)
              .where('expires_at_ms', now, comparison: Comparison.lessOrEqual)
              .delete();
        }
        ctx.write('Removed expired rows: ' + removed.toString());
        return 0;
      },
    ),
    ConsoleCommand(
      'cache:probe',
      'Verify configured cache backend using an isolated expiring test key.',
      (ctx) async {
        if (ctx.arguments.isNotEmpty) return _invalidArguments(ctx);
        final cache = ctx.app.container.make<CacheRepository>();
        final key =
            'probe:' +
            secureBytes(16)
                .map((b) => b.toRadixString(16).padLeft(2, '0'))
                .join();
        try {
          await cache.put(key, 'ok', const Duration(seconds: 30));
          if (await cache.get(key) != 'ok')
            throw StateError('Cache probe failed.');
        } finally {
          await cache.forget(key);
        }
        ctx.write('Cache probe passed.');
        return 0;
      },
    ),
    ConsoleCommand('app:ping', 'Check the example service binding.', (ctx) {
      if (ctx.arguments.isNotEmpty) {
        ctx.error('app:ping takes no arguments.');
        return 2;
      }
      ctx.write(ctx.app.container.make<HealthService>().ping());
      return 0;
    }),
    ConsoleCommand(
      'auth:issue-demo-token',
      'Issue a local-only demo token (one-time output).',
      (ctx) async {
        if (ctx.arguments.isNotEmpty || !demoAuthEnabled(ctx.app.config)) {
          ctx.error(
            'Demo tokens require local/testing environment and loopback binding.',
          );
          return 2;
        }
        final manager = _database(ctx);
        if (manager == null) return 2;
        final token = await TokenService(SqlTokenStore(manager.connection()))
            .issue('demo', ['profile:read'], ttl: const Duration(minutes: 30));
        ctx.write(token.plaintext);
        return 0;
      },
    ),
    ConsoleCommand('auth:revoke-demo-tokens', 'Revoke all local demo tokens.', (
      ctx,
    ) async {
      if (ctx.arguments.isNotEmpty || !demoAuthEnabled(ctx.app.config)) {
        ctx.error(
          'Demo tokens require local/testing environment and loopback binding.',
        );
        return 2;
      }
      final manager = _database(ctx);
      if (manager == null) return 2;
      final count = await TokenService(SqlTokenStore(manager.connection()))
          .revokeSubject('demo');
      ctx.write('Revoked: ' + count.toString());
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
      ctx.write(
        applied.isEmpty
            ? 'Nothing to migrate.'
            : 'Applied: ' + applied.join(', '),
      );
      return 0;
    }),
    ConsoleCommand('migrate:status', 'Show registered migration status.', (
      ctx,
    ) async {
      final manager = _database(ctx);
      if (manager == null) return 2;
      if (ctx.arguments.isNotEmpty) return _invalidArguments(ctx);
      for (final migration in await createMigrator(manager).status()) {
        ctx.write(
          (migration.applied ? '[applied] ' : '[pending] ') + migration.name,
        );
      }
      return 0;
    }),
    ConsoleCommand(
      'migrate:rollback',
      'Roll back the latest migration batch (--force required).',
      (ctx) async {
        final manager = _database(ctx);
        if (manager == null) return 2;
        if (ctx.arguments.length != 1 || ctx.arguments.single != '--force') {
          ctx.error('Rollback requires --force and can destroy data.');
          return 2;
        }
        final names = await createMigrator(manager).rollback();
        ctx.write(
          names.isEmpty
              ? 'Nothing to roll back.'
              : 'Rolled back: ' + names.join(', '),
        );
        return 0;
      },
    ),
  ],
);

bool _validForce(List<String> args) =>
    args.isEmpty || (args.length == 1 && args.single == '--force');

int _invalidArguments(CommandContext ctx) {
  ctx.error('Invalid migration command arguments.');
  return 2;
}

DatabaseManager? _database(CommandContext ctx) {
  final container = ctx.app.container;
  if (!container.has<DatabaseManager>()) {
    ctx.error(
      'Database disabled. Set DB_CONNECTION=postgres, sqlite or mysql.',
    );
    return null;
  }
  return container.make<DatabaseManager>();
}

String? _readPassword() {
  if (!stdin.hasTerminal) return stdin.readLineSync();
  final oldEcho = stdin.echoMode;
  stderr.write('Password (minimum 15 characters): ');
  try {
    stdin.echoMode = false;
    return stdin.readLineSync();
  } finally {
    stdin.echoMode = oldEcho;
    stderr.writeln();
  }
}

List<ConsoleCommand> _queueCommands(Application app, bool enableDemoSchedule) {
  final disk = app.container.make<StorageManager>().disk();
  final workflow = demoReport(disk);
  final local = demoAuthEnabled(app.config);
  return [
    ...QueueCommands(
      {if (local) workflow.name: workflow.handle},
      schedules: [
        if (local && enableDemoSchedule)
          ScheduledJob(
            'demo-report',
            const Duration(minutes: 1),
            workflow.name,
            workflow.job({'label': 'scheduled demo'}).data,
          ),
      ],
    ).commands,
    ConsoleCommand(
      'queue:demo',
      'Enqueue a local-only private report workflow: ID.',
      (ctx) async {
        if (!local || ctx.arguments.length != 1) return 2;
        final id = QueueRules.id(ctx.arguments.single);
        final queue = ctx.app.container.make<QueueStore>();
        final added = await queue.dispatch(
          workflow.job({'label': 'demo report'}, id: id),
        );
        ctx.write(added ? 'Dispatched: ' + id : 'Already present: ' + id);
        return 0;
      },
    ),
    ConsoleCommand(
      'queue:status',
      'Inspect job state and attempt count; no payload.',
      (ctx) async {
        if (ctx.arguments.length != 1) return 2;
        final record = await ctx.app.container.make<QueueStore>().inspect(
          ctx.arguments.single,
        );
        if (record == null) {
          ctx.error('Job not found.');
          return 1;
        }
        ctx.write(
          record.id +
              ' ' +
              record.state.name +
              ' attempts=' +
              record.attempts.toString(),
        );
        return 0;
      },
    ),
  ];
}
