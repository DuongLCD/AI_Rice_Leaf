import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  static Future<void> sendOtp(String email, String otp) async {

    final smtpServer = gmail(
      'duongstudenhumg@gmail.com',            
      'cgboswfnpsidzfeq',           
    );

    final message = Message()
      ..from = Address('duongstudenhumg@gmail.com', 'AI_Leaf')
      ..recipients.add(email)
      ..subject = 'Your OTP Code'
      ..text = 'Your OTP is: $otp\nIt will expire in 2 minutes.';

    try {
      final sendReport = await send(message, smtpServer);
      print('Message sent: ' + sendReport.toString());
    } on MailerException catch (e) {
      print('Message not sent.');
      for (var p in e.problems) {
        print('Problem: ${p.code}: ${p.msg}');
      }
    }
  }
}