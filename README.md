# Laravel Dart

Independent, unofficial Laravel-inspired Dart backend starter. Experimental pre-alpha, not production ready. Framework pinned to a verified Git commit.

Version 0.11.0-dev.1; Dart >=3.10.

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

Keep the entire native bundle including lib assets. See [identity](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/identity.md), [cache](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/cache.md), [ORM](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/orm.md), [roadmap](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/roadmap.md). Generated migrations require explicit registration. No full IAM, MFA, email transport or security audit yet.

## Jobs, workflows and private storage

QUEUE_CONNECTION=auto uses SQL when a database is configured. QUEUE_CONNECTION=database explicitly selects SQL; redis selects a dedicated Redis connection with QUEUE_REDIS_HOST/PORT/TLS/USERNAME/PASSWORD/SSL_CA/NAMESPACE. Use an independent persistent, non-evicting Redis instance for durable jobs; do not assume a cache server is durable. QUEUE_NAME isolates job groups. Migrate adds queue_jobs without modifying the existing migration history.

    dart run bin/artisan.dart queue:demo report-1
    dart run bin/artisan.dart queue:work --once
    dart run bin/artisan.dart queue:status report-1
    dart run bin/artisan.dart queue:failed
    dart run bin/artisan.dart queue:retry FAILED_JOB_ID
    dart run bin/artisan.dart queue:prune

The demo is local/testing loopback only. It runs a two-step workflow and writes a deterministic JSON report to the private disk. Job ID is deduplicated while terminal records are retained. Configure STORAGE_PRIVATE_PATH and STORAGE_MAX_BYTES, ensure restrictive filesystem ownership/umask, keep outside web document root. No public upload/download endpoints.

    dart run bin/artisan.dart storage:probe

Run queue:work under a supervisor for continuous polling. Jobs are at-least-once; lease tokens fence stale writes, but handler side effects must be idempotent. No hard cancellation of Dart Futures. For a local scheduler example set QUEUE_DEMO_SCHEDULE=true and invoke schedule:run once per minute using an external cron/systemd timer. The demo is off by default. No missed-slot catch-up. Do not enable demo workflows in production; register your own handlers and schedules.

See [queues and workflows](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/queue.md) and [storage](https://github.com/lavertia/laravel-dart-framework/blob/aaa1e687fb93ba9618b377f061906b16218c5901/docs/storage.md). Cloud disks, streaming files, real mail transport and other Phase 5 modules remain planned.
