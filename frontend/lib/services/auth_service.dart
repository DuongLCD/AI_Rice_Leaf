import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  final http.Client _client = http.Client();

  // ================= COMMON RESPONSE HANDLER =================
  dynamic _handleResponse(http.Response response) {
    final data =
        response.body.isNotEmpty ? jsonDecode(response.body) : null;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    } else {
      final message =
          data?['message'] ?? 'Request failed (${response.statusCode})';
      throw Exception(message);
    }
  }

  // ================= LOGIN =================
  Future<(String, AppUser)> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = _handleResponse(response);

    final String token = data['token'];
    final AppUser user = AppUser.fromJson(data['user']);

    return (token, user);
  }

  // ================= REGISTER REQUEST OTP =================
  Future<void> register({required String email}) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register/request-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    _handleResponse(response);
  }

  // ================= VERIFY REGISTER =================
  Future<void> verifyRegister({
    required String name,
    required String email,
    required String password,
    required String otp,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register/verify'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'otp': otp,
      }),
    );

    _handleResponse(response);
  }

  // ================= REQUEST FORGOT OTP =================
  Future<void> requestForgotOtp({
    required String email,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/forgot/request-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    _handleResponse(response);
  }

  // ================= RESET PASSWORD =================
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/forgot/reset'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'otp': otp,
        'newPassword': newPassword,
      }),
    );

    _handleResponse(response);
  }

  // ================= GET CURRENT USER (auth/me) =================
  Future<AppUser> getMe() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      throw Exception("No token found");
    }

    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/auth/me'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final data = _handleResponse(response);

    return AppUser.fromJson(data['user']);
  }
}