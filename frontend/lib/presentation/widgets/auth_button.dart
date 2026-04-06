import 'package:flutter/material.dart';

class AuthButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;           // Thêm để hiển thị loading khi đang xử lý
  final Color? backgroundColor;   // Tùy chỉnh màu nền (mặc định xanh lá từ logo)
  final Color? textColor;         // Tùy chỉnh màu chữ
  final double? height;           // Tùy chỉnh chiều cao nếu cần
  final double borderRadius;      // Bo góc tùy chỉnh

  const AuthButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.textColor,
    this.height = 56,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final primaryGreen = backgroundColor ?? const Color(0xFF4CAF50); // Màu chính từ logo
    final textWhite = textColor ?? Colors.white;
    final disabledColor = Colors.grey[400]!;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed, // Disable khi loading
        style: ElevatedButton.styleFrom(
          backgroundColor: isLoading ? disabledColor : primaryGreen,
          foregroundColor: textWhite,
          elevation: 4, // Shadow nhẹ để nổi bật
          shadowColor: primaryGreen.withOpacity(0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          textStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                text,
                style: TextStyle(color: textWhite),
              ),
      ),
    );
  }
}