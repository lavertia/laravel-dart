import 'package:laravel_dart/config/runtime.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:test/test.dart';

void main() {
  test('supervisor has bounded defaults and explicit worker configuration', () {
    final defaults = loadSupervisorConfig(Environment({}), AppConfig());
    expect(defaults.workers, 1);
    expect(defaults.shutdownTimeout, const Duration(seconds: 30));
    expect(
      loadSupervisorConfig(
        Environment({'HTTP_WORKERS': '2'}),
        AppConfig(),
      ).workers,
      2,
    );
    for (final value in ['0', '65', '-1', 'abc']) {
      expect(
        () => loadSupervisorConfig(
          Environment({'HTTP_WORKERS': value}),
          AppConfig(),
        ),
        throwsA(anything),
      );
    }
    expect(
      () => loadSupervisorConfig(
        Environment({'HTTP_SHUTDOWN_TIMEOUT_MS': '0'}),
        AppConfig(),
      ),
      throwsArgumentError,
    );
  });
  test('metrics are opt-in and bearer credentials are validated', () {
    expect(loadMetricsConfig(Environment({})), isNull);
    final metrics = loadMetricsConfig(
      Environment({
        'METRICS_PORT': '9090',
        'METRICS_TOKEN': '01234567890123456789012345678901',
      }),
    )!;
    expect(metrics.host, '127.0.0.1');
    expect(metrics.port, 9090);
    expect(
      () => loadMetricsConfig(
        Environment({'METRICS_PORT': '9090', 'METRICS_TOKEN': 'short'}),
      ),
      throwsArgumentError,
    );
  });
}
