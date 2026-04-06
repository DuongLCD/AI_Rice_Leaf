import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool isLoading = false;
  String? error;
  AppUser? currentUser;
  String? _token;
  String? get token => _token;

  bool get isLoggedIn => currentUser != null;

  void setToken(String? newToken) {
    _token = newToken;
    notifyListeners();
  }
  // ================= INIT =================
  Future<void> initAuth() async {
  isLoading = true;
  notifyListeners();

  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token != null && token.isNotEmpty) {
    setToken(token); // ← THÊM DÒNG NÀY

    try {
      currentUser = await _authService.getMe();
    } catch (_) {
      await prefs.remove('token');
      setToken(null);
      currentUser = null;
    }
  }

  isLoading = false;
  notifyListeners();
}

  // ================= LOGIN =================
  Future<bool> login(String email, String password) async {
  isLoading = true;
  error = null;
  notifyListeners();

  try {
    final (token, user) = await _authService.login(
      email: email,
      password: password,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);

    currentUser = user;
    setToken(token);  // ← THÊM DÒNG NÀY: cập nhật _token trong state

    isLoading = false;
    notifyListeners();
    return true;
  } catch (e) {
    error = e.toString().replaceAll('Exception: ', '');
    isLoading = false;
    notifyListeners();
    return false;
  }
}

  // ================= LOAD PROFILE =================
  Future<void> refreshProfile() async {
    try {
      currentUser = await _authService.getMe();
      notifyListeners();
    } catch (e) {
      error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  // ================= REGISTER =================
  Future<bool> register({required String email}) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      await _authService.register(email: email);

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceAll('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyRegister({
    required String name,
    required String email,
    required String password,
    required String otp,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      await _authService.verifyRegister(
        name: name,
        email: email,
        password: password,
        otp: otp,
      );

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceAll('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ================= FORGOT PASSWORD =================
  Future<bool> requestForgotOtp(String email) async {
    isLoading = true;
    error = null;
    notifyListeners();

    if (email.trim().isEmpty) {
      error = "Email is required";
      isLoading = false;
      notifyListeners();
      return false;
    }

    try {
      await _authService.requestForgotOtp(email: email.trim());

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceAll('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();

    if (newPassword.length < 6) {
      error = "Password must be at least 6 characters";
      isLoading = false;
      notifyListeners();
      return false;
    }

    try {
      await _authService.resetPassword(
        email: email.trim(),
        otp: otp.trim(),
        newPassword: newPassword,
      );

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceAll('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ================= LOGOUT =================
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');

    currentUser = null;
    notifyListeners();
  }
}