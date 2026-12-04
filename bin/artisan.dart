import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/database.dart';
import 'package:laravel_dart/config/cache.dart';
import 'package:laravel_dart/config/identity.dart';
import 'package:laravel_dart/config/queue.dart';
import 'package:laravel_dart/config/storage.dart';
import 'package:laravel_dart/config/mail.dart';
import 'package:laravel_dart/config/runtime.dart';
import 'package:laravel_dart/routes/auth.dart';
import 'package:laravel_dart/routes/inertia.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/laravel.dart';

Future<void> main(List<String> arguments) async {
  try {
    final env = Environment.load();
    final config = AppConfig.fromEnvironment(env);
    final database = loadDatabase(env);
    final local = demoAuthEnabled(config);
    final mail = loadMail(env, local: local);
    final identityMailUrl = env.get('AUTH_MAIL_URL');
    final inertia = await loadInertiaDemo(env, local: local);
    final demoSchedule = env.string('QUEUE_DEMO_SCHEDULE', fallback: 'false');
    if (demoSchedule != 'true' && demoSchedule != 'false') throw const FormatException('QUEUE_DEMO_SCHEDULE must be true or false.');
    final app = createApp(
      config: config, database: database, queueStore: loadQueue(env, database),
      storage: loadStorage(env, local: local),
      mailTransport: mail, identityMailUrl: identityMailUrl,
      runtime: loadRuntime(env), inertiaDemo: inertia,
      sessionConfig: loadSessionConfig(env, config), cacheStore: loadCache(env),
    );
    exitCode = await createConsole(app, enableDemoSchedule: demoSchedule == 'true').run(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 2;
  } on ArgumentError {
    stderr.writeln('Invalid application configuration.');
    exitCode = 2;
  } on FileSystemException {
    stderr.writeln('Unable to load environment configuration.');
    exitCode = 2;
  }
}
