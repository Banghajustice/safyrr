import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  final String smtpServerName;
  final int port;
  final String username;
  final String password;

  EmailService({
    required this.smtpServerName,
    required this.port,
    required this.username,
    required this.password,
  });

  Future<void> sendEmail({
    required String toEmail,
    required String subject,
    required String body,
  }) async {
    final smtpServer = SmtpServer(
      smtpServerName,
      port: port,
      username: username,
      password: password,
      ignoreBadCertificate: false,
      ssl: false,
      allowInsecure: false,
    );

    final message = Message()
      ..from = Address(username, 'Prepaid Hub')
      ..recipients.add(toEmail)
      ..subject = subject
      ..text = body;

    try {
      await send(message, smtpServer);
      print('✅ Email sent successfully');
    } catch (e) {
      print('❌ Failed to send email: $e');
    }
  }
  
}
