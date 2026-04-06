import 'package:flutter/material.dart';

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Color? borderColor;       // Màu viền tùy chỉnh
  final String? errorText;        // Thông báo lỗi
  final ValueChanged<String>? onChanged;
  final Color? fillColor;         // Màu nền field (mặc định trắng)
  final Widget? suffixIcon;       // Icon bên phải (dùng cho mắt hiện/ẩn mật khẩu)

  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.borderColor,
    this.errorText,
    this.onChanged,
    this.fillColor = Colors.white,  // mặc định trắng
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final primaryGreen = const Color(0xFF4CAF50);
    final accentGreen = const Color(0xFF66BB6A);
    final greyLight = Colors.grey[400]!;

    return TextField(
      controller: controller,
      obscureText: obscure,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.black87, fontSize: 16),
      decoration: InputDecoration(
        // Hint text
        hintText: hint,
        hintStyle: TextStyle(color: greyLight, fontSize: 15),

        // Icon bên trái
        prefixIcon: Icon(
          icon,
          color: borderColor ?? primaryGreen,
          size: 22,
        ),

        // Icon bên phải (nếu có)
        suffixIcon: suffixIcon,

        // Nền field
        filled: true,
        fillColor: fillColor,

        // Viền bình thường
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: borderColor ?? greyLight,
            width: 1.5,
          ),
        ),

        // Viền khi focus
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: borderColor ?? accentGreen,
            width: 2.0,
          ),
        ),

        // Viền khi có lỗi
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1.5,
          ),
        ),

        // Viền focus + lỗi
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 2.0,
          ),
        ),

        // Padding bên trong
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 16,
        ),

        // Hiển thị lỗi nếu có
        errorText: errorText,
        errorStyle: const TextStyle(
          color: Colors.redAccent,
          fontSize: 12,
        ),
      ),
      cursorColor: primaryGreen,
    );
  }
}