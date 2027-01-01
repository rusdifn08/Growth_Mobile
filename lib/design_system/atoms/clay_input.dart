import 'package:flutter/material.dart';
import 'package:clay_containers/clay_containers.dart';
import '../theme/app_colors.dart';

class ClayInput extends StatelessWidget {
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextEditingController? controller;
  final Widget? suffixIcon;

  const ClayInput({
    super.key,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.controller,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return ClayContainer(
      depth: -25, // Efek Emboss (Tenggelam)
      emboss: true,
      color: AppColors.surfaceClay,
      borderRadius: 15,
      spread: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        child: TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hintText,
            hintStyle: const TextStyle(color: AppColors.textMuted),
            icon: Icon(icon, color: AppColors.primaryLight),
            suffixIcon: suffixIcon,
          ),
          style: const TextStyle(color: AppColors.textMain),
        ),
      ),
    );
  }
}
