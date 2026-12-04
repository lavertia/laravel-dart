import 'dart:convert';
import 'dart:io';

import 'package:laravel_dart/app.dart';
import 'package:laravel_dart/app/jobs/demo_report.dart';
import 'package:laravel_dart/config/queue.dart';
import 'package:laravel_dart/console.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/storage.dart';
import 'package:test/test.dart';

void main() {
  test('queue configuration is explicit; auto uses SQL only with DB', () {
    expect(loadQueue(Environment({}), null), isNull);
    expect(
      () => loadQueue(Environment({'QUEUE_CONNECTION': 'database'}), null),
      throwsFormatException,
    );
    expect(
      () => loadQueue(Environment({'QUEUE_CONNECTION': 'invalid'}), null),
      throwsFormatException,
    );
  });

  test(
    'separate CLI application instances persist workflow and private file',
    () async {
      final root = await Directory.systemTemp.createTemp('ld-starter-jobs-');
      addTearDown(() => root.delete(recursive: true));
      final disk = LocalDisk(root.path + '/private');
      Application app() {
        final manager = DatabaseManager({
          'default': () =>
              SqliteConnection(SqliteConfig(path: root.path + '/jobs.sqlite')),
        });
        return createApp(
          config: AppConfig(environment: 'testing'),
          database: manager,
          queueStore: SqlQueueStore(() => manager.connection()),
          storage: StorageManager({'private': disk}),
        );
      }

      final output = <String>[];
      Future<int> run(List<String> args, {bool schedule = false}) =>
          createConsole(
            app(),
            write: output.add,
            enableDemoSchedule: schedule,
          ).run(args);
      expect(await run(['migrate']), 0);
      expect(await run(['storage:probe']), 0);
      expect(await run(['queue:demo', 'test-report']), 0);
      expect(await run(['queue:demo', 'test-report']), 0);
      expect(output.last, 'Already present: test-report');
      expect(await run(['queue:status', 'test-report']), 0);
      expect(output.last, 'test-report pending attempts=0');
      expect(await run(['queue:work', '--once']), 0);
      expect(output.last, 'Queue: completed');
      expect(await run(['queue:status', 'test-report']), 0);
      expect(output.last, 'test-report completed attempts=1');
      final bytes = await disk.get(await reportKey('test-report'));
      expect(jsonDecode(utf8.decode(bytes!)), {
        'id': 'test-report',
        'status': 'completed',
        'label': 'demo report',
      });
      expect(await run(['queue:work', '--once']), 0);
      expect(output.last, 'Queue: idle');
      expect(await run(['schedule:run']), 0);
      expect(output.last, 'Scheduled: 0');
      expect(await run(['schedule:run'], schedule: true), 0);
      expect(output.last, 'Scheduled: 1');
      expect(await run(['queue:work', '--once']), 0);
      expect(output.last, 'Queue: completed');
      expect(await run(['queue:failed']), 0);
      expect(await run(['migrate:rollback', '--force']), 0);
    },
  );
}
