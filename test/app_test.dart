import 'dart:convert';
import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late HttpClient client;

  setUp(() async {
    server = await createApp().serve(port: 0);
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await server.close(force: true);
  });

  Future<({int status, String body})> send(
    String method,
    String path, {
    String? body,
  }) async {
    final request = await client.openUrl(
      method,
      Uri.http('127.0.0.1:' + server.port.toString(), path),
    );
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(body);
    }
    final response = await request.close();
    return (
      status: response.statusCode,
      body: await utf8.decoder.bind(response).join(),
    );
  }

  test('health and routes', () async {
    expect(jsonDecode((await send('GET', '/up')).body), {'status': 'ok'});
    expect(jsonDecode((await send('GET', '/api/users/7')).body), {
      'id': 7,
      'demo': true,
    });
    expect(jsonDecode((await send('GET', '/api/users/me')).body), {
      'demo': true,
    });
    expect((await send('GET', '/api/users/invalid')).status, 404);
  });

  test('valid and invalid inputs', () async {
    expect(
      (await send(
        'POST',
        '/api/users',
        body: '{"name":"Example","age":22}',
      )).status,
      201,
    );
    expect(
      (await send('POST', '/api/users', body: '{"name":"","age":5}')).status,
      422,
    );
  });
}
