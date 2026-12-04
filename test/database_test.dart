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

  for (final driver in ['postgres', 'sqlite']) {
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
      final config = PostgresConfig.fromEnvironment(Environment.load(path: null));
      if (!config.database.endsWith('_test')) {
        throw StateError('Use a dedicated _test database.');
      }
      return DatabaseManager({'default': () => PostgresConnection(config)});
    }

    test('migrate CLI, actual HTTP CRUD, duplicate SKU and rollback CLI', () async {
      final setup = manager();
      try {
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

      final client = await TestClient.start(createApp(config: config, database: manager()));
      try {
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
      } finally {
        await client.close();
      }
      expect(await createConsole(createApp(config: config, database: manager()),
          write: output.add, error: (_) {}).run(['migrate:rollback']), 2);
      expect(await createConsole(createApp(config: config, database: manager()),
          write: output.add).run(['migrate:rollback', '--force']), 0);
      expect(output.last, contains('Rolled back'));
    });
    }, skip: driver == 'postgres' && Platform.environment['RUN_POSTGRES_TESTS'] != '1'
        ? 'Requires dedicated PostgreSQL test database.' : false);
  }
}
