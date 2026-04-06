import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/grid_painter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../../providers/auth_provider.dart';
import '../../widgets/auth_button.dart';
import '../../widgets/auth_text_field.dart';
import '../../../../routes/app_routers.dart'; // Đảm bảo đúng path AppRoutes


class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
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
    emailController.dispose();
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
          // 1. LỚP NỀN: Lưới kỹ thuật
          Positioned.fill(
            child: CustomPaint(
              painter: GridPainter(AppColors.primary),
            ),
          ),

          // 2. HỌA TIẾT TRANG TRÍ (Cây lúa đặc trưng của RiceLeaf AI)
          Positioned(
            top: -50,
            right: -50,
            child: Opacity(
              opacity: 0.06,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: const Icon(Icons.eco, size: 300, color: AppColors.primary),
              ),
            ),
          ),

          // 3. HIỆU ỨNG LASER SCAN
          AnimatedBuilder(
            animation: _scanController,
            builder: (context, child) {
              return Positioned(
                top: size.height * _scanController.value - 50,
                left: 0,
                right: 0,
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
                    _buildFadeIn(_buildIconHeader(), 0.1),
                    const SizedBox(height: 24),
                    _buildFadeIn(_buildTitleSection(), 0.2),
                    const SizedBox(height: 40),

                    // INPUT FIELD
                    _buildFadeIn(
                      AuthTextField(
                        controller: emailController,
                        hint: 'Nhập Email của bạn',
                        icon: Icons.alternate_email_rounded,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.3,
                    ),

                    const SizedBox(height: 35),

                    // CONTINUE BUTTON
                    _buildFadeIn(_buildContinueButton(), 0.4),
                    
                    const SizedBox(height: 20),
                    _buildFadeIn(_buildSupportText(), 0.5),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconHeader() {
    return Container(
      width: 120, height: 120,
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
      child: const Center(
        child: Icon(Icons.lock_reset_rounded, size: 60, color: AppColors.primary),
      ),
    );
  }

  Widget _buildTitleSection() {
    return Column(
      children: [
        Text(
          'Quên mật khẩu?',
          style: TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800,
            color: AppColors.textDark, letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Đừng lo lắng, hãy nhập email của bạn.\nChúng tôi sẽ gửi mã OTP để đặt lại mật khẩu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textLight, fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildContinueButton() {
    return Consumer<AuthProvider>(
      builder: (_, auth, __) {
        return SizedBox(
          width: double.infinity,
          height: 58,
          child: AuthButton(
            text: auth.isLoading ? 'Đang gửi mã...' : 'Tiếp tục',
            backgroundColor: AppColors.primary,
            textColor: AppColors.white,
            onPressed: auth.isLoading ? null : _handleForgotPassword,
          ),
        );
      },
    );
  }

  Widget _buildSupportText() {
    return Text(
      "Liên hệ hỗ trợ nếu bạn gặp sự cố",
      style: TextStyle(color: AppColors.textLight.withOpacity(0.7), fontSize: 12, fontStyle: FontStyle.italic),
    );
  }

  Future<void> _handleForgotPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      _showSnackBar('Vui lòng nhập địa chỉ Email', isError: true);
      return;
    }

    // Kiểm tra định dạng email cơ bản
    if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(email)) {
      _showSnackBar('Định dạng Email không hợp lệ', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    await auth.requestForgotOtp(email);

    if (auth.error != null) {
      _showSnackBar(auth.error!, isError: true);
      return;
    }

    if (mounted) {
      _showSnackBar('Mã OTP đã được gửi!', isError: false);
      Navigator.pushNamed(
        context,
        AppRoutes.resetPassword, // Sử dụng AppRoutes thay vì string literal
        arguments: email,
      );
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }
}