# Laravel Dart

## Optional Flutter support and Phase 6

Version 0.15.0-dev.1 adds optional exact-origin CORS and native bearer notification streams for the independently installed Flutter client. The existing Phase 6 runtime and Inertia support remain available with the standalone Dart SDK. Read the [Laravel Dart documentation](https://github.com/lavertia/laravel-dart-docs) for installation, macOS commands, API guides, deployment and reusable development prompts. This is an independent experimental project.

Verified application revision: [`253a1ce`](https://github.com/lavertia/laravel-dart/commit/253a1ceb283be313dac5d7f26a022e3c6fa7c6d9). [Linux CI](https://github.com/lavertia/laravel-dart/actions/runs/47308569352) passed 20 Dart tests, three-driver native integration checks and five Inertia browser tests against two native workers. [Phase 6 CI](https://github.com/lavertia/laravel-dart/actions/runs/47308569327) passed native and browser checks on both macOS architectures, plus non-root, read-only Docker operation and graceful SIGTERM.

Independent, unofficial Laravel-inspired Dart backend starter. Experimental pre-alpha, not production ready. Framework pinned to a verified Git commit.

Version 0.15.0-dev.1; Dart >=3.13.

## Optional Flutter application

With the Phase 7 CLI installed, run `laravel install:flutter --dry-run` inside this trusted starter, then `laravel install:flutter`. The command creates a new `flutter_app` containing the example and its optional source packages. It requires Flutter only for this explicit operation and refuses an existing destination. Your backend files and API behavior remain unchanged. Run `flutter pub get`, `flutter analyze`, and `flutter test` inside the generated directory.

The generated catalog uses real `/api/identity`, `/api/products`, `/api/categories` and `/api/notifications` routes. Admins can write products; members can read. Browser tokens live only in memory; supported native clients use the operating system secure store. Native signing/Keychain Sharing must be configured for your application. See [the example guide](https://github.com/lavertia/laravel-dart-framework/tree/main/examples/flutter_catalog) for platform setup and limits.

For Flutter Web at `http://127.0.0.1:7357`, set `API_CORS_ORIGINS=http://127.0.0.1:7357` before starting the backend. Configure every trusted browser origin that accesses `/api`, including your session-based UI where applicable. Origins are exact, comma-separated and HTTPS outside local/testing. CORS defaults to disabled and never grants browser cookie credentials. Native clients do not need CORS.

Set `API_BEARER_BROADCAST=true` only when native live notifications are required. It mounts `/api/broadcast/token/notifications`, authenticates the bearer token, chooses the account channel on the server and checks revocation before each publication. A configured database and trusted `AUTH_ORIGIN` are required outside local/testing. Cookie-only access is rejected. Tokens never belong in URLs; events are worker-local and have no replay guarantee. Flutter Web uses the authenticated HTTP inbox.

The default `flutter_app/` directory is excluded from backend analysis and has its own Flutter checks. If you choose a different nested destination, explicitly exclude that independent package from the backend analyzer or place it outside the starter. Do not introduce Flutter into the backend pubspec.

`tool/flutter_fixture.dart` creates a disposable loopback API for integration testing. It never reads `.env` or an existing database, generates test accounts, writes a new private configuration file, and cleans up on graceful termination. Use the example's integration guide; never ship the fixture's credentials in an application build.

## Quick start

    git clone https://github.com/lavertia/laravel-dart.git
    cd laravel-dart
    cp .env.example .env
    dart pub get --enforce-lockfile

For a local persistent SQLite example set DB_CONNECTION=sqlite in .env. Alternatively use PostgreSQL with `docker compose -f compose.database.yaml up -d`, or MySQL 8.4 with its own database and verified TLS. Run:

    dart run bin/artisan.dart migrate
    dart run bin/artisan.dart auth:create-user admin@example.test admin
    dart run bin/artisan.dart serve

The provisioning command is deliberately restricted to local/testing on loopback, reads the password from stdin without terminal echo, and requires at least 15 characters. No default passwords or public admin registration. Never put passwords in shell arguments or logs.

## Identity

POST /api/identity/login with JSON email/password; use the returned opaque token in Authorization: Bearer TOKEN. GET /api/identity/me returns the current account. POST /api/identity/logout revokes the credential. POST /api/identity/password/change requires current_password and password; all older credentials become invalid. Password reset and email verification use single-use proofs and new passwords.

Browser session routes: POST /api/identity/session/login, GET /api/identity/session/me, POST /api/identity/session/logout and POST /api/identity/session/password/change. Configure AUTH_ORIGIN as an exact trusted HTTPS origin; local loopback HTTP is permitted only in local/testing. Send Origin and X-CSRF-Token on unsafe session requests. Browser sessions use distinct cookies and are not API bearer credentials.

Public register, resend and forgot endpoints are mounted only if a trusted IdentityDelivery callback is passed to createApp. The default starter disables mail; configure SMTP and AUTH_MAIL_URL to enable public registration and recovery without exposing proofs. Verify endpoint and reset endpoint accept JSON token/password, not URL tokens. Demo token endpoints from 3A remain local-only and cannot access real account routes.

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

Keep the entire native bundle including lib assets. See [identity](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/identity.md), [cache](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/cache.md), [ORM](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/orm.md), [roadmap](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/roadmap.md). Generated migrations require explicit registration. No full IAM, MFA or independent security audit yet.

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

See [queues and workflows](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/queue.md) and [storage](https://github.com/lavertia/laravel-dart-framework/blob/8da2ace0627b9039afd3e55ec2138cd6d645c785/docs/storage.md). Private S3-compatible storage and SMTP are now optional; streaming files remain planned.

## Global Laravel CLI

Install the current launcher using the documented Dart 3.14.2 toolchain:

    dart install 'laravel_dart_cli@{git: {url: https://github.com/lavertia/laravel-dart-framework.git, path: packages/laravel_cli}}'
    laravel --cli-version

The [macOS guide](https://github.com/lavertia/laravel-dart-docs/blob/main/pages/macos.md) explains immutable Git pins for reproducing a reviewed CLI release. The launcher embeds a compatible starter revision independently of this application's framework dependency.

Follow the install command's PATH instructions. If a PHP Laravel installer already owns `laravel`, do not overwrite it blindly; use the original Dart command or adjust PATH deliberately. Inside this project (or a subdirectory):

    laravel migrate
    laravel make:model Product products
    laravel make:controller ProductController
    laravel make:middleware AuditRequest
    laravel make:job GenerateReport
    laravel route:list
    laravel serve

The launcher is native AOT but invokes project-local Dart tooling, so the project's dependency pin controls behavior. Production still uses the native Artisan bundle. Run only inside trusted projects.

## Phase 5B application adapters

MAIL_MAILER=smtp with MAIL_HOST/PORT/FROM/TLS and optional MAIL_USERNAME/PASSWORD enables SMTP. AUTH_MAIL_URL must be an HTTPS URL of the real verification/reset UI, not a token URL. Without this value registration and recovery stay disabled. Never log proofs or queue them in plaintext. Delivery failure is generic; no durable outbox.

GET /api/notifications and POST /api/notifications/{id}/read require real bearer identity and scope to the current account. Use DatabaseChannel from the container in trusted app code to create messages. WebSocket GET /api/broadcast/notifications uses the browser session cookie and configured exact origin; publish trusted application events via BroadcastHub, local isolate only. No public send endpoint.

STORAGE_DRIVER=s3 selects a private pre-created S3-compatible bucket; configure S3_ENDPOINT, S3_BUCKET, S3_REGION and credentials in the environment. TLS and bounded single-object operations, no public ACL or multipart streaming. Presigned browser downloads are deferred pending an S3 integration fix; use server-side authorized object reads.

Optional local Inertia React demo:

    npm ci
    npm run build
    INERTIA_DEMO=true laravel serve

Open /inertia. Core server-side Inertia v3 protocol, not full Laravel adapter parity. Assets are explicitly loaded from a bounded fixed bundle; no public file browsing. Demo is disabled outside local/testing loopback.

## Phase 6 runtime verification

HTTP_MAX_CONCURRENT, HTTP_BODY_TIMEOUT_MS and HTTP_REQUEST_LOG control isolate-local admission, body deadlines and sanitized request events. Application code can inspect HttpRuntime.snapshot(); the supervisor optionally exposes bounded Prometheus metrics on a separate loopback listener. Multi-isolate workers and graceful drain are implemented; memory caches and WebSocket hubs remain local to each worker.

The verified Linux and macOS runs above cover React hydration, same-document navigation/history, partial reloads, JSON form validation and successful submission, and synchronous/asynchronous stale-asset visits. The repository commits Dart and npm lockfiles and builds with `dart pub get --enforce-lockfile` and `npm ci`. Full Laravel/Inertia adapter parity, SSR, multipart uploads and application-owned persistent session flash are outside this example. See the [Inertia guide](https://github.com/lavertia/laravel-dart-docs/blob/main/pages/inertia.md) for the supported protocol and boundaries.

## Supervised runtime and container

`laravel serve` reads HTTP_WORKERS (default 1), HTTP_STARTUP_TIMEOUT_MS and HTTP_SHUTDOWN_TIMEOUT_MS. Every worker owns its own SQL pool and in-memory services. Size connections as workers × DB_POOL_SIZE; use shared Redis/SQL for data that must cross workers.

```bash
HTTP_WORKERS=2 METRICS_PORT=9090 dart run bin/artisan.dart serve
curl http://127.0.0.1:9090/ready
curl http://127.0.0.1:9090/metrics
docker compose up --build -d
```

The application Compose example binds only host loopback 8080, runs UID 10001 with a read-only filesystem and persistent private storage, and leaves the database disabled until configured. `compose.database.yaml` preserves the optional local PostgreSQL development service. Run migrations once before application workers. Docker health is liveness; `/ready` on the private metrics listener reflects the worker group. Do not publish the metrics port. See `deploy/` for Caddy and systemd templates. The React demo is intentionally local/testing only; production Inertia pages must register their own guarded routes.

For a trusted native-host proxy, set `TRUSTED_PROXIES=127.0.0.1,::1`. Use only actual controlled proxy IPs; leave empty for direct traffic. Container networks need their actual peer address, never a wildcard. The middleware ignores spoofed forwarded addresses from untrusted peers.
