import 'dart:io';

import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/inertia.dart';
import 'package:laravel_dart_framework/laravel.dart';

final class InertiaDemo {
  InertiaDemo(this.javascript, String version)
      : inertia = Inertia(version: version, asset: '/assets/app.js');
  final String javascript;
  final Inertia inertia;

  void register(Router router) {
    router.get('/inertia', (request) => inertia.render(request, 'Home', {'message': 'Laravel Dart'}));
    router.get('/inertia/about', (request) => inertia.render(request, 'About', {'message': 'Inertia integration'}));
    router.get('/assets/app.js', (_) => Response.text(javascript)
        .withHeader('content-type', 'application/javascript; charset=utf-8'));
  }
}

Future<InertiaDemo?> loadInertiaDemo(Environment env, {required bool local}) async {
  final enabled = env.string('INERTIA_DEMO', fallback: 'false');
  if (!['true', 'false'].contains(enabled)) throw const FormatException('INERTIA_DEMO must be true or false.');
  if (enabled == 'false') return null;
  if (!local) throw const FormatException('Inertia demo is local/testing loopback only.');
  final asset = File('public/assets/app.js');
  if (!await asset.exists() || await asset.length() > 4194304) {
    throw const FormatException('Build the Inertia demo with npm install and npm run build.');
  }
  final source = await asset.readAsString();
  return InertiaDemo(source, await sha256Hex(source));
}
