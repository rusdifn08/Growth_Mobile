import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'exp_animator.dart';

class InteractionAnimator {
  static void showInteraction(String actionName) {
    if (ExpAnimator.navigatorKey.currentState?.overlay == null) return;
    
    final overlayState = ExpAnimator.navigatorKey.currentState!.overlay!;
    OverlayEntry? entry;

    String emoji = "💖";
    String title = "Interaction!";
    
    switch (actionName) {
      case 'drink_water':
        emoji = "💧";
        title = "Drink Water!";
        break;
      case 'poop':
        emoji = "💩";
        title = "Poop Time!";
        break;
      case 'sleep':
        emoji = "🛌";
        title = "Going to Sleep";
        break;
      case 'thinking':
        emoji = "💭";
        title = "Thinking of You";
        break;
      default:
        emoji = "✨";
        title = "Ping!";
    }

    entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: 100, // Show at the top like a cute notification
          left: 20,
          right: 20,
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF7A51), Color(0xFFFFD700)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF7A51).withOpacity(0.5),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      emoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "Partner says:\n$title",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.left,
                    ),
                  ],
                ),
              ).animate()
               .scale(duration: 400.ms, curve: Curves.elasticOut)
               .slideY(begin: -1.0, end: 0, duration: 300.ms)
               .shimmer(delay: 400.ms, duration: 1000.ms)
               .fadeOut(delay: 2500.ms, duration: 500.ms),
            ),
          ),
        );
      },
    );

    overlayState.insert(entry);

    Future.delayed(const Duration(seconds: 3), () {
      entry?.remove();
    });
  }
}
