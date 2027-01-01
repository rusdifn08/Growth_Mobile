import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../design_system/theme/app_colors.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Tunggu 3 detik, lalu navigasi ke halaman Login atau Home
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        final authUser = ref.read(authProvider);
        if (authUser != null) {
          context.go('/home');
        } else {
          context.go('/login');
        }
      }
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
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryLight.withOpacity(0.4),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/icon.png',
                width: 100,
                height: 100,
              ),
            ).animate()
              .scale(duration: 1000.ms, curve: Curves.elasticOut) // Bouncing in
              .shimmer(delay: 800.ms, duration: 1500.ms) // Efek kilau profesional
              .slideY(begin: 0.1, end: 0, duration: 800.ms),
            
            const SizedBox(height: 40),
            
            const Text(
              'Berkembang\nBersama',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppColors.textMain,
                height: 1.1,
                letterSpacing: -0.5,
              ),
            ).animate()
              .fadeIn(delay: 400.ms, duration: 800.ms)
              .slideY(begin: 0.2, end: 0, duration: 800.ms, curve: Curves.easeOutQuart),
          ],
        ),
      ),
    );
  }
}
