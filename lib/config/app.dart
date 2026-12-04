import 'package:laravel_dart_framework/laravel.dart';

AppConfig loadAppConfig({String? path = '.env'}) =>
    AppConfig.fromEnvironment(Environment.load(path: path));
