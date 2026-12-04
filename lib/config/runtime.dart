import 'dart:convert';
import 'dart:io';

import 'package:laravel_dart_framework/laravel.dart';

HttpRuntime loadRuntime(Environment env) {
  final log = env.string('HTTP_REQUEST_LOG', fallback: 'false');
  if (!['true', 'false'].contains(log)) throw const FormatException('HTTP_REQUEST_LOG must be true or false.');
  return HttpRuntime(
    maxConcurrentRequests: env.integer('HTTP_MAX_CONCURRENT', fallback: 256),
    bodyTimeout: Duration(milliseconds: env.integer('HTTP_BODY_TIMEOUT_MS', fallback: 15000)),
    onRequest: log == 'true' ? (event) => stdout.writeln(jsonEncode(event.toJson())) : null,
  );
}
