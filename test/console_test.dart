import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test('starter CLI exposes routes and app service', () async {
    final output = <String>[];
    final errors = <String>[];
    final app = createApp(config: AppConfig(name: 'Starter test'));
    final cli = createConsole(app, write: output.add, error: errors.add);

    expect(await cli.run(['about']), 0);
    expect(output, contains('Application: Starter test'));
    expect(await cli.run(['route:list']), 0);
    expect(output.any((line) => line.contains('/api/users/{id}')), isTrue);
    expect(await cli.run(['app:ping']), 0);
    expect(output.last, 'pong');
    expect(errors, isEmpty);
  });

  test('configured app responds over real HTTP', () async {
    final client = await TestClient.start(createApp());
    addTearDown(client.close);
    final response = await client.request('GET', '/up');
    expect(response.status, 200);
    expect(response.json(), {'status': 'ok'});
    expect(response.headers['cache-control'], ['no-store']);
  });
}
