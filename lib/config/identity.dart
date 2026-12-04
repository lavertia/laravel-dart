import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/laravel.dart';

import '../routes/auth.dart';

Roles appRoles() => Roles({
  'member': ['profile:read', 'products:read'],
  'admin': ['profile:read', 'products:read', 'products:write'],
}, defaultRole: 'member');

bool loadBearerBroadcast(Environment env) {
  final value = env.string('API_BEARER_BROADCAST', fallback: 'false');
  if (!['true', 'false'].contains(value)) {
    throw const FormatException('API_BEARER_BROADCAST must be true or false.');
  }
  return value == 'true';
}

SessionConfig? localSessionConfig(AppConfig config) {
  if (!demoAuthEnabled(config)) return null;
  final host = config.host == '::1' ? '[::1]' : config.host;
  return SessionConfig(
    'http://' + host + ':' + config.port.toString(),
    allowInsecureLoopback: true,
  );
}

SessionConfig? loadSessionConfig(Environment env, AppConfig config) {
  final origin = env.get('AUTH_ORIGIN');
  if (origin == null || origin.isEmpty) return localSessionConfig(config);
  try {
    return SessionConfig(
      origin,
      allowInsecureLoopback: demoAuthEnabled(config),
    );
  } on ArgumentError {
    throw const FormatException(
      'AUTH_ORIGIN must be a trusted HTTPS origin or local loopback origin.',
    );
  }
}
