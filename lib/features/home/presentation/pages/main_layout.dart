import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_page.dart';
import '../../../habit/presentation/pages/habit_page.dart';
import '../../../todo/presentation/pages/todo_page.dart';
import '../../../money/presentation/pages/money_page.dart';
import '../../../notes/presentation/pages/notes_page.dart';
import '../../../chat/presentation/pages/chat_list_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../../design_system/theme/app_colors.dart';

import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../../core/providers/nav_provider.dart';

class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  final List<Widget> _pages = [
    const HomePage(),
    const HabitPage(),
    const TodoPage(),
    const ChatListPage(),
    const MoneyPage(),
    const NotesPage(),
    const SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFF0E5), 
                  Color(0xFFF3E7FC), 
                  Color(0xFFEAF4FF), 
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: _pages[ref.watch(navProvider)],
          ),
        ],
      ),
      bottomNavigationBar: _buildAnimatedNavbar(),
    );
  }

  Widget _buildAnimatedNavbar() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.65),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNavItem(0, Icons.home_rounded, 'Home'),
              _buildNavItem(1, Icons.track_changes_rounded, 'Habits'),
              _buildNavItem(2, Icons.check_circle_rounded, 'Tasks'),
              _buildChatNavItem(3, Icons.chat_bubble_rounded, 'Chat'),
              _buildNavItem(4, Icons.account_balance_wallet_rounded, 'Money'),
              _buildNavItem(5, Icons.edit_document, 'Notes'),
              _buildNavItem(6, Icons.settings_rounded, 'Settings'),
            ],
          ),
        ),
      ),
    ).animate().slideY(begin: 1, end: 0, duration: 600.ms, curve: Curves.easeOutBack);
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = ref.watch(navProvider) == index;
    return GestureDetector(
      onTap: () => ref.read(navProvider.notifier).state = index,
      behavior: HitTestBehavior.opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutQuint,
          padding: EdgeInsets.symmetric(horizontal: isSelected ? 12.0 : 8.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: isSelected 
                ? const Border(top: BorderSide(color: AppColors.primary, width: 3)) 
                : null,
            boxShadow: isSelected ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: -2,
                offset: const Offset(0, -2), // Glow upward
              )
            ] : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                child: Icon(
                  icon,
                  color: isSelected ? AppColors.primary : Colors.grey.shade400,
                  size: 26,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.5, end: 0),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatNavItem(int index, IconData icon, String label) {
    final isSelected = ref.watch(navProvider) == index;
    final chatState = ref.watch(chatProvider);
    final unreadCount = chatState.unreadCount;

    return GestureDetector(
      onTap: () => ref.read(navProvider.notifier).state = index,
      behavior: HitTestBehavior.opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutQuint,
          padding: EdgeInsets.symmetric(horizontal: isSelected ? 12.0 : 8.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: isSelected 
                ? const Border(top: BorderSide(color: AppColors.primary, width: 3)) 
                : null,
            boxShadow: isSelected ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: -2,
                offset: const Offset(0, -2), // Glow upward
              )
            ] : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                child: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text(unreadCount.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                  backgroundColor: Colors.redAccent,
                  offset: const Offset(4, -4),
                  child: Icon(
                    icon,
                    color: isSelected ? AppColors.primary : Colors.grey.shade400,
                    size: 26,
                  ),
                ),
              ),
              if (isSelected) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.5, end: 0),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
