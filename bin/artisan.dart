import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/database.dart';
import 'package:laravel_dart/config/cache.dart';
import 'package:laravel_dart/config/identity.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/laravel.dart';

Future<void> main(List<String> arguments) async {
  try {
    final env = Environment.load();
    final config = AppConfig.fromEnvironment(env);
    final app = createApp(
      config: config, database: loadDatabase(env),
      sessionConfig: loadSessionConfig(env, config), cacheStore: loadCache(env),
    );
    exitCode = await createConsole(app).run(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 2;
  } on FileSystemException {
    stderr.writeln('Unable to load environment configuration.');
    exitCode = 2;
  }
}
