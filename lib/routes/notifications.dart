import 'package:laravel_dart_framework/auth.dart';
import 'package:laravel_dart_framework/broadcast.dart';
import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/mail.dart';

String _recipient(Request request) =>
    'user:' + request.attribute<UserAccount>()!.id.toString();

void registerNotificationRoutes(
  Router router,
  DatabaseChannel channel,
  IdentityGuard guard,
) {
  router.group('/notifications', (r) {
    r.get('/', (request) async {
      final recipient = _recipient(request);
      final rows = await channel.inbox(recipient);
      return Response.json({
        'data': [
          for (final row in rows)
            {
              'id': row['notification_id'],
              'title': row['title'],
              'body': row['body'],
              'created_at_ms': row['created_at_ms'],
              'read_at_ms': row['read_at_ms'],
            },
        ],
        'unread': await channel.unreadCount(recipient),
      });
    });
    r.post('/{id}/read', (request) async {
      final id = request.params['id']!;
      if (!RegExp(r'^[A-Za-z0-9:._-]{1,128}$').hasMatch(id))
        throw const HttpFailure(404, 'Not found.');
      final updated = await channel.markRead(_recipient(request), id);
      if (!updated)
        throw const HttpFailure(404, 'Notification not found or already read.');
      return Response.json(null, status: 204);
    });
  }, middleware: [guard.middleware]);
}

void registerBroadcastRoutes(
  Router router,
  BroadcastHub hub,
  IdentityService identity,
  SessionConfig sessions, {
  bool bearer = false,
}) {
  final guard = IdentityGuard(identity, sessions: sessions);
  router.group('/broadcast', (r) {
    r.get('/notifications', (request) {
      final credential = guard.credential(request)!;
      final user = request.attribute<UserAccount>()!.id;
      return hub.join(
        request,
        'user:' + user.toString(),
        authorize: () async =>
            (await identity.authenticate(
              credential,
              CredentialKind.session,
            ))?.account.id ==
            user,
      );
    });
  }, middleware: [guard.middleware]);
  if (bearer) {
    final tokenGuard = IdentityGuard(identity);
    router.group('/broadcast/token', (r) {
      r.get('/notifications', (request) {
        final credential = tokenGuard.credential(request)!;
        final user = request.attribute<UserAccount>()!.id;
        return hub.join(
          request,
          'user:' + user.toString(),
          requireOrigin: false,
          authorize: () async =>
              (await identity.authenticate(
                credential,
                CredentialKind.bearer,
              ))?.account.id ==
              user,
        );
      });
    }, middleware: [tokenGuard.middleware]);
  }
}
