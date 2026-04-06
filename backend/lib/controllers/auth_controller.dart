import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../services/auth_service.dart';
import '../utils/jwt.dart';

class AuthController {
  final AuthService authService;

  AuthController(this.authService);


  Future<Response> login(Request request) async {
    final data = jsonDecode(await request.readAsString());

    final user = await authService.login(
      email: data['email'],
      password: data['password'],
    );

    final token = generateToken(user.id!, user.role);

    return Response.ok(
      jsonEncode({
        'token': token,
        'user': user.toJson(),
      }),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response> me(Request request) async {
  final userId = request.context['userId'] as int;

  final user = await authService.getById(userId);

  return Response.ok(
    jsonEncode({'user': user.toJson()}),
    headers: {'Content-Type': 'application/json'},
  );
}

  Future<Response> requestRegisterOtp(Request request) async {
  try {
    final body = await request.readAsString();
    final data = jsonDecode(body);

    final email = data['email'];

    final result = await authService.requestRegisterOtp(email);

    return Response.ok(jsonEncode(result));
  } catch (e) {
    return Response(
      400,
      body: jsonEncode({'error': e.toString()}),
      headers: {'Content-Type': 'application/json'},
    );
  }
}

Future<Response> verifyRegister(Request request) async {
    final body = jsonDecode(await request.readAsString());

    final name = body['name'];
    final email = body['email'];
    final password = body['password'];
    final otp = body['otp'];

    if (name == null || email == null || password == null || otp == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Missing required fields'}),
      );
    }

    try {
      final result = await authService.verifyRegister(
        name: name,
        email: email,
        password: password,
        otp: otp,
      );

      return Response.ok(jsonEncode(result));
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': e.toString()}),
      );
    }
  }

  // ================= FORGOT PASSWORD OTP =================

  Future<Response> requestForgotOtp(Request request) async {
    final body = jsonDecode(await request.readAsString());
    final email = body['email'];

    if (email == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Email is required'}),
      );
    }

    try {
      final result = await authService.requestForgotOtp(email);
      return Response.ok(jsonEncode(result));
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': e.toString()}),
      );
    }
  }

  // ================= RESET PASSWORD =================

  Future<Response> resetPassword(Request request) async {
    final body = jsonDecode(await request.readAsString());

    final email = body['email'];
    final otp = body['otp'];
    final newPassword = body['newPassword'];

    if (email == null || otp == null || newPassword == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Missing required fields'}),
      );
    }

    try {
      final result = await authService.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );

      return Response.ok(jsonEncode(result));
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': e.toString()}),
      );
    }
  }

}
