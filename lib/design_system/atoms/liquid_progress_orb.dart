import 'dart:math' as math;
import 'package:flutter/material.dart';

class LiquidProgressOrb extends StatefulWidget {
  final double progress; // 0.0 to 1.0
  final Color liquidColor;
  final double size;

  const LiquidProgressOrb({
    super.key,
    required this.progress,
    required this.liquidColor,
    this.size = 120.0,
  });

  @override
  State<LiquidProgressOrb> createState() => _LiquidProgressOrbState();
}

class _LiquidProgressOrbState extends State<LiquidProgressOrb> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.1),
        boxShadow: [
          // Inner shadow for glass orb effect
          BoxShadow(
            color: Colors.white.withOpacity(0.5),
            blurRadius: 10,
            spreadRadius: -5,
            offset: const Offset(-5, -5),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            spreadRadius: -5,
            offset: const Offset(5, 5),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _LiquidPainter(
                    progress: widget.progress,
                    color: widget.liquidColor,
                    animationValue: _animationController.value,
                  ),
                  size: Size(widget.size, widget.size),
                );
              },
            ),
            // Glossy overlay
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.5),
                  radius: 0.8,
                  colors: [
                    Colors.white.withOpacity(0.4),
                    Colors.transparent,
                    Colors.black.withOpacity(0.1),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
            Text(
              '${(widget.progress * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                shadows: [
                  Shadow(color: Colors.black26, offset: Offset(1, 1), blurRadius: 4),
                ]
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double animationValue;

  _LiquidPainter({
    required this.progress,
    required this.color,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    // Height of the liquid (inverted because y=0 is top)
    final fillHeight = size.height * (1.0 - progress);

    // Wave parameters
    final amplitude = size.height * 0.05;
    final waveCount = 2; // how many waves fit in the width

    path.moveTo(0, size.height);
    path.lineTo(0, fillHeight);

    for (double i = 0; i <= size.width; i++) {
      // sine wave calculation
      // shift phase based on animationValue
      final x = i;
      final y = fillHeight + math.sin((i / size.width * waveCount * math.pi * 2) + (animationValue * math.pi * 2)) * amplitude;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();

    // Draw background liquid (lighter, shifted phase)
    final bgPaint = Paint()
      ..color = color.withOpacity(0.5)
      ..style = PaintingStyle.fill;
    final bgPath = Path();
    bgPath.moveTo(0, size.height);
    bgPath.lineTo(0, fillHeight);
    for (double i = 0; i <= size.width; i++) {
      final x = i;
      final y = fillHeight + math.sin((i / size.width * waveCount * math.pi * 2) + (animationValue * math.pi * 2 + math.pi)) * amplitude;
      bgPath.lineTo(x, y);
    }
    bgPath.lineTo(size.width, size.height);
    bgPath.close();

    canvas.drawPath(bgPath, bgPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
           oldDelegate.progress != progress ||
           oldDelegate.color != color;
  }
}
