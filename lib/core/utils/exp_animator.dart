import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class ExpAnimator {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static void show(int amount) {
    if (navigatorKey.currentState == null || navigatorKey.currentState!.overlay == null) return;
    
    final overlay = navigatorKey.currentState!.overlay!;
    late OverlayEntry entry;
    
    entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: MediaQuery.of(context).size.height * 0.3,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      '+$amount EXP',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms, curve: Curves.easeOut)
              .scale(begin: const Offset(0.5, 0.5), end: const Offset(1.2, 1.2), duration: 400.ms, curve: Curves.elasticOut)
              .then(delay: 600.ms)
              .moveY(end: -100, duration: 800.ms, curve: Curves.easeIn)
              .fadeOut(duration: 500.ms)
              .callback(callback: (_) {
                entry.remove();
              }),
            ),
          ),
        );
      },
    );

    overlay.insert(entry);
  }
}
