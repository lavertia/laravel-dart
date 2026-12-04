# Contributor instructions

This is an application starter, not the framework itself. Put reusable infrastructure in lavertia/laravel-dart-framework. Keep controllers thin, request and tenant data local, and dependencies pinned intentionally. Add tests and run dart pub get, dart format ., dart analyze, dart test and dart build cli native bundle checks before calling changes verified. Never commit secrets. No official Laravel affiliation or production-ready claims.

Real account routes must enforce IdentityGuard and required abilities. Keep demo credentials isolated. Never expose recovery proofs; use injected trusted delivery. Verify all SQL engines and Redis TLS cache integration before advancing main. Run shared-database integration tests serially.

Queue workers must register trusted handlers explicitly. Keep Redis queue config independent from cache, use durable/noeviction deployment settings, preserve lease fencing and idempotent side effects. Keep private storage outside web roots, never expose raw paths, and test separate CLI processes.
