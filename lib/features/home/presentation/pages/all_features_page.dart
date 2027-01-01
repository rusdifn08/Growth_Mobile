import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../design_system/atoms/glass_card.dart';

class AllFeaturesPage extends StatelessWidget {
  const AllFeaturesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final features = [
      {'title': 'To Do List', 'subtitle': 'Manage tasks', 'icon': Icons.check_circle_rounded, 'color': const Color(0xFF4CAF50), 'route': '/todo'},
      {'title': 'Habit Tracker', 'subtitle': 'Build habits', 'icon': Icons.track_changes_rounded, 'color': const Color(0xFFFF7A51), 'route': '/habit'},
      {'title': 'Focus Mode', 'subtitle': 'Pomodoro timer', 'icon': Icons.timer_rounded, 'color': const Color(0xFF2196F3), 'route': '/focus'},
      {'title': 'My Notes', 'subtitle': 'Write ideas', 'icon': Icons.edit_document, 'color': const Color(0xFF9C27B0), 'route': '/notes'},
      {'title': 'Pro Planner', 'subtitle': 'Time-blocking & Auto-Plan', 'icon': Icons.calendar_month_rounded, 'color': const Color(0xFFFF9800), 'route': '/planner'},
      {'title': 'Money Wallet', 'subtitle': 'Track expenses', 'icon': Icons.account_balance_wallet_rounded, 'color': const Color(0xFF8BC34A), 'route': '/money'},
      {'title': 'KPI Dashboard', 'subtitle': 'SLA Metrics', 'icon': Icons.analytics_rounded, 'color': const Color(0xFF6B4EFF), 'route': '/kpi'},
      {'title': 'Social Community', 'subtitle': 'Share progress', 'icon': Icons.public_rounded, 'color': const Color(0xFF3F51B5), 'route': '/social'},
      {'title': 'Chatting', 'subtitle': 'Talk to friends', 'icon': Icons.chat_bubble_rounded, 'color': const Color(0xFF00BCD4), 'route': '/chat'},
      {'title': 'Music Player', 'subtitle': 'Lo-Fi beats', 'icon': Icons.headphones_rounded, 'color': const Color(0xFFE91E63), 'route': '/music'},
      {'title': 'My Profile', 'subtitle': 'Settings & Avatar', 'icon': Icons.person_rounded, 'color': const Color(0xFF607D8B), 'route': '/profile'},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Very light clean background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('All Features', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w900, fontSize: 24)),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.85,
        ),
        itemCount: features.length,
        itemBuilder: (context, index) {
          final feature = features[index];
          return GestureDetector(
            onTap: () => context.push(feature['route'] as String),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6F8), // Soft card background color to match the image
                borderRadius: BorderRadius.circular(24),
                // Soft white inner shadow / very soft drop shadow for that neomorphic clean look
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: (feature['color'] as Color).withOpacity(0.12), // Soft pastel circle
                      shape: BoxShape.circle,
                    ),
                    child: Icon(feature['icon'] as IconData, color: feature['color'] as Color, size: 32),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    feature['title'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black87),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    feature['subtitle'] as String,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.1, end: 0, duration: 400.ms);
        },
      ),
    );
  }
}
