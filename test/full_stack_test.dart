import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/runtime.dart';
import 'package:laravel_dart/routes/inertia.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/mail.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test('configured mail delivery enables verified registration and recipient-scoped notifications', () async {
    final db = SqliteConnection(SqliteConfig(path: ':memory:'));
    final manager = DatabaseManager({'default': () => db});
    await const CreateAuthTokens().up(db);
    await const CreateIdentity().up(db);
    await const CreateAuthSessions().up(db);
    await const CreateRateLimits().up(db);
    await const CreateNotifications().up(db);
    final mail = MemoryMailTransport();
    final app = createApp(
      database: manager,
      mailTransport: mail,
      identityMailUrl: 'https://app.example.test/identity',
    );
    final other = await app.container.make<IdentityService>().provision(
      'other@example.test',
      'other long test password',
    );
    final client = await TestClient.start(app);
    addTearDown(client.close);
    const password = 'verified test password';
    final registered = await client.request(
      'POST',
      '/api/identity/register',
      json: {'email': 'recipient@example.test', 'password': password},
    );
    expect(registered.status, 202);
    final proof = RegExp(r'lc_[A-Za-z0-9_-]{43}')
        .firstMatch(mail.messages.single.text)!
        .group(0)!;
    expect(registered.body, isNot(contains(proof)));
    expect(
      (await client.request(
        'POST',
        '/api/identity/verify',
        json: {'token': proof, 'password': password},
      )).status,
      204,
    );
    final login = await client.request(
      'POST',
      '/api/identity/login',
      json: {'email': 'recipient@example.test', 'password': password},
    );
    expect(login.status, 200);
    final data = login.json() as Map;
    final recipient = 'user:' + (data['user'] as Map)['id'].toString();
    final channel = app.container.make<DatabaseChannel>();
    await channel.send(
      NotificationMessage(
        recipient: recipient,
        id: 'own-1',
        title: 'Own',
        body: 'Visible',
      ),
    );
    await channel.send(
      NotificationMessage(
        recipient: 'user:' + other.id.toString(),
        id: 'other-1',
        title: 'Other',
        body: 'Private',
      ),
    );
    final headers = {'authorization': 'Bearer ' + (data['token'] as String)};
    expect((await client.request('GET', '/api/notifications')).status, 401);
    final inbox = await client.request(
      'GET',
      '/api/notifications',
      headers: headers,
    );
    expect(inbox.status, 200);
    expect(((inbox.json() as Map)['data'] as List).length, 1);
    expect(inbox.body, isNot(contains('Private')));
    expect(
      (await client.request(
        'POST',
        '/api/notifications/other-1/read',
        headers: headers,
      )).status,
      404,
    );
    expect(
      (await client.request(
        'POST',
        '/api/notifications/own-1/read',
        headers: headers,
      )).status,
      204,
    );
    expect(await channel.unreadCount(recipient), 0);
    expect(await channel.unreadCount('user:' + other.id.toString()), 1);
  });

  test('Inertia demo opt-in and runtime environment configuration', () async {
    final runtime = loadRuntime(
      Environment({'HTTP_MAX_CONCURRENT': '2', 'HTTP_BODY_TIMEOUT_MS': '3000'}),
    );
    expect(runtime.maxConcurrentRequests, 2);
    expect(runtime.bodyTimeout, const Duration(seconds: 3));
    final demo = InertiaDemo('export {};', 'v1');
    final app = createApp(
      config: AppConfig(environment: 'testing'),
      runtime: runtime,
      inertiaDemo: demo,
    );
    final client = await TestClient.start(app);
    addTearDown(client.close);
    expect(
      (await client.request('GET', '/inertia')).body,
      contains('data-page'),
    );
    final page = await client.request(
      'GET',
      '/inertia/about',
      headers: {'x-inertia': 'true'},
    );
    expect((page.json() as Map)['component'], 'About');
    expect((await client.request('GET', '/assets/app.js')).body, 'export {};');
  });
}
