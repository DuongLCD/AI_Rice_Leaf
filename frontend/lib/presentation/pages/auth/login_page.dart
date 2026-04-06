import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/grid_painter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../../widgets/auth_button.dart';
import '../../widgets/auth_text_field.dart';
import '../../../routes/app_routers.dart';
import '../../../presentation/providers/auth_provider.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  late AnimationController _scanController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  Widget _buildFadeIn(Widget child, double delay) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 30 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. LỚP NỀN: Lưới kỹ thuật sử dụng GridPainter của bạn
          Positioned.fill(
            child: CustomPaint(
              painter: GridPainter(AppColors.primary),
            ),
          ),

          // 2. HỌA TIẾT CÂY LÚA TRANG TRÍ
          Positioned(
            bottom: -20,
            right: -30,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: -math.pi / 12,
                child: const Icon(Icons.grass, size: 250, color: AppColors.primary),
              ),
            ),
          ),

          // 3. HIỆU ỨNG ĐƯỜNG QUÉT SCAN
          AnimatedBuilder(
            animation: _scanController,
            builder: (context, child) {
              return Positioned(
                top: size.height * _scanController.value - 50,
                left: 0, right: 0,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primary.withOpacity(0.0),
                        AppColors.primary.withOpacity(0.15),
                        AppColors.primary.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // 4. NỘI DUNG CHÍNH
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    _buildFadeIn(_buildLogo(), 0),
                    const SizedBox(height: 30),
                    _buildFadeIn(_buildHeader(), 0.2),
                    const SizedBox(height: 40),
                    _buildFadeIn(
                      AuthTextField(
                        controller: emailController,
                        hint: "Email của nhà nông",
                        icon: Icons.email_outlined,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.4,
                    ),
                    const SizedBox(height: 20),
                    _buildFadeIn(
                      AuthTextField(
                        controller: passwordController,
                        hint: "Mật khẩu",
                        icon: Icons.lock_outline,
                        obscure: true,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.5,
                    ),
                    _buildFadeIn(_buildForgotPasswordBtn(), 0.6),
                    const SizedBox(height: 25),
                    _buildFadeIn(_buildLoginButton(), 0.7),
                    const SizedBox(height: 30),
                    _buildFadeIn(_buildRegisterLink(), 0.8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 150, height: 150,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.15),
            blurRadius: 40,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Image.asset(
          'assets/img/logo.png',
          width: 90,
          errorBuilder: (context, error, stackTrace) => 
            const Icon(Icons.eco, size: 60, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const Text(
          "RICE SCAN AI",
          style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold,
            color: AppColors.primary, letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Chào mừng trở lại!",
          style: TextStyle(
            fontSize: 28, fontWeight: FontWeight.w800,
            color: AppColors.textDark, letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPasswordBtn() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
        child: const Text("Quên mật khẩu?", style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: AuthButton(
        text: _isLoading ? "Đang xác thực..." : "Đăng nhập",
        backgroundColor: AppColors.primary,
        textColor: AppColors.white,
        onPressed: _isLoading ? () {} : _handleLogin,
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("Chưa có tài khoản?", style: TextStyle(color: AppColors.textLight)),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => Navigator.pushNamed(context, AppRoutes.register),
          child: const Text(
            "Đăng ký ngay",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ],
    );
  }

  Future<void> _handleLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập đầy đủ"), behavior: SnackBarBehavior.floating));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final provider = context.read<AuthProvider>();
      await provider.login(email, password);
      if (!mounted) return;
      if (provider.currentUser != null) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.error ?? "Thất bại"), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}