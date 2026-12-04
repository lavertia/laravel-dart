import 'package:laravel_dart_framework/laravel.dart';

import 'app/providers/app_service_provider.dart';

Console createConsole(Application app, {
  void Function(String)? write,
  void Function(String)? error,
}) =>
    Console(app, write: write, error: error, commands: [
      ConsoleCommand('app:ping', 'Check the example service binding.', (ctx) {
        if (ctx.arguments.isNotEmpty) {
          ctx.error('app:ping takes no arguments.');
          return 2;
        }
        ctx.write(ctx.app.container.make<HealthService>().ping());
        return 0;
      }),
    ]);
