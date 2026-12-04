# Laravel Dart

Independent, unofficial Laravel-inspired Dart backend starter. Experimental pre-alpha, not production ready. Framework pinned to a verified Git commit.

Version 0.9.0-dev.1; Dart >=3.10.

## Quick start

    git clone https://github.com/lavertia/laravel-dart.git
    cd laravel-dart
    cp .env.example .env
    dart pub get

For a local persistent SQLite example set DB_CONNECTION=sqlite in .env. Alternatively use PostgreSQL with the existing compose.yaml, or MySQL 8.4 with its own database and verified TLS. Run:

    dart run bin/artisan.dart migrate
    dart run bin/artisan.dart auth:create-user admin@example.test admin
    dart run bin/artisan.dart serve

The provisioning command is deliberately restricted to local/testing on loopback, reads the password from stdin without terminal echo, and requires at least 15 characters. No default passwords or public admin registration. Never put passwords in shell arguments or logs.

## Identity

POST /api/identity/login with JSON email/password; use the returned opaque token in Authorization: Bearer TOKEN. GET /api/identity/me returns the current account. POST /api/identity/logout revokes the credential. POST /api/identity/password/change requires current_password and password; all older credentials become invalid. Password reset and email verification use single-use proofs and new passwords.

Browser session routes: POST /api/identity/session/login, GET /api/identity/session/me, POST /api/identity/session/logout and POST /api/identity/session/password/change. Configure AUTH_ORIGIN as an exact trusted HTTPS origin; local loopback HTTP is permitted only in local/testing. Send Origin and X-CSRF-Token on unsafe session requests. Browser sessions use distinct cookies and are not API bearer credentials.

Public register, resend and forgot endpoints are mounted only if a trusted IdentityDelivery callback is passed to createApp. The default starter deliberately has no mail transport and does not expose recovery proofs. Integrate a real mail adapter before enabling public registration. Verify endpoint and reset endpoint accept JSON token/password, not URL tokens. Demo token endpoints from 3A remain local-only and cannot access real account routes.

Roles: member can read the shared sample catalog; admin can read/write. All product/category endpoints now require real bearer authentication. This is a breaking change from earlier unauthenticated examples. The sample catalog is global, not tenant-isolated. Demo users endpoints are local-only. No production RBAC administration UI or tenant policy implementation.

    curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8080/api/products
    curl -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"name":"Desk","sku":"D-1"}' http://127.0.0.1:8080/api/products

Run auth:prune periodically to remove expired proof, credential and limiter rows.

## Database configuration

SQLite: DB_CONNECTION=sqlite, DB_SQLITE_PATH=database.sqlite (persistent, no Docker).
PostgreSQL: DB_CONNECTION=postgres, DB_PORT=5432; configure host/database/user/password and verified TLS outside loopback.
MySQL: DB_CONNECTION=mysql, DB_PORT=3306, DB_SSL_MODE=verify-full, DB_SSL_CA=/absolute/path/to/ca.pem. Use MySQL 8.4, InnoDB and a trusted TLS certificate.

    dart run bin/artisan.dart migrate:status
    dart run bin/artisan.dart migrate:rollback --force

Rollback can destroy data. MySQL DDL is nontransactional and dirty migrations require manual recovery. Do not edit applied migrations. See framework database documentation.

## Cache

Default CACHE_STORE=memory (isolate-local bounded LRU). Set CACHE_STORE=redis and REDIS_HOST, REDIS_PORT, REDIS_TLS=true, REDIS_PASSWORD, REDIS_SSL_CA and REDIS_NAMESPACE for a verified TLS Redis instance. Optionally REDIS_USERNAME for ACL. Never cache passwords, tokens, sessions or authorization decisions. Cache is not a durable queue.

    dart run bin/artisan.dart cache:probe

The probe writes and deletes a unique short-lived key and closes resources on shutdown. No cache flush command.

## Artisan and verification

    dart run bin/artisan.dart help
    dart run bin/artisan.dart about
    dart run bin/artisan.dart route:list
    dart run bin/artisan.dart make:model Customer customers
    dart run bin/artisan.dart make:migration CreateCustomers
    dart analyze
    dart test --concurrency=1
    dart build cli --target=bin/artisan.dart --output=build/artisan
    ./build/artisan/bundle/bin/artisan serve

Keep the entire native bundle including lib assets. See [identity](https://github.com/lavertia/laravel-dart-framework/blob/84ec1110eb21faac65fafd505a8e4feea7d9f4a9/docs/identity.md), [cache](https://github.com/lavertia/laravel-dart-framework/blob/84ec1110eb21faac65fafd505a8e4feea7d9f4a9/docs/cache.md), [ORM](https://github.com/lavertia/laravel-dart-framework/blob/84ec1110eb21faac65fafd505a8e4feea7d9f4a9/docs/orm.md), [roadmap](https://github.com/lavertia/laravel-dart-framework/blob/84ec1110eb21faac65fafd505a8e4feea7d9f4a9/docs/roadmap.md). Generated migrations require explicit registration. No full IAM, MFA, email transport, queues or security audit yet.
