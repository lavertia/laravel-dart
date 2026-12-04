import 'package:laravel_dart_framework/laravel.dart';

/// Browser API access is opt-in; native clients do not require CORS.
CorsPolicy? loadCors(Environment environment, {required bool local}) {
  final origins = environment.string('API_CORS_ORIGINS', fallback: '').trim();
  if (origins.isEmpty) return null;
  return CorsPolicy(
    origins: origins.split(',').map((origin) => origin.trim()),
    allowLocalHttp: local,
  );
}
