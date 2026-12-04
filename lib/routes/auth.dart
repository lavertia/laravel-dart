import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/database.dart';
import 'package:laravel_dart_framework/laravel.dart';

/// This fixed subject is only for a local framework smoke demonstration.
bool demoAuthEnabled(AppConfig config) =>
    (config.environment == 'local' || config.environment == 'testing') &&
    (config.host == '127.0.0.1' || config.host == '::1');

void registerDemoAuthRoutes(Router router, DatabaseManager db) {
  final guard = BearerAuth(
    // Resolve lazily at request time so route:list does not open a pool.
    TokenService(_LazyDemoTokenStore(db)),
    activeSubject: (subject) => subject == 'demo',
  );
  router.group('/auth', (group) {
    group.get('/me', (request) {
      final principal = Gate.requireAbility(request, 'profile:read');
      return Response.json({
        'subject': principal.subject,
        'abilities': principal.abilities.toList(),
      });
    });
    group.get('/profile/{subject}', (request) async {
      final subject = request.params['subject']!;
      await Gate.authorize(
        request,
        'profile:read',
        subject,
        (principal, resource) => principal.subject == resource,
      );
      return Response.json({'subject': subject});
    });
  }, middleware: [guard.middleware]);
}

final class _LazyDemoTokenStore implements TokenStore {
  const _LazyDemoTokenStore(this.db);
  final DatabaseManager db;
  SqlTokenStore get _store => SqlTokenStore(db.connection());

  @override
  Future<void> put(TokenGrant grant) => _store.put(grant);
  @override
  Future<TokenGrant?> find(String digest) => _store.find(digest);
  @override
  Future<bool> revoke(String digest, int nowMs) => _store.revoke(digest, nowMs);
  @override
  Future<int> revokeSubject(String subject, int nowMs) =>
      _store.revokeSubject(subject, nowMs);
}
