import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/grid_painter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../../../routes/app_routers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/auth_button.dart';


class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with SingleTickerProviderStateMixin {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  late AnimationController _scanController;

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
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  Widget _buildFadeIn(Widget child, double delay) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + (delay * 1000).toInt()),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: IconButton(
            icon: const CircleAvatar(
              backgroundColor: AppColors.white,
              child: Icon(Icons.arrow_back_ios_new, color: AppColors.primary, size: 18),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Stack(
        children: [
          // 1. LỚP NỀN: GridPainter của bạn
          Positioned.fill(
            child: CustomPaint(
              painter: GridPainter(AppColors.primary),
            ),
          ),

          // 2. HỌA TIẾT CÂY LÚA TRANG TRÍ
          Positioned(
            bottom: -30,
            right: -40,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: -math.pi / 12,
                child: const Icon(Icons.grass, size: 280, color: AppColors.primary),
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
                        AppColors.primary.withOpacity(0.12),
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
                    _buildFadeIn(_buildLogo(), 0.1),
                    const SizedBox(height: 24),
                    _buildFadeIn(_buildTitle(), 0.2),
                    const SizedBox(height: 35),
                    
                    // INPUT FIELDS
                    _buildFadeIn(_buildInput(nameController, 'Họ và tên', Icons.person_outline), 0.3),
                    const SizedBox(height: 16),
                    _buildFadeIn(_buildInput(emailController, 'Email nhà nông', Icons.email_outlined), 0.4),
                    const SizedBox(height: 16),
                    _buildFadeIn(_buildInput(passwordController, 'Mật khẩu', Icons.lock_outline, isObscure: true), 0.5),
                    const SizedBox(height: 16),
                    _buildFadeIn(_buildInput(confirmPasswordController, 'Xác nhận mật khẩu', Icons.lock_reset_outlined, isObscure: true), 0.6),

                    const SizedBox(height: 32),
                    _buildFadeIn(_buildRegisterButton(), 0.7),
                    const SizedBox(height: 25),
                    _buildFadeIn(_buildFooter(context), 0.8),
                    const SizedBox(height: 40),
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
      width: 130, height: 130,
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
          width: 75,
          errorBuilder: (context, _, __) => 
            const Icon(Icons.app_registration, size: 50, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      children: [
        Text(
          'Tạo tài khoản',
          style: TextStyle(
            fontSize: 28, fontWeight: FontWeight.w800,
            color: AppColors.textDark, letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Bắt đầu hành trình mới cùng RiceLeaf AI',
          style: TextStyle(color: AppColors.textLight, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildInput(TextEditingController controller, String hint, IconData icon, {bool isObscure = false}) {
    return AuthTextField(
      controller: controller,
      hint: hint,
      icon: icon,
      obscure: isObscure,
      borderColor: AppColors.primary.withOpacity(0.2),
    );
  }

  Widget _buildRegisterButton() {
    return Consumer<AuthProvider>(
      builder: (_, auth, __) {
        return SizedBox(
          width: double.infinity,
          height: 58,
          child: AuthButton(
            text: auth.isLoading ? 'Đang tạo...' : 'Đăng ký',
            backgroundColor: AppColors.primary,
            textColor: AppColors.white,
            onPressed: auth.isLoading ? () {} : () => _handleRegister(),
          ),
        );
      },
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("Đã có tài khoản?", style: TextStyle(color: AppColors.textLight)),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Text(
            "Đăng nhập ngay",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ],
    );
  }

  Future<void> _handleRegister() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showError('Vui lòng điền đầy đủ thông tin');
      return;
    }

    if (password != confirmPassword) {
      _showError('Mật khẩu xác nhận không khớp');
      return;
    }

    final authProvider = context.read<AuthProvider>();
    await authProvider.register(email: email);

    if (authProvider.error != null) {
      _showError(authProvider.error!);
      return;
    }

    if (mounted) {
      Navigator.pushNamed(
        context,
        AppRoutes.verifyRegister,
        arguments: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }
}