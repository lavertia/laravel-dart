import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/cors.dart';
import 'package:laravel_dart/config/identity.dart';
import 'package:laravel_dart/database/migrations.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/broadcast.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test(
    'optional CORS and bearer stream configuration defaults to disabled',
    () {
      final env = Environment({});
      expect(loadCors(env, local: false), isNull);
      expect(loadBearerBroadcast(env), isFalse);
      expect(
        () => loadBearerBroadcast(Environment({'API_BEARER_BROADCAST': 'yes'})),
        throwsFormatException,
      );
      expect(
        () => loadCors(Environment({'API_CORS_ORIGINS': '*'}), local: false),
        throwsArgumentError,
      );
      expect(
        () => loadCors(
          Environment({'API_CORS_ORIGINS': 'http://127.0.0.1:7357'}),
          local: false,
        ),
        throwsArgumentError,
      );
      expect(
        loadCors(
          Environment({'API_CORS_ORIGINS': 'http://127.0.0.1:7357'}),
          local: true,
        ),
        isA<CorsPolicy>(),
      );
      expect(() => createApp(bearerBroadcast: true), throwsFormatException);
    },
  );

  test(
    'cross-origin browser requests retain real authentication and abilities',
    () async {
      final database = DatabaseManager({
        'default': () => SqliteConnection(SqliteConfig(path: ':memory:')),
      });
      await createMigrator(database).migrate();
      final app = createApp(
        database: database,
        middleware: [
          CorsPolicy(origins: ['https://client.example.test']).middleware,
        ],
      );
      await app.container.make<IdentityService>().provision(
        'member@example.test',
        'a long test-only password',
      );
      final client = await TestClient.start(app);
      addTearDown(client.close);
      const origin = {'origin': 'https://client.example.test'};
      final preflight = await client.request(
        'OPTIONS',
        '/api/products',
        headers: {
          ...origin,
          'access-control-request-method': 'POST',
          'access-control-request-headers': 'authorization,content-type',
        },
      );
      expect(preflight.status, 204);
      final anonymous = await client.request(
        'GET',
        '/api/products',
        headers: origin,
      );
      expect(anonymous.status, 401);
      expect(anonymous.headers['access-control-allow-origin'], [
        'https://client.example.test',
      ]);
      final login = await client.request(
        'POST',
        '/api/identity/login',
        headers: origin,
        json: {
          'email': 'member@example.test',
          'password': 'a long test-only password',
        },
      );
      expect(login.status, 200);
      final token = (login.json() as Map)['token'] as String;
      final headers = {...origin, 'authorization': 'Bearer $token'};
      expect(
        (await client.request('GET', '/api/products', headers: headers)).status,
        200,
      );
      expect(
        (await client.request(
          'POST',
          '/api/products',
          headers: headers,
          json: {'name': 'Blocked', 'sku': 'BLOCKED'},
        )).status,
        403,
      );
      expect(
        (await client.request(
          'GET',
          '/api/broadcast/token/notifications',
          headers: headers,
        )).status,
        404,
      );
      expect(
        (await client.request(
          'POST',
          '/api/identity/logout',
          headers: headers,
        )).status,
        204,
      );
      expect(
        (await client.request('GET', '/api/products', headers: headers)).status,
        401,
      );
    },
  );

  test(
    'native notifications require bearer identity and recheck revocation',
    () async {
      final database = DatabaseManager({
        'default': () => SqliteConnection(SqliteConfig(path: ':memory:')),
      });
      await createMigrator(database).migrate();
      final app = createApp(database: database, bearerBroadcast: true);
      final identity = app.container.make<IdentityService>();
      final user = await identity.provision(
        'native@example.test',
        'a long native test password',
      );
      final bearer = await identity.login(
        'native@example.test',
        'a long native test password',
        peer: 'test-native',
      );
      final session = await identity.login(
        'native@example.test',
        'a long native test password',
        peer: 'test-session',
        kind: CredentialKind.session,
      );
      final server = await app.serve(port: 0);
      addTearDown(app.shutdown);
      final endpoint =
          'ws://127.0.0.1:${server.port}/api/broadcast/token/notifications';
      await expectLater(
        WebSocket.connect(endpoint),
        throwsA(isA<WebSocketException>()),
      );
      await expectLater(
        WebSocket.connect(
          endpoint,
          headers: {'cookie': 'ld_session_dev=${session.token.plaintext}'},
        ),
        throwsA(isA<WebSocketException>()),
      );
      final socket = await WebSocket.connect(
        endpoint,
        headers: {'authorization': 'Bearer ${bearer.token.plaintext}'},
      );
      final messages = <Object?>[];
      final done = Completer<void>();
      socket.listen(
        (event) => messages.add(jsonDecode(event as String)),
        onDone: done.complete,
      );
      final hub = app.container.make<BroadcastHub>();
      expect(
        await hub.publish('user:${user.id + 1}', 'notice', {'id': 'other'}),
        0,
      );
      expect(await hub.publish('user:${user.id}', 'notice', {'id': 'own'}), 1);
      await identity.revoke(bearer.token.plaintext, CredentialKind.bearer);
      expect(
        await hub.publish('user:${user.id}', 'notice', {'id': 'revoked'}),
        0,
      );
      await done.future.timeout(const Duration(seconds: 3));
      expect(messages, [
        {
          'event': 'notice',
          'data': {'id': 'own'},
        },
      ]);
      expect(socket.closeCode, 1008);
    },
  );
}
