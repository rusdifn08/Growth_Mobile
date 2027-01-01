import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../design_system/theme/app_colors.dart';
import '../../../../core/services/ota_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Settings',
            style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w900,
                fontSize: 24)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8))
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white,
                    backgroundImage: NetworkImage(user?.avatarUrl ??
                        'https://api.dicebear.com/7.x/avataaars/png?seed=${user?.username ?? 'default'}'),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.username ?? 'Guest User',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Friend Code: ${user?.friendCode ?? '------'}',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.push('/profile'),
                    icon: const Icon(Icons.edit_rounded, color: Colors.white),
                  )
                ],
              ),
            ).animate().fadeIn().slideY(begin: 0.1, end: 0),

            const SizedBox(height: 32),
            const Text('Account',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87))
                .animate()
                .fadeIn(delay: 100.ms),
            const SizedBox(height: 12),
            _buildSettingsGroup([
              _buildSettingTile(
                  Icons.person_outline_rounded,
                  'Personal Information',
                  'Update your name and bio',
                  () => context.push('/profile')),
              _buildSettingTile(Icons.lock_outline_rounded, 'Security',
                  'Change password & 2FA', () {}),
            ]).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 24),
            const Text('System & Updates',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87))
                .animate()
                .fadeIn(delay: 300.ms),
            const SizedBox(height: 12),
            _buildSettingsGroup([
              _buildSettingTile(
                Icons.system_update_rounded,
                'OTA Updates',
                'Check for new features',
                () => OtaService.checkForUpdates(
                  context,
                  showNoUpdateMessage: true,
                ),
                iconColor: Colors.green,
              ),
              _buildSettingTile(Icons.notifications_outlined, 'Notifications',
                  'Customize alerts', () {}),
              _buildSettingTile(Icons.dark_mode_outlined, 'Appearance',
                  'Dark mode, colors', () {}),
            ]).animate().fadeIn(delay: 400.ms),

            const SizedBox(height: 24),
            const Text('Support',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87))
                .animate()
                .fadeIn(delay: 500.ms),
            const SizedBox(height: 12),
            _buildSettingsGroup([
              _buildSettingTile(Icons.help_outline_rounded, 'Help & FAQ',
                  'Get answers', () {}),
              _buildSettingTile(Icons.privacy_tip_outlined, 'Privacy Policy',
                  'Data usage', () {}),
            ]).animate().fadeIn(delay: 600.ms),

            const SizedBox(height: 32),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  ref.read(authProvider.notifier).logout();
                  context.go('/login');
                },
                icon: const Icon(Icons.logout_rounded, color: Colors.red),
                label: const Text('Log Out',
                    style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ),
            ).animate().fadeIn(delay: 700.ms),
            const SizedBox(height: 80), // Padding for navbar
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSettingTile(
      IconData icon, String title, String subtitle, VoidCallback onTap,
      {Color iconColor = AppColors.primary}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 24),
      ),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.bold, color: Colors.black87)),
      subtitle: Text(subtitle,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
      trailing: Icon(Icons.arrow_forward_ios_rounded,
          size: 16, color: Colors.grey.shade400),
    );
  }
}
