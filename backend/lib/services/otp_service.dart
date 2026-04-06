import 'dart:math';
import '../config/database.dart';
import 'email_service.dart';

class OtpService {
    static String generateOtp() {
    final rand = Random();
    return (100000 + rand.nextInt(900000)).toString();
  }

  Future<void> createOtp(String email, String type) async {
    final otp = generateOtp();
    final expiresAt =
        DateTime.now().add(const Duration(minutes: 2));

    await database.connection.query(
      '''
      INSERT INTO otps (email, otp_code, type, expires_at)
      VALUES (@email, @otp, @type, @expiresAt)
      ''',
      substitutionValues: {
        'email': email,
        'otp': otp,
        'type': type,
        'expiresAt': expiresAt,
      },
    );

    await EmailService.sendOtp(email, otp);
  }

  Future<bool> verifyOtp(
      String email, String otp, String type) async {
    final result = await database.connection.query(
      '''
      SELECT id, expires_at
      FROM otps
      WHERE email=@email
      AND otp_code=@otp
      AND type=@type
      AND is_used=false
      ORDER BY created_at DESC
      LIMIT 1
      ''',
      substitutionValues: {
        'email': email,
        'otp': otp,
        'type': type,
      },
    );

    if (result.isEmpty) return false;

    final otpId = result.first[0] as int;
    final expiresAt = result.first[1] as DateTime;

    if (DateTime.now().isAfter(expiresAt)) {
      return false;
    }

    await database.connection.query(
      '''
      UPDATE otps
      SET is_used=true
      WHERE id=@id
      ''',
      substitutionValues: {'id': otpId},
    );

    return true;
  }
}