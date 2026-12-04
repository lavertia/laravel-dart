import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/database.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/laravel.dart';

Future<void> main(List<String> arguments) async {
  try {
    final env = Environment.load();
    final app = createApp(
      config: AppConfig.fromEnvironment(env),
      database: loadDatabase(env),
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
