# Laravel Dart

Independent application starter for [Laravel Dart Framework](https://github.com/lavertia/laravel-dart-framework). Unofficial, experimental pre-alpha; not affiliated with Laravel.

Version 0.7.0-dev.1.

## Getting started

Requires Dart 3.10 or newer, Git and network access to resolve the pinned framework dependency.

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
    dart build cli --target=bin/artisan.dart --output=build/artisan
    ./build/artisan/bundle/bin/artisan about
    ./build/artisan/bundle/bin/artisan serve

Distribute the whole bundle (including lib/ native assets).

The framework is pinned to a commit for reproducibility. Update it intentionally after framework CI and starter compatibility tests pass.

## Database (PostgreSQL)

The starter runs without a database by default. To use the example product API:

1. Copy .env.example to .env.
2. Set DB_CONNECTION=postgres and choose a local development password in DB_PASSWORD.
3. Start PostgreSQL: docker compose up -d --wait.
4. Run the migrations, then serve:

    dart run bin/artisan.dart migrate
    dart run bin/artisan.dart migrate:status
    dart run bin/artisan.dart serve

    curl http://127.0.0.1:8080/api/products
    curl -X POST http://127.0.0.1:8080/api/products -H 'Content-Type: application/json' -d '{"name":"Desk","sku":"D-1"}'

Products support GET list/detail, POST, PATCH name, DELETE, bounded pagination and atomic duplicate SKU rejection. These are unauthenticated local examples only. Never use them as production endpoints.

    dart run bin/artisan.dart migrate:rollback --force

Rollback deletes the latest migration batch (including product data). The --force flag is deliberately required. Use verify-full TLS outside local loopback; do not reuse example credentials. MySQL, transactional model observers and model/migration generators are now available.

See [database framework docs](https://github.com/lavertia/laravel-dart-framework/blob/f2b3f74f7dd529321c888a19b730e9080e27d18a/docs/database.md).

## ORM example

Run migrations after upgrading; the second migration adds nullable category_id to products and creates categories. Existing products remain valid.

    curl -X POST http://127.0.0.1:8080/api/categories -H 'Content-Type: application/json' -d '{"name":"Furniture"}'
    curl -X POST http://127.0.0.1:8080/api/products -H 'Content-Type: application/json' -d '{"name":"Desk","sku":"D-2","category_id":1}'
    curl http://127.0.0.1:8080/api/products

Use the returned category ID rather than assuming it is 1. Product list and detail include the nullable category relationship. Category list returns up to the first 100 rows; product pagination remains configurable. Product DELETE retains its existing hard-delete behavior; the framework separately supports opt-in soft deletes. Category assignment is optional on create; PATCH changes only the name. Rolling back the new migration drops categories and category assignments. Back up data before rollback.

See [ORM documentation](https://github.com/lavertia/laravel-dart-framework/blob/5801de0c1a82f1b88ad356f7e6f5ff472f41e84b/docs/orm.md).

## SQLite (no database server)

Copy .env.example to .env and set:

    DB_CONNECTION=sqlite
    DB_SQLITE_PATH=database.sqlite
    DB_SQLITE_BUSY_TIMEOUT_MS=5000

Use a persistent file because migration and server CLI commands are separate processes. The file and WAL/SHM sidecars are ignored by Git. Run:

    dart pub get
    dart run bin/artisan.dart migrate
    dart run bin/artisan.dart migrate:status
    dart run bin/artisan.dart serve

The same products/categories API is supported with SQLite or PostgreSQL. SQLite uses one dedicated worker isolate and serialized write transactions. Existing PostgreSQL users do not need to migrate to SQLite. Back up database files safely before rolling back. See [SQLite driver docs](https://github.com/lavertia/laravel-dart-framework/blob/70d9ba53570d1649ffadfd851becc41b27175da5/docs/sqlite.md).

## MySQL 8.4

Connect to an existing MySQL server with InnoDB, a trusted TLS server certificate and a dedicated database/user:

    DB_CONNECTION=mysql
    DB_PORT=3306
    DB_SSL_MODE=verify-full
    DB_SSL_CA=/absolute/path/to/ca.pem

Set DB_HOST, DB_DATABASE, DB_USERNAME and DB_PASSWORD as usual. The existing Compose file only provisions PostgreSQL. MySQL requires a separately provisioned server. Never disable TLS validation; caching_sha2_password should use TLS. Run the same migrate and serve commands. MySQL DDL commits implicitly; a failed migration leaves a dirty ledger that requires manual inspection/recovery. Do not blindly retry. See [MySQL docs](https://github.com/lavertia/laravel-dart-framework/blob/428bdcd34919846d912087007cbaefa8b7c10031/docs/mysql.md).

## Advanced ORM and generators

    dart run bin/artisan.dart make:model Customer customers
    dart run bin/artisan.dart make:migration CreateCustomers

Generated migrations are deliberately unimplemented until you define and explicitly register them. Existing files are not overwritten.

## Phase 3A local token authentication demonstration

Run migrations first, with APP_ENV=local or testing and HOST=127.0.0.1 (or ::1). Start the server in a separate terminal. The local Artisan command issues a short-lived opaque token for the fixed demo subject; it is not a login endpoint.

    TOKEN="$(dart run bin/artisan.dart auth:issue-demo-token)"
    curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8080/api/auth/me
    curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8080/api/auth/profile/demo
    dart run bin/artisan.dart auth:revoke-demo-tokens
    unset TOKEN

Do not log the token, commit it or use demo issuance for production. Missing/expired/revoked tokens return 401; a different profile subject returns 403. The demo route and CLI issuance are disabled for nonlocal environment or nonloopback config. Existing product endpoints remain unauthenticated examples. Password login, real account storage, distributed rate limits, browser sessions and CSRF are not implemented yet. See [auth docs](https://github.com/lavertia/laravel-dart-framework/blob/428bdcd34919846d912087007cbaefa8b7c10031/docs/auth.md).
