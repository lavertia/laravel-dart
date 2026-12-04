import 'dart:io';

import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/inertia.dart';
import 'package:laravel_dart_framework/laravel.dart';

/// Loopback-only, stateless protocol example. The form validates input but does
/// not create accounts or persist personal data. Real forms require IdentityGuard
/// plus session-bound CSRF and an application-owned error/flash session store.
final class InertiaDemo {
  InertiaDemo(
    this.javascript,
    String version, {
    this.stylesheet = '',
    this.origin = 'http://127.0.0.1:8080',
  }) : inertia = Inertia(
         version: version,
         asset: '/assets/app.js',
         stylesheets: stylesheet.isEmpty ? const [] : const ['/assets/app.css'],
         shared: {
           'app': {'name': 'Laravel Dart', 'environment': 'Local demo'},
         },
       ) {
    final uri = Uri.tryParse(origin);
    if (uri == null ||
        uri.scheme != 'http' ||
        !['127.0.0.1', 'localhost', '::1'].contains(uri.host) ||
        uri.userInfo.isNotEmpty ||
        uri.origin != origin) {
      throw ArgumentError(
        'The Inertia demo requires an exact loopback origin.',
      );
    }
  }

  final String javascript;
  final String stylesheet;
  final String origin;
  final Inertia inertia;

  void register(Router router) {
    router.get(
      '/inertia',
      (request) => inertia.render(request, 'Home', {
        'message': 'Laravel Dart',
        'serverTime': Inertia.lazy(
          (_) => DateTime.now().toUtc().toIso8601String(),
        ),
        'capabilities': Inertia.defer(
          (_) async => [
            'Server routing',
            'React navigation',
            'Deferred props',
            'Partial reloads',
            'Validation redirects',
          ],
        ),
      }),
    );
    router.get(
      '/inertia/about',
      (request) =>
          inertia.render(request, 'About', {'message': 'Inertia integration'}),
    );
    router.get(
      '/inertia/form',
      (request) => inertia.render(
        request,
        'Form',
        {'saved': request.uri.queryParameters['saved'] == '1'},
        errors: request.uri.queryParameters['invalid'] == 'name'
            ? const {'name': 'Enter a name between 2 and 80 characters.'}
            : const {},
      ),
    );
    router.post('/inertia/form', (request) async {
      if (request.header('origin') != origin || !inertia.isInertia(request)) {
        throw const HttpFailure(403, 'Invalid form origin.');
      }
      final input = await request.json();
      final name = input['name'];
      if (name is! String ||
          name.trim().length < 2 ||
          name.trim().length > 80 ||
          name.contains(RegExp(r'[\x00-\x1f]'))) {
        return inertia.redirect('/inertia/form?invalid=name');
      }
      return inertia.redirect('/inertia/form?saved=1');
    });
    router.get(
      '/assets/app.js',
      (_) => Response.text(javascript)
          .withHeader('content-type', 'application/javascript; charset=utf-8'),
    );
    if (stylesheet.isNotEmpty) {
      router.get(
        '/assets/app.css',
        (_) =>
            Response.text(stylesheet)
                .withHeader('content-type', 'text/css; charset=utf-8'),
      );
    }
  }
}

Future<InertiaDemo?> loadInertiaDemo(
  Environment env, {
  required bool local,
}) async {
  final enabled = env.string('INERTIA_DEMO', fallback: 'false');
  if (!['true', 'false'].contains(enabled)) {
    throw const FormatException('INERTIA_DEMO must be true or false.');
  }
  if (enabled == 'false') return null;
  if (!local)
    throw const FormatException('Inertia demo is local/testing loopback only.');
  final asset = File('public/assets/app.js');
  if (!await asset.exists() || await asset.length() > 4194304) {
    throw const FormatException(
      'Build the Inertia demo with npm ci and npm run build.',
    );
  }
  final css = File('public/assets/app.css');
  if (!await css.exists() || await css.length() > 1048576) {
    throw const FormatException(
      'Build the Inertia stylesheet with npm run build.',
    );
  }
  final source = await asset.readAsString();
  final styles = await css.readAsString();
  final config = AppConfig.fromEnvironment(env);
  final origin = Uri(
    scheme: 'http',
    host: config.host,
    port: config.port,
  ).origin;
  return InertiaDemo(
    source,
    await sha256Hex('$source\n$styles'),
    stylesheet: styles,
    origin: origin,
  );
}
