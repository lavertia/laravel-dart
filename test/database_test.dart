import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/config/database.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/testing.dart';
import 'package:test/test.dart';

void main() {
  test('database configuration is opt-in', () {
    expect(loadDatabase(Environment({})), isNull);
    expect(() => loadDatabase(Environment({'DB_CONNECTION': 'invalid'})),
        throwsFormatException);
  });

  test('migration commands explain disabled database', () async {
    final errors = <String>[];
    expect(await createConsole(createApp(), error: errors.add).run(['migrate']), 2);
    expect(errors.single, contains('Database disabled'));
  });

  for (final driver in ['postgres', 'sqlite', 'mysql']) {
    group('starter ' + driver + ' integration', () {
    late Directory temporary;
    setUp(() async {
      temporary = await Directory.systemTemp.createTemp('laravel_dart_db_');
    });
    tearDown(() => temporary.delete(recursive: true));
    DatabaseManager manager() {
      if (driver == 'sqlite') {
        return loadDatabase(Environment({
          'DB_CONNECTION': 'sqlite',
          'DB_SQLITE_PATH': temporary.path + '/test.sqlite',
        }))!;
      }
      if (driver == 'mysql') {
        final e = Platform.environment;
        final database = e['MYSQL_DATABASE']!;
        if (!database.endsWith('_test')) throw StateError('Dedicated test DB required.');
        return loadDatabase(Environment({
          'DB_CONNECTION': 'mysql', 'DB_HOST': e['MYSQL_HOST']!,
          'DB_PORT': e['MYSQL_PORT']!, 'DB_DATABASE': database,
          'DB_USERNAME': e['MYSQL_USERNAME']!, 'DB_PASSWORD': e['MYSQL_PASSWORD']!,
          'DB_SSL_MODE': 'verify-full', 'DB_SSL_CA': e['MYSQL_SSL_CA']!,
        }))!;
      }
      final config = PostgresConfig.fromEnvironment(Environment.load(path: null));
      if (!config.database.endsWith('_test')) {
        throw StateError('Use a dedicated _test database.');
      }
      return DatabaseManager({'default': () => PostgresConnection(config)});
    }

    test('migrate CLI, actual HTTP CRUD, duplicate SKU and rollback CLI', () async {
      final setup = manager();
      try {
        await setup.connection().execute('DROP TABLE IF EXISTS auth_tokens');
        await setup.connection().execute('DROP TABLE IF EXISTS products');
        await setup.connection().execute('DROP TABLE IF EXISTS categories');
        await setup.connection().execute('DROP TABLE IF EXISTS laravel_migrations');
      } finally {
        await setup.close();
      }
      final output = <String>[];
      final config = AppConfig(environment: 'testing');
      expect(await createConsole(createApp(config: config, database: manager()),
          write: output.add).run(['migrate']), 0);
      expect(output.last, contains('0001_create_products'));
      expect(output.last, contains('0002_add_product_categories'));
      expect(output.last, contains('0003_create_auth_tokens'));
      final issued = <String>[];
      expect(await createConsole(createApp(config: config, database: manager()),
          write: issued.add).run(['auth:issue-demo-token']), 0);
      final token = issued.single;
      expect(token, startsWith('ld_'));

      final client = await TestClient.start(createApp(config: config, database: manager()));
      try {
        expect((await client.request('GET', '/api/auth/me')).status, 401);
        final authenticated = await client.request('GET', '/api/auth/me',
            headers: {'authorization': 'Bearer ' + token});
        expect(authenticated.status, 200);
        expect((authenticated.json() as Map)['subject'], 'demo');
        expect((await client.request('GET', '/api/auth/profile/another',
            headers: {'authorization': 'Bearer ' + token})).status, 403);
        final category = await client.request('POST', '/api/categories',
            json: {'name': 'Furniture'});
        expect(category.status, 201);
        final categoryId = (category.json() as Map)['id'];
        final created = await client.request('POST', '/api/products',
            json: {'name': 'Desk', 'sku': 'D-1', 'category_id': categoryId});
        expect((await client.request('POST', '/api/products',
            json: {'name': 'Invalid', 'sku': 'D-2', 'category_id': 999999})).status, 422);
        expect(created.status, 201);
        final product = created.json() as Map;
        final id = product['id'];
        expect(await client.request('POST', '/api/products',
            json: {'name': 'Other', 'sku': 'D-1'}).then((r) => r.status), 409);
        final list = await client.request('GET', '/api/products?per_page=1');
        expect(list.status, 200);
        expect((list.json() as Map)['total'], 1);
        final listed = ((list.json() as Map)['data'] as List).single as Map;
        expect(listed['category'], {'id': categoryId, 'name': 'Furniture'});
        expect((await client.request('PATCH', '/api/products/' + id.toString(),
            json: {'name': 'Desk updated'})).status, 200);
        final show = await client.request('GET', '/api/products/' + id.toString());
        expect((show.json() as Map)['name'], 'Desk updated');
        expect((show.json() as Map)['category'], {'id': categoryId, 'name': 'Furniture'});
        expect((await client.request('DELETE', '/api/products/' + id.toString())).status, 204);
        expect((await client.request('GET', '/api/products/' + id.toString())).status, 404);
        final competing = await Future.wait([
          client.request('POST', '/api/products', json: {'name': 'First', 'sku': 'RACE-1'}),
          client.request('POST', '/api/products', json: {'name': 'Second', 'sku': 'RACE-1'}),
        ]);
        expect(competing.map((r) => r.status).toList()..sort(), [201, 409]);
        expect(((await client.request('GET', '/api/products')).json() as Map)['total'], 1);
        expect(await createConsole(createApp(config: config, database: manager()),
            write: (_) {}).run(['auth:revoke-demo-tokens']), 0);
        expect((await client.request('GET', '/api/auth/me',
            headers: {'authorization': 'Bearer ' + token})).status, 401);
      } finally {
        await client.close();
      }
      expect(await createConsole(createApp(config: config, database: manager()),
          write: output.add, error: (_) {}).run(['migrate:rollback']), 2);
      expect(await createConsole(createApp(config: config, database: manager()),
          write: output.add).run(['migrate:rollback', '--force']), 0);
      expect(output.last, contains('Rolled back'));
    });
    }, skip: (driver == 'postgres' && Platform.environment['RUN_POSTGRES_TESTS'] != '1') ||
        (driver == 'mysql' && Platform.environment['RUN_MYSQL_TESTS'] != '1')
        ? 'Requires dedicated database test instance.' : false);
  }
}
