import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/mail.dart';

MailTransport? loadMail(Environment env, {bool local = false}) {
  final driver = env.string('MAIL_MAILER', fallback: 'disabled');
  if (driver == 'disabled') return null;
  if (driver != 'smtp')
    throw const FormatException('MAIL_MAILER must be disabled or smtp.');
  return SmtpTransport(SmtpConfig.fromEnvironment(env, local: local));
}
