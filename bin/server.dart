import 'dart:io';

import 'package:laravel_dart/app.dart';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080');
  if (port == null || port < 1 || port > 65535) {
    throw ArgumentError('PORT must be an integer between 1 and 65535.');
  }
  final address = InternetAddress.tryParse(
      Platform.environment['HOST'] ?? '127.0.0.1');
  if (address == null) throw ArgumentError('HOST must be a numeric IP.');
  final server = await createApp().serve(address: address, port: port);
  stdout.writeln('Listening on ' + address.address + ':' + server.port.toString());
}
