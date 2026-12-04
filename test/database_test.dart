import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/database.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/cache.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test('database configuration is opt-in', () {
    expect(loadDatabase(Environment({})), isNull);
    expect(
      () => loadDatabase(Environment({'DB_CONNECTION': 'invalid'})),
      throwsFormatException,
    );
  });

  test('migration commands explain disabled database', () async {
    final errors = <String>[];
    expect(
      await createConsole(createApp(), error: errors.add).run(['migrate']),
      2,
    );
    expect(errors.single, contains('Database disabled'));
  });

  for (final driver in ['postgres', 'sqlite', 'mysql']) {
    group(
      'starter ' + driver + ' integration',
      () {
        late Directory temporary;
        setUp(() async {
          temporary = await Directory.systemTemp.createTemp('laravel_dart_db_');
        });
        tearDown(() => temporary.delete(recursive: true));
        DatabaseManager manager() {
          if (driver == 'sqlite') {
            return loadDatabase(
              Environment({
                'DB_CONNECTION': 'sqlite',
                'DB_SQLITE_PATH': temporary.path + '/test.sqlite',
              }),
            )!;
          }
          if (driver == 'mysql') {
            final e = Platform.environment;
            final database = e['MYSQL_DATABASE']!;
            if (!database.endsWith('_test'))
              throw StateError('Dedicated test DB required.');
            return loadDatabase(
              Environment({
                'DB_CONNECTION': 'mysql',
                'DB_HOST': e['MYSQL_HOST']!,
                'DB_PORT': e['MYSQL_PORT']!,
                'DB_DATABASE': database,
                'DB_USERNAME': e['MYSQL_USERNAME']!,
                'DB_PASSWORD': e['MYSQL_PASSWORD']!,
                'DB_SSL_MODE': 'verify-full',
                'DB_SSL_CA': e['MYSQL_SSL_CA']!,
              }),
            )!;
          }
          final config = PostgresConfig.fromEnvironment(
            Environment.load(path: null),
          );
          if (!config.database.endsWith('_test')) {
            throw StateError('Use a dedicated _test database.');
          }
          return DatabaseManager({'default': () => PostgresConnection(config)});
        }

        test(
          'migrate CLI, actual HTTP CRUD, duplicate SKU and rollback CLI',
          () async {
            final setup = manager();
            try {
              for (final table in [
                'notifications',
                'queue_jobs',
                'identity_challenges',
                'identity_users',
                'auth_sessions',
                'rate_limits',
              ]) {
                await setup.connection().execute(
                  'DROP TABLE IF EXISTS ' + table,
                );
              }
              await setup.connection().execute(
                'DROP TABLE IF EXISTS auth_tokens',
              );
              await setup.connection().execute('DROP TABLE IF EXISTS products');
              await setup.connection().execute(
                'DROP TABLE IF EXISTS categories',
              );
              await setup.connection().execute(
                'DROP TABLE IF EXISTS laravel_migrations',
              );
            } finally {
              await setup.close();
            }
            final output = <String>[];
            final config = AppConfig(environment: 'testing');
            expect(
              await createConsole(
                createApp(config: config, database: manager()),
                write: output.add,
              ).run(['migrate']),
              0,
            );
            expect(output.last, contains('0001_create_products'));
            expect(output.last, contains('0002_add_product_categories'));
            expect(output.last, contains('0003_create_auth_tokens'));
            expect(output.last, contains('0004_create_identity'));
            expect(output.last, contains('0005_create_auth_sessions'));
            expect(output.last, contains('0006_create_rate_limits'));
            expect(output.last, contains('0007_create_queue_jobs'));
            expect(output.last, contains('0008_create_notifications'));
            const password = 'starter integration password';
            for (final role in ['admin', 'member']) {
              expect(
                await createConsole(
                  createApp(config: config, database: manager()),
                  readPassword: () => password,
                  write: (_) {},
                ).run(['auth:create-user', role + '@example.test', role]),
                0,
              );
            }
            final issued = <String>[];
            expect(
              await createConsole(
                createApp(config: config, database: manager()),
                write: issued.add,
              ).run(['auth:issue-demo-token']),
              0,
            );
            final token = issued.single;
            expect(token, startsWith('ld_'));

            final client = await TestClient.start(
              createApp(config: config, database: manager()),
            );
            try {
              expect((await client.request('GET', '/api/auth/me')).status, 401);
              final authenticated = await client.request(
                'GET',
                '/api/auth/me',
                headers: {'authorization': 'Bearer ' + token},
              );
              expect(authenticated.status, 200);
              expect((authenticated.json() as Map)['subject'], 'demo');
              expect(
                (await client.request(
                  'GET',
                  '/api/auth/profile/another',
                  headers: {'authorization': 'Bearer ' + token},
                )).status,
                403,
              );
              expect(
                (await client.request('GET', '/api/products')).status,
                401,
              );
              expect(
                (await client.request(
                  'GET',
                  '/api/products',
                  headers: {'authorization': 'Bearer ' + token},
                )).status,
                401,
              );
              final login = await client.request(
                'POST',
                '/api/identity/login',
                json: {'email': 'admin@example.test', 'password': password},
              );
              expect(login.status, 200);
              final adminToken = (login.json() as Map)['token'] as String;
              final member = await client.request(
                'POST',
                '/api/identity/login',
                json: {'email': 'member@example.test', 'password': password},
              );
              expect(member.status, 200);
              final memberToken = (member.json() as Map)['token'] as String;
              final memberHeaders = {'authorization': 'Bearer ' + memberToken};
              expect(
                (await client.request(
                  'GET',
                  '/api/products',
                  headers: memberHeaders,
                )).status,
                200,
              );
              expect(
                (await client.request(
                  'POST',
                  '/api/categories',
                  headers: memberHeaders,
                  json: {'name': 'Denied'},
                )).status,
                403,
              );
              final session = await client.request(
                'POST',
                '/api/identity/session/login',
                headers: {'origin': 'http://127.0.0.1:8080'},
                json: {'email': 'admin@example.test', 'password': password},
              );
              expect(session.status, 200);
              final cookie = session.headers['set-cookie']!.single
                  .split(';')
                  .first;
              final csrf = (session.json() as Map)['csrf_token'] as String;
              expect(
                (await client.request(
                  'GET',
                  '/api/identity/session/me',
                  headers: {'cookie': cookie},
                )).status,
                200,
              );
              expect(
                (await client.request(
                  'POST',
                  '/api/identity/session/logout',
                  headers: {
                    'cookie': cookie,
                    'origin': 'http://127.0.0.1:8080',
                  },
                )).status,
                403,
              );
              expect(
                (await client.request(
                  'POST',
                  '/api/identity/session/logout',
                  headers: {
                    'cookie': cookie,
                    'origin': 'http://127.0.0.1:8080',
                    'x-csrf-token': csrf,
                  },
                )).status,
                204,
              );

              Future<TestResponse> authorized(
                String method,
                String path, {
                Object? json,
              }) => client.request(
                method,
                path,
                json: json,
                headers: {'authorization': 'Bearer ' + adminToken},
              );
              final category = await authorized(
                'POST',
                '/api/categories',
                json: {'name': 'Furniture'},
              );
              expect(category.status, 201);
              final categoryId = (category.json() as Map)['id'];
              final created = await authorized(
                'POST',
                '/api/products',
                json: {'name': 'Desk', 'sku': 'D-1', 'category_id': categoryId},
              );
              expect(
                (await authorized(
                  'POST',
                  '/api/products',
                  json: {
                    'name': 'Invalid',
                    'sku': 'D-2',
                    'category_id': 999999,
                  },
                )).status,
                422,
              );
              expect(created.status, 201);
              final product = created.json() as Map;
              final id = product['id'];
              expect(
                await authorized(
                  'POST',
                  '/api/products',
                  json: {'name': 'Other', 'sku': 'D-1'},
                ).then((r) => r.status),
                409,
              );
              final list = await authorized('GET', '/api/products?per_page=1');
              expect(list.status, 200);
              expect((list.json() as Map)['total'], 1);
              final listed =
                  ((list.json() as Map)['data'] as List).single as Map;
              expect(listed['category'], {
                'id': categoryId,
                'name': 'Furniture',
              });
              expect(
                (await authorized(
                  'PATCH',
                  '/api/products/' + id.toString(),
                  json: {'name': 'Desk updated'},
                )).status,
                200,
              );
              final show = await authorized(
                'GET',
                '/api/products/' + id.toString(),
              );
              expect((show.json() as Map)['name'], 'Desk updated');
              expect((show.json() as Map)['category'], {
                'id': categoryId,
                'name': 'Furniture',
              });
              expect(
                (await authorized(
                  'DELETE',
                  '/api/products/' + id.toString(),
                )).status,
                204,
              );
              expect(
                (await authorized(
                  'GET',
                  '/api/products/' + id.toString(),
                )).status,
                404,
              );
              final competing = await Future.wait([
                authorized(
                  'POST',
                  '/api/products',
                  json: {'name': 'First', 'sku': 'RACE-1'},
                ),
                authorized(
                  'POST',
                  '/api/products',
                  json: {'name': 'Second', 'sku': 'RACE-1'},
                ),
              ]);
              expect(competing.map((r) => r.status).toList()..sort(), [
                201,
                409,
              ]);
              expect(
                ((await authorized('GET', '/api/products')).json()
                    as Map)['total'],
                1,
              );
              expect(
                (await authorized('POST', '/api/identity/logout')).status,
                204,
              );
              expect((await authorized('GET', '/api/products')).status, 401);
              expect(
                await createConsole(
                  createApp(config: config, database: manager()),
                  write: (_) {},
                ).run(['auth:revoke-demo-tokens']),
                0,
              );
              expect(
                (await client.request(
                  'GET',
                  '/api/auth/me',
                  headers: {'authorization': 'Bearer ' + token},
                )).status,
                401,
              );
            } finally {
              await client.close();
            }
            expect(
              await createConsole(
                createApp(config: config, database: manager()),
                write: output.add,
                error: (_) {},
              ).run(['migrate:rollback']),
              2,
            );
            expect(
              await createConsole(
                createApp(config: config, database: manager()),
                write: output.add,
              ).run(['migrate:rollback', '--force']),
              0,
            );
            expect(output.last, contains('Rolled back'));
          },
        );
      },
      skip:
          (driver == 'postgres' &&
                  Platform.environment['RUN_POSTGRES_TESTS'] != '1') ||
              (driver == 'mysql' &&
                  Platform.environment['RUN_MYSQL_TESTS'] != '1')
          ? 'Requires dedicated database test instance.'
          : false,
    );
  }
  test('configured delivery adapter supports public registration, verification and reset', () async {
    final db = SqliteConnection(SqliteConfig(path: ':memory:'));
    final manager = DatabaseManager({'default': () => db});
    await const CreateAuthTokens().up(db);
    await const CreateIdentity().up(db);
    await const CreateAuthSessions().up(db);
    await const CreateRateLimits().up(db);
    final notices = <IdentityNotice>[];
    final client = await TestClient.start(
      createApp(
        database: manager,
        identityDelivery: (notice) async {
          notices.add(notice);
        },
      ),
    );
    addTearDown(client.close);
    const email = 'registered@example.test';
    const password = 'registered test password';
    const verified = 'verified new test password';
    const reset = 'reset another test password';
    final registered = await client.request(
      'POST',
      '/api/identity/register',
      json: {'email': email, 'password': password, 'role': 'admin'},
    );
    expect(registered.status, 202);
    expect(registered.body, isNot(contains(notices.single.token)));
    final verification = await client.request(
      'POST',
      '/api/identity/verify',
      json: {'token': notices.single.token, 'password': verified},
    );
    expect(verification.status, 204);
    final login = await client.request(
      'POST',
      '/api/identity/login',
      json: {'email': email, 'password': verified},
    );
    expect(login.status, 200);
    expect(((login.json() as Map)['user'] as Map)['role'], 'member');
    final token = (login.json() as Map)['token'] as String;
    final forgot = await client.request(
      'POST',
      '/api/identity/password/forgot',
      json: {'email': email},
    );
    expect(forgot.status, 202);
    expect(forgot.body, isNot(contains(notices.last.token)));
    expect(
      (await client.request(
        'POST',
        '/api/identity/password/reset',
        json: {'token': notices.last.token, 'password': reset},
      )).status,
      204,
    );
    expect(
      (await client.request(
        'GET',
        '/api/identity/me',
        headers: {'authorization': 'Bearer ' + token},
      )).status,
      401,
    );
    expect(
      (await client.request(
        'POST',
        '/api/identity/login',
        json: {'email': email, 'password': reset},
      )).status,
      200,
    );
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('memory cache probe and local CLI provisioning guard', () async {
    final output = <String>[];
    final app = createApp(cacheStore: MemoryCacheStore());
    expect(await createConsole(app, write: output.add).run(['cache:probe']), 0);
    expect(output.last, 'Cache probe passed.');
    expect(
      await createConsole(
        createApp(config: AppConfig(environment: 'production')),
        readPassword: () => throw StateError('Must not read a password'),
        error: (_) {},
      ).run(['auth:create-user', 'admin@example.test', 'admin']),
      2,
    );
  });
}
