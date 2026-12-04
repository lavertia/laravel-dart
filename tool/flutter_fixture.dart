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
  var result = 1;
  try {
    result = await _run(arguments);
  } catch (_) {
    stderr.writeln('Fixture configuration or startup failed.');
  }
  // A cleanup timeout cannot forcibly cancel a Dart future or its worker.
  // Finish bounded cleanup first, then terminate this dedicated fixture process.
  exit(result);
}

final class _Stopped implements Exception {
  const _Stopped();
}

Future<int> _run(List<String> arguments) async {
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
      return 64;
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
    return 64;
  }
  final output = File(outputPath);
  final origin = options['--origin'] ?? 'http://127.0.0.1:7357';
  final cors = CorsPolicy(origins: [origin], allowLocalHttp: true);
  var ownsOutput = false;
  var result = 0;
  Directory? temporary;
  Application? application;
  DatabaseManager? database;
  final stopped = Completer<void>();
  final signals = <StreamSubscription<ProcessSignal>>[];
  void checkStopped() {
    if (stopped.isCompleted) throw const _Stopped();
  }

  try {
    // Install before the first owned resource is created. A signal during an
    // asynchronous create is observed immediately after ownership is recorded.
    for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
      signals.add(
        signal.watch().listen((_) {
          if (!stopped.isCompleted) stopped.complete();
        }),
      );
    }
    checkStopped();
    // Atomic exclusive creation refuses an existing file, including a symlink.
    await output.create(exclusive: true);
    ownsOutput = true;
    checkStopped();
    if (!Platform.isWindows) {
      final permissions = await Process.run('chmod', ['600', output.path]);
      if (permissions.exitCode != 0) {
        throw StateError('Could not protect fixture credentials.');
      }
    }
    checkStopped();
    temporary = await Directory.systemTemp.createTemp(
      'laravel-flutter-fixture-',
    );
    checkStopped();
    database = DatabaseManager({
      'default': () => SqliteConnection(
        SqliteConfig(path: '${temporary!.path}/fixture.sqlite'),
      ),
    });
    await createMigrator(database).migrate();
    checkStopped();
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
    checkStopped();
    await identity.provision(memberEmail, memberPassword, role: 'member');
    checkStopped();
    final server = await application.serve(
      address: InternetAddress.loopbackIPv4,
      port: port,
    );
    checkStopped();
    final config = {
      'API_BASE_URL': 'http://127.0.0.1:${server.port}',
      'ALLOW_INSECURE_LOOPBACK': true,
      'TEST_ADMIN_EMAIL': adminEmail,
      'TEST_ADMIN_PASSWORD': adminPassword,
      'TEST_MEMBER_EMAIL': memberEmail,
      'TEST_MEMBER_PASSWORD': memberPassword,
    };
    await output.writeAsString(jsonEncode(config), flush: true);
    checkStopped();
    stdout.writeln('Fixture ready at ${config['API_BASE_URL']}');
    await stopped.future;
  } on _Stopped {
    // Interruption during startup is a normal, fully cleaned-up stop.
  } catch (_) {
    stderr.writeln(
      'Fixture startup failed. Use a new writable output path and an available loopback port.',
    );
    result = 1;
  } finally {
    Future<void> cleanup(
      Future<void> Function() action,
      Duration timeout,
    ) async {
      try {
        await action().timeout(timeout);
      } catch (_) {
        result = 1;
        stderr.writeln('A fixture cleanup operation failed.');
      }
    }

    // Delete owned credentials first. Cleanup of a server/provider may fail or
    // time out, and must never skip removal of the configuration or temp tree.
    if (ownsOutput) {
      await cleanup(() async {
        if (await output.exists()) await output.delete();
      }, const Duration(seconds: 2));
    }
    if (application != null) {
      await cleanup(
        () => application!.shutdown(timeout: const Duration(seconds: 5)),
        const Duration(seconds: 6),
      );
    }
    if (database != null) {
      await cleanup(database.close, const Duration(seconds: 5));
    }
    final ownedTemporary = temporary;
    if (ownedTemporary != null) {
      await cleanup(() async {
        if (await ownedTemporary.exists())
          await ownedTemporary.delete(recursive: true);
      }, const Duration(seconds: 5));
    }
    // Keep handlers installed throughout cleanup so a second ordinary stop
    // signal cannot interrupt deletion of owned fixture resources.
    for (final subscription in signals) {
      await cleanup(subscription.cancel, const Duration(seconds: 1));
    }
  }
  return result;
}
