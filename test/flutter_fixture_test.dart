@TestOn('vm && !windows')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

final class FixtureProcess {
  FixtureProcess(this.process, this.root, this.output);
  final Process process;
  final Directory root;
  final File output;
  final List<String> messages = [];
  int? exitCode;

  static Future<FixtureProcess> start({
    int port = 0,
    bool preexisting = false,
  }) async {
    final root = await Directory.systemTemp.createTemp(
      'fixture-lifecycle-test-',
    );
    final output = File('${root.path}/fixture.json');
    if (preexisting) await output.writeAsString('preserve-existing-file');
    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        'run',
        'tool/flutter_fixture.dart',
        '--port',
        '$port',
        '--output',
        output.path,
      ],
      environment: {'TMPDIR': root.path},
    );
    final fixture = FixtureProcess(process, root, output);
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(fixture.messages.add);
    process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(fixture.messages.add);
    unawaited(process.exitCode.then((code) => fixture.exitCode = code));
    addTearDown(() async {
      if (fixture.exitCode == null) {
        process.kill(ProcessSignal.sigkill);
        await process.exitCode.timeout(const Duration(seconds: 3));
      }
      if (await root.exists()) await root.delete(recursive: true);
    });
    return fixture;
  }

  Future<void> waitFor(bool Function() predicate) async {
    final clock = Stopwatch()..start();
    while (!predicate()) {
      if (exitCode != null || clock.elapsed > const Duration(seconds: 25)) {
        // Do not print the generated configuration or credentials on failure.
        throw StateError(
          'Fixture failed to reach its expected lifecycle state.',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<int> stop() async {
    process.kill(ProcessSignal.sigterm);
    return process.exitCode.timeout(const Duration(seconds: 20));
  }

  Future<void> expectClean() async {
    expect(await output.exists(), isFalse);
    expect(
      await root
          .list()
          .where(
            (entry) =>
                entry is Directory &&
                entry.path
                    .split(Platform.pathSeparator)
                    .last
                    .startsWith('laravel-flutter-fixture-'),
          )
          .toList(),
      isEmpty,
    );
  }
}

void main() {
  test(
    'exclusive creation never overwrites or removes a preexisting output file',
    () async {
      final fixture = await FixtureProcess.start(preexisting: true);
      expect(
        await fixture.process.exitCode.timeout(const Duration(seconds: 25)),
        1,
      );
      expect(await fixture.output.readAsString(), 'preserve-existing-file');
    },
    timeout: const Timeout(Duration(seconds: 35)),
  );

  test('SIGTERM during startup removes the newly owned output file', () async {
    final fixture = await FixtureProcess.start();
    await fixture.waitFor(() => fixture.output.existsSync());
    expect(await fixture.stop(), 0);
    await fixture.expectClean();
  }, timeout: const Timeout(Duration(seconds: 35)));

  test(
    'ready fixture has private credentials and cleans its database on stop',
    () async {
      final fixture = await FixtureProcess.start();
      await fixture.waitFor(
        () => fixture.messages.any(
          (line) => line.startsWith('Fixture ready at '),
        ),
      );
      final config = jsonDecode(await fixture.output.readAsString()) as Map;
      expect(
        config.keys,
        containsAll([
          'API_BASE_URL',
          'TEST_ADMIN_PASSWORD',
          'TEST_MEMBER_PASSWORD',
        ]),
      );
      expect((await fixture.output.stat()).mode & 0x1ff, 0x180);
      final http = HttpClient();
      try {
        final response = await (await http.getUrl(
          Uri.parse('${config['API_BASE_URL']}/up'),
        )).close();
        expect(response.statusCode, 200);
        await response.drain<void>();
      } finally {
        http.close(force: true);
      }
      for (final key in ['TEST_ADMIN_PASSWORD', 'TEST_MEMBER_PASSWORD']) {
        expect(
          fixture.messages.join('\n').contains(config[key] as String),
          isFalse,
        );
      }
      expect(await fixture.stop(), 0);
      await fixture.expectClean();
    },
    timeout: const Timeout(Duration(seconds: 40)),
  );

  test(
    'bind failure after migrations removes owned output and database',
    () async {
      final occupied = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(occupied.close);
      final fixture = await FixtureProcess.start(port: occupied.port);
      expect(
        await fixture.process.exitCode.timeout(const Duration(seconds: 25)),
        1,
      );
      await fixture.expectClean();
    },
    timeout: const Timeout(Duration(seconds: 35)),
  );

  test('a shutdown timeout still deletes credentials and the temporary database', () async {
    final fixture = await FixtureProcess.start();
    await fixture.waitFor(
      () =>
          fixture.messages.any((line) => line.startsWith('Fixture ready at ')),
    );
    final config = jsonDecode(await fixture.output.readAsString()) as Map;
    final origin = Uri.parse(config['API_BASE_URL'] as String);
    final socket = await Socket.connect(origin.host, origin.port);
    addTearDown(socket.destroy);
    socket.write(
      'POST /api/identity/login HTTP/1.1\r\nHost: ${origin.host}\r\nContent-Type: application/json\r\nContent-Length: 1000\r\n\r\n{',
    );
    await socket.flush();
    // An accepted request with an unfinished body remains active during drain.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await fixture.stop(), 1);
    await fixture.expectClean();
  }, timeout: const Timeout(Duration(seconds: 45)));
}
