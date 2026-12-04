import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/app.dart';
import 'package:laravel_dart/console.dart';

Future<void> main(List<String> arguments) async {
  try {
    final app = createApp(config: loadAppConfig());
    exitCode = await createConsole(app).run(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 2;
  } on FileSystemException {
    stderr.writeln('Unable to load environment configuration.');
    exitCode = 2;
  }
}
