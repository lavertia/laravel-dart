import 'dart:io';

import 'package:laravel_dart/bootstrap.dart';
import 'package:laravel_dart/config/runtime.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/laravel.dart';

Future<void> main(List<String> arguments) async {
  try {
    final env = Environment.load();
    final config = AppConfig.fromEnvironment(env);
    final command = arguments.isEmpty ? 'serve' : arguments.first;
    if (command == 'serve') {
      if (arguments.length > 1) {
        stderr.writeln(
          'serve takes no arguments. Configure HTTP_WORKERS in the environment.',
        );
        exitCode = 2;
        return;
      }
      final server = await ServerSupervisor.start(
        factory: createConfiguredApp,
        config: loadSupervisorConfig(env, config),
        metrics: loadMetricsConfig(env),
      );
      stdout.writeln(
        'Listening on ${config.host}:${server.port} with ${server.workerCount} worker(s).',
      );
      exit(await server.runUntilSignal());
    }
    final demoSchedule = env.string('QUEUE_DEMO_SCHEDULE', fallback: 'false');
    if (demoSchedule != 'true' && demoSchedule != 'false') {
      throw const FormatException('QUEUE_DEMO_SCHEDULE must be true or false.');
    }
    final app = await createConfiguredApp();
    exitCode = await createConsole(
      app,
      enableDemoSchedule: demoSchedule == 'true',
    ).run(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exit(2);
  } on ArgumentError {
    stderr.writeln('Invalid application configuration.');
    exit(2);
  } on FileSystemException {
    stderr.writeln('Unable to load application configuration or assets.');
    exit(2);
  } catch (_) {
    stderr.writeln('Application startup or shutdown failed.');
    exit(1);
  }
}
