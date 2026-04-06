import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/grid_painter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../../providers/auth_provider.dart';
import '../../widgets/auth_button.dart';
import '../../widgets/auth_text_field.dart';
import '../../../../routes/app_routers.dart';

class VerifyRegisterPage extends StatefulWidget {
  const VerifyRegisterPage({super.key});

  @override
  State<VerifyRegisterPage> createState() => _VerifyRegisterPageState();
}

class _VerifyRegisterPageState extends State<VerifyRegisterPage> with SingleTickerProviderStateMixin {
  final otpController = TextEditingController();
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
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args == null) {
      return const Scaffold(
        body: Center(child: Text('Thiếu dữ liệu đăng ký')),
      );
    }

    final name = args['name'] as String;
    final email = args['email'] as String;
    final password = args['password'] as String;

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
          // 1. LỚP NỀN: Lưới Grid
          Positioned.fill(
            child: CustomPaint(
              painter: GridPainter(AppColors.primary),
            ),
          ),

          // 2. HỌA TIẾT TRANG TRÍ
          Positioned(
            bottom: -30,
            left: -40,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: math.pi / 12,
                child: const Icon(Icons.eco, size: 280, color: AppColors.primary),
              ),
            ),
          ),

          // 3. HIỆU ỨNG LASER SCAN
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

                    // INPUT OTP
                    _buildFadeIn(
                      AuthTextField(
                        controller: otpController,
                        hint: 'Nhập mã xác thực OTP',
                        icon: Icons.mark_email_read_outlined,
                        borderColor: AppColors.primary.withOpacity(0.2),
                      ),
                      0.3,
                    ),

                    const SizedBox(height: 35),
                    _buildFadeIn(_buildVerifyButton(name, email, password), 0.4),
                    
                    const SizedBox(height: 25),
                    _buildFadeIn(_buildResendSection(), 0.5),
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
        child: Icon(Icons.verified_user_outlined, size: 60, color: AppColors.primary),
      ),
    );
  }

  Widget _buildTitleSection(String email) {
    return Column(
      children: [
        Text(
          'Xác thực tài khoản',
          style: TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800,
            color: AppColors.textDark, letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(color: AppColors.textLight, fontSize: 14, height: 1.5),
            children: [
              const TextSpan(text: 'Mã xác thực đã được gửi đến email:\n'),
              TextSpan(
                text: email,
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyButton(String name, String email, String password) {
    return Consumer<AuthProvider>(
      builder: (_, auth, __) {
        return SizedBox(
          width: double.infinity,
          height: 58,
          child: AuthButton(
            text: auth.isLoading ? 'Đang xác thực...' : 'Xác nhận',
            backgroundColor: AppColors.primary,
            textColor: AppColors.white,
            onPressed: auth.isLoading ? null : () => _handleVerify(auth, name, email, password),
          ),
        );
      },
    );
  }

  Widget _buildResendSection() {
    return Column(
      children: [
        const Text("Bạn chưa nhận được mã?", style: TextStyle(color: AppColors.textLight)),
        TextButton(
          onPressed: () {
            // Logic gửi lại mã ở đây nếu cần
          },
          child: const Text(
            "Gửi lại mã ngay",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Future<void> _handleVerify(AuthProvider auth, String name, String email, String password) async {
    final otp = otpController.text.trim();

    if (otp.isEmpty) {
      _showSnackBar('Vui lòng nhập mã OTP', isError: true);
      return;
    }

    await auth.verifyRegister(
      name: name,
      email: email,
      password: password,
      otp: otp,
    );

    if (auth.error != null) {
      _showSnackBar(auth.error!, isError: true);
      return;
    }

    if (mounted) {
      _showSnackBar('Xác thực thành công! Chào mừng bạn.', isError: false);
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