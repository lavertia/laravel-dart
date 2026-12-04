import 'package:laravel_dart_framework/laravel.dart';

final class HealthService {
  const HealthService();

  String ping() => 'pong';
}

final class AppServiceProvider extends ServiceProvider {
  const AppServiceProvider();

  @override
  void register(Container container, AppConfig config) {
    container.singleton<HealthService>((_) => const HealthService());
  }
}
