import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../design_system/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Tunggu 3 detik, lalu navigasi ke halaman Login
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) context.go('/login');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.5),
                    blurRadius: 40,
                    spreadRadius: 15,
                  ),
                ],
              ),
              child: const Icon(
                Icons.rocket_launch_rounded,
                size: 80,
                color: Colors.white,
              ),
            ).animate()
              .scale(duration: 800.ms, curve: Curves.easeOutBack) // Bouncing in
              .shimmer(delay: 1000.ms, duration: 1500.ms) // Efek kilau profesional
              .slideY(begin: 0.1, end: 0, duration: 600.ms),
            
            const SizedBox(height: 40),
            
            const Text(
              'Mobile\nProductivity',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppColors.textMain,
                height: 1.1,
                letterSpacing: -0.5,
              ),
            ).animate()
              .fadeIn(delay: 400.ms, duration: 600.ms)
              .slideY(begin: 0.3, end: 0, duration: 600.ms, curve: Curves.easeOutQuad),
          ],
        ),
      ),
    );
  }
}
