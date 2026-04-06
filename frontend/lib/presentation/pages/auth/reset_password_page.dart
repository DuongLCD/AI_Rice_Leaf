import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/grid_painter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../../providers/auth_provider.dart';
import '../../widgets/auth_button.dart';
import '../../widgets/auth_text_field.dart';
import '../../../../routes/app_routers.dart';


class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> with SingleTickerProviderStateMixin {
  final otpController = TextEditingController();
  final passwordController = TextEditingController();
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
    otpController.dispose();
    passwordController.dispose();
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
    final email = ModalRoute.of(context)!.settings.arguments as String;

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
                    _buildFadeIn(_buildIconHeader(), 0.1),
                    const SizedBox(height: 24),
                    _buildFadeIn(_buildTitleSection(email), 0.2),
                    const SizedBox(height: 40),

                    // INPUT FIELDS
                    _buildFadeIn(
                      AuthTextField(
                        controller: otpController,
                        hint: 'Nhập mã OTP',
                        icon: Icons.vpn_key_outlined,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.3,
                    ),
                    const SizedBox(height: 20),
                    _buildFadeIn(
                      AuthTextField(
                        controller: passwordController,
                        hint: 'Mật khẩu mới',
                        icon: Icons.lock_outline,
                        obscure: true,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.4,
                    ),

                    const SizedBox(height: 35),
                    _buildFadeIn(_buildSubmitButton(email), 0.5),
                    const SizedBox(height: 20),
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
        child: Icon(Icons.security_update_good_outlined, size: 60, color: AppColors.primary),
      ),
    );
  }

  Widget _buildTitleSection(String email) {
    return Column(
      children: [
        Text(
          'Đặt lại mật khẩu',
          style: TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800,
            color: AppColors.textDark, letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Mã OTP đã được gửi đến:\n$email',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textLight, fontSize: 14, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(String email) {
    return Consumer<AuthProvider>(
      builder: (_, auth, __) {
        return SizedBox(
          width: double.infinity,
          height: 58,
          child: AuthButton(
            text: auth.isLoading ? 'Đang cập nhật...' : 'Xác nhận thay đổi',
            backgroundColor: AppColors.primary,
            textColor: AppColors.white,
            onPressed: auth.isLoading ? () {} : () => _handleReset(auth, email),
          ),
        );
      },
    );
  }

  Future<void> _handleReset(AuthProvider auth, String email) async {
    final otp = otpController.text.trim();
    final newPassword = passwordController.text;

    if (otp.isEmpty || newPassword.isEmpty) {
      _showSnackBar('Vui lòng điền đầy đủ thông tin', isError: true);
      return;
    }

    final success = await auth.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );

    if (!success) {
      _showSnackBar(auth.error ?? 'Đã có lỗi xảy ra', isError: true);
      return;
    }

    if (mounted) {
      _showSnackBar('Cập nhật mật khẩu thành công!', isError: false);
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (route) => false,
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