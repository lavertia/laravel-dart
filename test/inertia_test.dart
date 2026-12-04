import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/routes/inertia.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test('Inertia page navigation, deferred reload and stylesheet have protocol responses', () async {
    final client = await TestClient.start(
      createApp(
        config: AppConfig(environment: 'testing'),
        inertiaDemo: InertiaDemo('export {};', 'v1', stylesheet: 'body{}'),
      ),
    );
    addTearDown(client.close);
    final initial = await client.request(
      'GET',
      '/inertia',
      headers: {'x-inertia': 'true'},
    );
    final page = initial.json() as Map;
    expect(page['component'], 'Home');
    expect(page['deferredProps'], {
      'default': ['capabilities'],
    });
    expect((page['props'] as Map).containsKey('capabilities'), false);
    final deferred = await client.request(
      'GET',
      '/inertia',
      headers: {
        'x-inertia': 'true',
        'x-inertia-partial-component': 'Home',
        'x-inertia-partial-data': 'capabilities',
      },
    );
    expect(
      ((deferred.json() as Map)['props'] as Map)['capabilities'],
      contains('Deferred props'),
    );
    expect((await client.request('GET', '/assets/app.css')).body, 'body{}');
    expect((await client.request('GET', '/inertia/form')).status, 200);
  });

  test('demo form validates origin and redirects to GET without storing personal data', () async {
    final client = await TestClient.start(
      createApp(
        config: AppConfig(environment: 'testing'),
        inertiaDemo: InertiaDemo('export {};', 'v1'),
      ),
    );
    addTearDown(client.close);
    final badOrigin = await client.request(
      'POST',
      '/inertia/form',
      headers: {'origin': 'https://evil.test', 'x-inertia': 'true'},
      json: {'name': 'Ada'},
    );
    expect(badOrigin.status, 403);
    final noOrigin = await client.request(
      'POST',
      '/inertia/form',
      headers: {'x-inertia': 'true'},
      json: {'name': 'Ada'},
    );
    expect(noOrigin.status, 403);
    final headers = {'origin': 'http://127.0.0.1:8080', 'x-inertia': 'true'};
    final invalid = await client.request(
      'POST',
      '/inertia/form',
      headers: headers,
      json: {'name': ''},
    );
    expect(invalid.status, 303);
    expect(invalid.headers['location'], ['/inertia/form?invalid=name']);
    final errorPage = await client.request(
      'GET',
      '/inertia/form?invalid=name',
      headers: {'x-inertia': 'true'},
    );
    expect(((errorPage.json() as Map)['props'] as Map)['errors'], {
      'name': 'Enter a name between 2 and 80 characters.',
    });
    final valid = await client.request(
      'POST',
      '/inertia/form',
      headers: headers,
      json: {'name': 'Private Name'},
    );
    expect(valid.status, 303);
    expect(valid.headers['location'], ['/inertia/form?saved=1']);
    expect(valid.body, isNot(contains('Private Name')));
    final savedPage = await client.request(
      'GET',
      '/inertia/form?saved=1',
      headers: {'x-inertia': 'true'},
    );
    expect(((savedPage.json() as Map)['props'] as Map)['saved'], true);
    expect(((savedPage.json() as Map)['props'] as Map)['errors'], isEmpty);
  });

  test('demo stays disabled outside local/testing configuration', () async {
    final client = await TestClient.start(
      createApp(
        config: AppConfig(environment: 'production'),
        inertiaDemo: InertiaDemo('export {};', 'v1'),
      ),
    );
    addTearDown(client.close);
    expect((await client.request('GET', '/inertia')).status, 404);
    expect(
      () => InertiaDemo('export {};', 'v1', origin: 'http://evil.test'),
      throwsArgumentError,
    );
  });
}
