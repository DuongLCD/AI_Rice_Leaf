import 'package:flutter/material.dart';
import '../presentation/pages/auth/login_page.dart';
import '../presentation/pages/auth/register_page.dart';
import '../presentation/pages/auth/forgot_password_page.dart';
import '../presentation/pages/auth/verify_register_page.dart';
import '../presentation/pages/auth/reset_password_page.dart';
import '../presentation/pages/home/home_page.dart';

class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const verifyRegister = '/register/verify';
  static const resetPassword = '/reset-password';

  static Map<String, WidgetBuilder> routes = {
    login: (_) => const LoginPage(),
    register: (_) => const RegisterPage(),
    forgotPassword: (_) => const ForgotPasswordPage(),
    home: (_) => const HomePage(),
    verifyRegister: (_) => const VerifyRegisterPage(),
    resetPassword: (_) => const ResetPasswordPage(),
  };
}