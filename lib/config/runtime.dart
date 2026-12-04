import 'dart:convert';
import 'dart:io';

import 'package:laravel_dart_framework/laravel.dart';

HttpRuntime loadRuntime(Environment env) {
  final log = env.string('HTTP_REQUEST_LOG', fallback: 'false');
  if (!['true', 'false'].contains(log))
    throw const FormatException('HTTP_REQUEST_LOG must be true or false.');
  return HttpRuntime(
    maxConcurrentRequests: env.integer('HTTP_MAX_CONCURRENT', fallback: 256),
    bodyTimeout: Duration(
      milliseconds: env.integer('HTTP_BODY_TIMEOUT_MS', fallback: 15000),
    ),
    onRequest: log == 'true'
        ? (event) => stdout.writeln(jsonEncode(event.toJson()))
        : null,
  );
}

SupervisorConfig loadSupervisorConfig(Environment env, AppConfig app) =>
    SupervisorConfig(
      host: app.host,
      port: app.port,
      workers: env.integer('HTTP_WORKERS', fallback: 1),
      startupTimeout: Duration(
        milliseconds: env.integer('HTTP_STARTUP_TIMEOUT_MS', fallback: 30000),
      ),
      shutdownTimeout: Duration(
        milliseconds: env.integer('HTTP_SHUTDOWN_TIMEOUT_MS', fallback: 30000),
      ),
    );

MetricsConfig? loadMetricsConfig(Environment env) {
  if (env.get('METRICS_PORT') == null || env.get('METRICS_PORT')!.isEmpty)
    return null;
  return MetricsConfig(
    port: env.integer('METRICS_PORT', fallback: 9090),
    bearerToken: env.get('METRICS_TOKEN'),
  );
}
