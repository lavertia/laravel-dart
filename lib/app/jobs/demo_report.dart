import 'dart:convert';

import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/queue.dart';
import 'package:laravel_dart_framework/storage.dart';

Future<String> reportKey(String id) async =>
    'reports/' + await sha256Hex(id) + '.json';

/// Deterministic local report example. Each step overwrites the same private
/// object with identical content when retried. No customer data or credentials.
Workflow demoReport(StorageDisk disk) => Workflow('demo-report', [
  WorkflowStep('prepare', (ctx, input, key) async {
    ctx.ensureActive();
    await disk.put(
      await reportKey(ctx.id),
      utf8.encode(
        jsonEncode({
          'id': ctx.id,
          'status': 'prepared',
          'label': input['label'],
        }),
      ),
    );
  }),
  WorkflowStep('publish', (ctx, input, key) async {
    ctx.ensureActive();
    final path = await reportKey(ctx.id);
    final existing = await disk.get(path);
    if (existing == null) throw StateError('Report missing.');
    final record = jsonDecode(utf8.decode(existing)) as Map;
    if (record['id'] != ctx.id) throw StateError('Report mismatch.');
    await disk.put(
      path,
      utf8.encode(
        jsonEncode({
          'id': ctx.id,
          'status': 'completed',
          'label': input['label'],
        }),
      ),
    );
  }),
]);
