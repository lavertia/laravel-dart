# Laravel Dart

Independent application starter for [Laravel Dart Framework](https://github.com/lavertia/laravel-dart-framework). Unofficial, experimental pre-alpha; not affiliated with Laravel.

## Getting started

Requires Dart 3.6 or newer, Git and network access to resolve the pinned framework dependency.

    git clone https://github.com/lavertia/laravel-dart.git
    cd laravel-dart
    dart pub get
    dart run bin/server.dart

    curl http://127.0.0.1:8080/up
    curl http://127.0.0.1:8080/api/users/7
    curl -X POST http://127.0.0.1:8080/api/users -H 'Content-Type: application/json' -d '{"name":"Example","age":22}'

User endpoints are demonstrations only, not database-backed.

Set PORT in the environment to change the port. Default binding is loopback. HOST accepts a numeric IP address; do not expose this pre-alpha server to untrusted traffic.

## Checks

    dart analyze
    dart test
    dart compile exe bin/server.dart -o server

Framework version is pinned to a commit for reproducibility; update intentionally after framework CI and starter compatibility tests pass.
