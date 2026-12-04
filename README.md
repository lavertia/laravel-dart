# Laravel Dart

Independent application starter for [Laravel Dart Framework](https://github.com/lavertia/laravel-dart-framework). Unofficial, experimental pre-alpha; not affiliated with Laravel.

Version 0.2.0-dev.1.

## Getting started

Requires Dart 3.6 or newer, Git and network access to resolve the pinned framework dependency.

    git clone https://github.com/lavertia/laravel-dart.git
    cd laravel-dart
    cp .env.example .env
    dart pub get
    dart run bin/artisan.dart serve

Process environment overrides .env. See [foundation configuration](https://github.com/lavertia/laravel-dart-framework/blob/97cd6aff6ab6d4188c96fabbbe06d9f039e3d9dd/docs/foundation.md). The default bind address is loopback. Do not expose this pre-alpha server to untrusted traffic.

## Artisan-style CLI

    dart run bin/artisan.dart help
    dart run bin/artisan.dart about
    dart run bin/artisan.dart route:list
    dart run bin/artisan.dart app:ping
    dart run bin/artisan.dart serve

The original bin/server.dart entrypoint still works. The default command is serve.

## Example requests

    curl http://127.0.0.1:8080/up
    curl http://127.0.0.1:8080/api/users/7
    curl -X POST http://127.0.0.1:8080/api/users -H 'Content-Type: application/json' -d '{"name":"Example","age":22}'

User endpoints are demonstrations only, not database-backed.

## Checks and native compilation

    dart analyze
    dart test
    dart compile exe bin/artisan.dart -o artisan
    ./artisan about
    ./artisan serve

The framework is pinned to a commit for reproducibility. Update it intentionally after framework CI and starter compatibility tests pass.
