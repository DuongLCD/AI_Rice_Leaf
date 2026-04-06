import '../repositories/user_repository.dart';
import '../models/user_model.dart';
import '../utils/password.dart';
import 'otp_service.dart';

class AuthService {
  final UserRepository repo;
  final OtpService otpService;

  AuthService(this.repo, this.otpService);

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final user = await repo.findByEmail(email);

    if (user == null ||
        !verifyPassword(password, user.passwordHash)) {
      throw Exception('Invalid credentials');
    }

    await repo.updateLastLogin(user.id!);
    return user;
  }

    Future<UserModel> getById(int id) async {
    final user = await repo.findById(id);
    if (user == null) {
      throw Exception('User not found');
    }
    return user;
  }
  
  
Future<Map<String, dynamic>> requestRegisterOtp(String email) async {
  final existingUser = await repo.findByEmail(email);

  if (existingUser != null) {
    throw Exception('Email already exists');
  }

  await otpService.createOtp(email, 'register');

  return {'message': 'OTP sent'};
}

// ================= VERIFY REGISTER =================

  Future<Map<String, dynamic>> verifyRegister({
    required String name,
    required String email,
    required String password,
    required String otp,
  }) async {
    // 1Verify OTP
    final isValid = await otpService.verifyOtp(
      email,
      otp,
      'register',
    );

    if (!isValid) {
      throw Exception('Invalid or expired OTP');
    }

    // Check email exists
    final existingUser = await repo.findByEmail(email);
    if (existingUser != null) {
      throw Exception('Email already registered');
    }

    // Hash password
    final passwordHash = hashPassword(password);

    // Create user
    final user = UserModel(
      name: name,
      email: email,
      passwordHash: passwordHash,
    );

    await repo.create(user);

    return {
      'message': 'Account created successfully',
    };
  }

  // ================= REQUEST FORGOT OTP =================

  Future<Map<String, dynamic>> requestForgotOtp(
    String email,
  ) async {
    // Check user exists
    final user = await repo.findByEmail(email);

    if (user == null) {
      throw Exception('Email not found');
    }

    // Create OTP
    await otpService.createOtp(
      email,
      'forgot',
    );

    return {
      'message': 'OTP sent to email for password reset',
    };
  }

  // ================= RESET PASSWORD =================

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    // Verify OTP
    final isValid = await otpService.verifyOtp(
      email,
      otp,
      'forgot',
    );

    if (!isValid) {
      throw Exception('Invalid or expired OTP');
    }

    // Check user exists
    final user = await repo.findByEmail(email);
    if (user == null) {
      throw Exception('User not found');
    }

    // Hash new password
    final newPasswordHash = hashPassword(newPassword);

    // Update password
    await repo.updatePassword(
      email,
      newPasswordHash,
    );

    return {
      'message': 'Password reset successfully',
    };
  }

}
