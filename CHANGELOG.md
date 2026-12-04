# Changelog

## 0.14.0-dev.1 — Phase 6 and Inertia

- Serve through an AOT-compatible top-level factory and configurable worker supervisor, with graceful SIGTERM and private metrics.
- Expand the React/Inertia example with navigation, validation redirects, partial/deferred props and browser E2E tests; commit npm/Pub lockfiles.
- Add native non-root Docker image, restrictive Compose example, Caddy/systemd deployment templates and macOS Intel/Apple Silicon verification.
- Add runtime configuration validation; preserve explicit migrations and worker-local resource semantics.
- Verified starter commit `253a1ceb283be313dac5d7f26a022e3c6fa7c6d9` on Dart 3.14.2: [Linux CI](https://github.com/lavertia/laravel-dart/actions/runs/47308569352) passed all 20 Dart tests, all three SQL driver integrations, native bundles and five Chromium browser tests against the native two-worker server. [macOS CI](https://github.com/lavertia/laravel-dart/actions/runs/47308569327) passed 18 Dart tests (two external SQL integrations skipped), native SQLite/two-worker HTTP/assets/metrics/SIGTERM smoke and all five browser tests on both Apple Silicon and Intel.
- Browser coverage verifies initial hydration, same-document navigation/back/refresh, deferred/partial props, validation with 303 redirects, synchronous asset-version reload, and asynchronous version-change notification without a document reload. Session flash persistence, authenticated application forms, SSR and multipart uploads remain explicit application integrations.

## 0.13.0-dev.1 — Phase 5B / 6A

- Global Laravel Dart launcher project marker; optional SMTP, account-scoped notifications, session-authorized WebSocket subscription, private S3 storage, Inertia React demo and HTTP runtime configuration.
- Initial Phase 5B / 6A starter CI: [15 passing tests, global CLI installation, React build and native smoke](https://github.com/lavertia/laravel-dart/actions/runs/47304247748). [Final starter CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47304701574): 15 tests, global CLI installation from Git, real migration/generator commands, React bundle, native Inertia HTML/JSON/asset smoke, three SQL drivers, TLS Redis and native bundles. Framework pin excludes unverified presigned browser downloads.


## 0.11.0-dev.1

- Integrate SQL/Redis queues with dedicated Redis configuration, optional worker/scheduler commands and queue migration.
- Add local-only two-step demo report workflow, persistent job status and private storage configuration/probe. No public file routes.
- [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47301149704): SQL and Redis queue/workflow smoke, private storage probe, scheduler, authenticated CRUD and native CLI regression checks.

## 0.9.0-dev.1

- Adopt verified Phase 3B identity and Phase 4A cache framework; append identity/session/rate-limit migrations.
- Add local password-based verified account provisioning (stdin), auth pruning, optional delivery adapter and browser session configuration; protect catalog routes with real bearer role permissions. Existing demo tokens cannot authorize real accounts.
- Add memory/Redis cache config and cache probe. [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47297810866): authenticated catalog CRUD on three SQL engines, role enforcement, registration/reset with injected delivery, session CSRF, memory and Redis TLS cache probe, native Artisan/server smoke.

## 0.7.0-dev.1

- Add MySQL dialect support, preserve historical PostgreSQL/SQLite schemas, and register model/migration generators.
- Add third migration for persistent token digests and local-only demo issuance/revocation CLI, guarded profile endpoints and policies.
- Verify all three database drivers through CRUD, migrations, duplicate SKU races, authorization, revocation, and native bundle execution; [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47295336148): all three databases, guarded profile routes, revoked token rejection and native Artisan/server smoke.

## 0.5.0-dev.1

- Pin verified dialect-aware framework; add opt-in SQLite file configuration alongside PostgreSQL.
- Keep existing product/category migration identities; adapt category DDL and product conflict handling for SQLite, preserving PostgreSQL behavior.
- Test both drivers through migrations, HTTP CRUD, relations, concurrent duplicate SKU rejection and native asset-aware CLI/server bundles.
- Raise minimum Dart to 3.10. [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47292695396): PostgreSQL and SQLite HTTP CRUD, concurrent duplicate SKU, migrations and native bundle smoke checks.

## 0.4.0-dev.1

- Pin verified Phase 2B ORM framework commit.
- Add non-destructive forward product-category migration, typed Category/Product models, batched belongs-to loading and ORM-backed update/delete.
- Add category demo endpoints and integration tests for nullable associations and invalid foreign keys.
- Keep product DELETE hard-delete behavior and atomic duplicate SKU handling. [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47291343467): PostgreSQL integration, category association, CRUD, validation, migrations and native server smoke checks.

## 0.3.0-dev.1

- Phase 2A: pin verified PostgreSQL-enabled framework.
- Add opt-in database config, development Compose service, explicit migrations and migration CLI.
- Add demonstration products HTTP CRUD, typed model and integration tests.
- Raise Dart minimum to 3.9. [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47289992933): PostgreSQL integration, CRUD, duplicate SKU, Artisan migrations, native database-backed HTTP and signal shutdown.

## 0.2.0-dev.1

- Updated to the Phase 1 framework commit after successful framework CI.
- Added Artisan-style entrypoint, .env loading, typed configuration and application service provider.
- Added app:ping example custom command, CLI integration tests and native HTTP smoke check.
- Retained the original server entrypoint. [CI passed](https://github.com/lavertia/laravel-dart/actions/runs/47289023674) for the Phase 1 code commit: static analysis, tests, native compilation and CLI smoke checks. Native HTTP and SIGTERM smoke checks also passed.

## 0.1.0-dev.1

- Initial application starter with a pinned Git framework dependency, separated web/API routes, demo controller, process environment config, integration tests and CI.
- Initial commit passed CI. No database or authentication yet.
