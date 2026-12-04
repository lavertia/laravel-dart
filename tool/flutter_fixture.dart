import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/database/migrations.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

/// Disposable loopback-only fixture. Never reads .env or an existing database.
Future<void> main(List<String> arguments) async {
  final options = <String, String>{};
  for (var i = 0; i < arguments.length; i += 2) {
    if (i + 1 >= arguments.length ||
        !['--port', '--output', '--origin'].contains(arguments[i]) ||
        options.containsKey(arguments[i])) {
      stderr.writeln(
        'Usage: dart run tool/flutter_fixture.dart '
        '--output /new/private/config.json [--port 18090] '
        '[--origin http://127.0.0.1:7357]',
      );
      exitCode = 64;
      return;
    }
    options[arguments[i]] = arguments[i + 1];
  }
  final outputPath = options['--output'];
  final port = int.tryParse(options['--port'] ?? '18090');
  if (outputPath == null ||
      !outputPath.startsWith(Platform.pathSeparator) ||
      port == null ||
      port < 0 ||
      port > 65535) {
    stderr.writeln('Supply an absolute new output path and port 0–65535.');
    exitCode = 64;
    return;
  }
  final output = File(outputPath);
  final origin = options['--origin'] ?? 'http://127.0.0.1:7357';
  final cors = CorsPolicy(origins: [origin], allowLocalHttp: true);
  // Atomic exclusive creation refuses an existing file, including a symlink.
  await output.create(exclusive: true);
  Directory? temporary;
  Application? application;
  DatabaseManager? database;
  final stopped = Completer<void>();
  final signals = <StreamSubscription<ProcessSignal>>[];
  try {
    if (!Platform.isWindows) {
      final permissions = await Process.run('chmod', ['600', output.path]);
      if (permissions.exitCode != 0) {
        throw StateError('Could not protect fixture credentials.');
      }
    }
    temporary = await Directory.systemTemp.createTemp(
      'laravel-flutter-fixture-',
    );
    database = DatabaseManager({
      'default': () => SqliteConnection(
        SqliteConfig(path: '${temporary!.path}/fixture.sqlite'),
      ),
    });
    await createMigrator(database).migrate();
    application = createApp(
      config: AppConfig(environment: 'testing', port: port == 0 ? 18090 : port),
      database: database,
      middleware: [cors.middleware],
    );
    final identity = application.container.make<IdentityService>();
    final random = Random.secure();
    String password() =>
        base64UrlEncode(List.generate(32, (_) => random.nextInt(256)))
            .replaceAll('=', '');
    final adminPassword = password(), memberPassword = password();
    const adminEmail = 'flutter-admin@example.test';
    const memberEmail = 'flutter-member@example.test';
    await identity.provision(adminEmail, adminPassword, role: 'admin');
    await identity.provision(memberEmail, memberPassword, role: 'member');
    final server = await application.serve(
      address: InternetAddress.loopbackIPv4,
      port: port,
    );
    final config = {
      'API_BASE_URL': 'http://127.0.0.1:${server.port}',
      'ALLOW_INSECURE_LOOPBACK': true,
      'TEST_ADMIN_EMAIL': adminEmail,
      'TEST_ADMIN_PASSWORD': adminPassword,
      'TEST_MEMBER_EMAIL': memberEmail,
      'TEST_MEMBER_PASSWORD': memberPassword,
    };
    await output.writeAsString(jsonEncode(config), flush: true);
    for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
      signals.add(
        signal.watch().listen((_) {
          if (!stopped.isCompleted) stopped.complete();
        }),
      );
    }
    stdout.writeln('Fixture ready at ${config['API_BASE_URL']}');
    await stopped.future;
  } finally {
    for (final subscription in signals) {
      await subscription.cancel();
    }
    await application?.shutdown();
    await database?.close();
    if (await output.exists()) await output.delete();
    if (temporary != null && await temporary.exists()) {
      await temporary.delete(recursive: true);
    }
  }
}
