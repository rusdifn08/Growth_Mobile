import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class TodoCheckbox extends StatelessWidget {
  final bool isCompleted;
  final VoidCallback onTap;
  final Color activeColor;

  const TodoCheckbox({
    super.key,
    required this.isCompleted,
    required this.onTap,
    this.activeColor = const Color(0xFF4CAF50),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 300.ms,
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: isCompleted ? activeColor : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: isCompleted ? activeColor : Colors.grey.shade400,
            width: 2,
          ),
        ),
        child: isCompleted
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                .animate()
                .scale(curve: Curves.elasticOut)
            : null,
      ),
    );
  }
}
