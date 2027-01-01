import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/network/api_client.dart';
import 'package:dio/dio.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';
import '../../../gamification/data/models/user_stats_model.dart';
import '../../../gamification/presentation/providers/badges_provider.dart';
import '../../../gamification/data/models/achievement_model.dart';

import 'package:file_picker/file_picker.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {

  void _showEditProfileDialog(BuildContext context, WidgetRef ref) {
    final user = ref.read(authProvider);
    final usernameController = TextEditingController(text: user?.username ?? '');
    String? newAvatarUrl = user?.avatarUrl;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white.withOpacity(0.9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w900)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      FilePickerResult? result = await FilePicker.pickFiles(type: FileType.image);
                      if (result != null) {
                        setState(() => isSubmitting = true);
                        try {
                          FormData formData = FormData.fromMap({
                            "file": await MultipartFile.fromFile(result.files.single.path!, filename: result.files.single.name),
                          });
                          final response = await ApiClient.dio.post('/upload', data: formData);
                          setState(() {
                            newAvatarUrl = response.data['url'];
                            isSubmitting = false;
                          });
                        } catch (e) {
                          setState(() => isSubmitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to upload image')));
                        }
                      }
                    },
                    child: CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(newAvatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${user?.username ?? 'default'}'),
                      child: isSubmitting ? const CircularProgressIndicator() : const Align(
                        alignment: Alignment.bottomRight,
                        child: CircleAvatar(radius: 12, backgroundColor: Colors.white, child: Icon(Icons.camera_alt, size: 14, color: Colors.black)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: usernameController,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    setState(() => isSubmitting = true);
                    try {
                      await ref.read(authProvider.notifier).updateProfile(usernameController.text, newAvatarUrl);
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      setState(() => isSubmitting = false);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update profile')));
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _showAddFriendDialog(BuildContext context, WidgetRef ref) {
    final codeController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white.withOpacity(0.9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text('Add Friend', style: TextStyle(fontWeight: FontWeight.w900)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Enter your friend\'s 6-digit Social Code:', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
                    decoration: InputDecoration(
                      hintText: '000000',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFF6B4EFF), width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    if (codeController.text.length != 6) return;
                    setState(() => isSubmitting = true);
                    try {
                      // 1. Search for friend first
                      final response = await ApiClient.dio.get('/friends/search/${codeController.text}');
                      final friendUsername = response.data['username'];
                      
                      if (context.mounted) {
                        setState(() => isSubmitting = false);
                        Navigator.pop(context); // close input dialog
                        
                        // 2. Show confirmation dialog
                        showDialog(
                          context: context,
                          builder: (context2) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            title: const Text('Send Friend Request?', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 40,
                                  backgroundImage: NetworkImage('https://api.dicebear.com/7.x/avataaars/png?seed=$friendUsername'),
                                ),
                                const SizedBox(height: 16),
                                Text(friendUsername, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context2), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B4EFF)),
                                onPressed: () async {
                                  try {
                                    final user = ref.read(authProvider);
                                    await ApiClient.dio.post('/friends', data: {
                                      'sender_id': user?.id ?? '',
                                      'friend_code': codeController.text,
                                    });
                                    if (context2.mounted) {
                                      Navigator.pop(context2);
                                      ScaffoldMessenger.of(context2).showSnackBar(
                                        const SnackBar(content: Text('Friend request sent!'), backgroundColor: Colors.green),
                                      );
                                    }
                                  } catch (e) {
                                    if (context2.mounted) {
                                      Navigator.pop(context2);
                                      ScaffoldMessenger.of(context2).showSnackBar(
                                        const SnackBar(content: Text('Error sending request'), backgroundColor: Colors.red),
                                      );
                                    }
                                  }
                                },
                                child: const Text('Send Request', style: TextStyle(color: Colors.white)),
                              )
                            ],
                          )
                        );
                      }
                    } on DioException {
                      if (context.mounted) {
                        setState(() => isSubmitting = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Friend code not found!'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B4EFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isSubmitting 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Search', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          }
        );
      },
    );
  }

  IconData _getIconForBadge(String iconStr) {
    if (iconStr.contains('ðŸ')) return Icons.emoji_events; // fallback for corrupted
    switch (iconStr) {
      case '🏆': return Icons.emoji_events;
      case '🔥': return Icons.local_fire_department;
      case '🛡️': return Icons.shield;
      case '🌟': return Icons.star;
      case '🎯': return Icons.track_changes;
      case '👑': return Icons.workspace_premium;
      case '😴': return Icons.bedtime;
      default: return Icons.military_tech;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final userStats = ref.watch(userStatsProvider);
    final currentTier = TierData.getTierByLevel(userStats.tier);

    Color getTierColor(int tier) {
      switch (tier) {
        case 1: return Colors.grey.shade400; // Spark
        case 2: return Colors.lightGreen; // Catalyst
        case 3: return Colors.green; // Momentum
        case 4: return Colors.blue; // Architect
        case 5: return Colors.indigo; // Vanguard
        case 6: return Colors.purple; // Mastermind
        case 7: return Colors.deepPurple; // Prime
        case 8: return Colors.orangeAccent; // Nova
        case 9: return Colors.redAccent; // Apex
        case 10: return Colors.amberAccent; // Zenith
        default: return Colors.grey;
      }
    }
    
    final tierColor = getTierColor(userStats.tier);
    
    // Fatigue detection
    final lastActiveDate = DateTime.tryParse(userStats.lastActive) ?? DateTime.now();
    final isTired = DateTime.now().difference(lastActiveDate).inDays >= 1;

    final friendCodeString = user?.friendCode ?? '------';
    // Format friend code to be easily readable: 123 456
    final formattedCode = friendCodeString.length == 6 
        ? '${friendCodeString.substring(0,3)} ${friendCodeString.substring(3,6)}' 
        : friendCodeString;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Profile', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w900)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF6B4EFF)),
            onPressed: () => _showEditProfileDialog(context, ref),
          )
        ],
      ),
      body: Stack(
        children: [
          // Dynamic gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFEAF4FF), Color(0xFFF3E7FC), Color(0xFFFFF0E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  // Avatar Section
                  Center(
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                // The Profile Picture
                                Container(
                                  width: userStats.tier <= 5 ? 120 : 100, 
                                  height: userStats.tier <= 5 ? 120 : 100,
                                  decoration: BoxDecoration(
                                    shape: userStats.tier > 5 ? BoxShape.circle : BoxShape.rectangle,
                                    borderRadius: userStats.tier <= 5 ? BorderRadius.circular(16) : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: tierColor.withOpacity(0.6),
                                        blurRadius: 24,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 8),
                                      )
                                    ],
                                    image: DecorationImage(
                                      image: NetworkImage(user?.avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${user?.username ?? 'default'}'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                // The Tier Border Image Overlay
                                Container(
                                  width: 140, 
                                  height: 140,
                                  decoration: BoxDecoration(
                                    image: DecorationImage(
                                      image: NetworkImage('${ApiClient.baseUrl}/gamification/border/${userStats.tier}'),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ],
                            ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                            if (isTired)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.bedtime, color: Colors.blue, size: 24),
                                ).animate().shake(duration: 1.seconds, hz: 4),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(user?.username ?? 'Guest', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.black87)).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: tierColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('Tier ${currentTier.level}: ${currentTier.name}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: tierColor)),
                            ).animate().fadeIn(delay: 200.ms),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: (isTired ? Colors.orange : Colors.green).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(isTired ? 'Tired' : 'Energetic', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isTired ? Colors.orange : Colors.green)),
                            ).animate().fadeIn(delay: 200.ms),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Gamification Store Card
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5)),
                          ],
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('My Coins', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.monetization_on, color: Colors.white, size: 28),
                                    const SizedBox(width: 8),
                                    Text('${userStats.coins}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                                  ],
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: () {
                                context.push('/shop');
                              },
                              icon: const Icon(Icons.storefront, color: Colors.orange),
                              label: const Text('Open Store', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ).animate().slideY(begin: 0.1, end: 0, delay: 250.ms).fadeIn(delay: 250.ms),
                  
                  const SizedBox(height: 24),
                  
                  // Trophy Room
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 8, bottom: 12),
                        child: Text('Trophy Room', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black87)),
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final user = ref.watch(authProvider);
                          if (user == null) return const SizedBox();
                          
                          final badgesState = ref.watch(badgesProvider(user.id));
                          
                          return badgesState.when(
                            data: (badges) {
                              if (badges.isEmpty) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: Colors.white),
                                  ),
                                  child: Column(
                                    children: const [
                                      Icon(Icons.military_tech, size: 48, color: Colors.grey),
                                      SizedBox(height: 8),
                                      Text('Belum ada lencana.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                      Text('Selesaikan misi untuk mulai mengoleksi!', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                    ],
                                  ),
                                );
                              }

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 16,
                                  crossAxisSpacing: 16,
                                  childAspectRatio: 0.75,
                                ),
                                itemCount: badges.length,
                                itemBuilder: (context, index) {
                                  final badge = badges[index];
                                  return Column(
                                    children: [
                                      Container(
                                        height: 70,
                                        width: 70,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          boxShadow: [
                                            BoxShadow(color: Colors.orange.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 5))
                                          ],
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                        child: Center(child: Icon(_getIconForBadge(badge.icon), size: 32, color: Colors.white)),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        badge.name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (e, st) => const Center(child: Text('Error loading badges')),
                          );
                        },
                      ),
                    ],
                  ).animate().slideY(begin: 0.1, end: 0, delay: 280.ms).fadeIn(delay: 280.ms),

                  const SizedBox(height: 24),
                  
                  // Friend Code Card
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.6),
                          border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('My Social Code', style: TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    Text(formattedCode, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 6, color: Color(0xFF6B4EFF))),
                                  ],
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6B4EFF).withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.copy_rounded, color: Color(0xFF6B4EFF), size: 28),
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: friendCodeString));
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Friend code copied!'), backgroundColor: Colors.green));
                                    },
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 24),
                            Divider(color: Colors.black.withOpacity(0.05)),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () => _showAddFriendDialog(context, ref),
                                icon: const Icon(Icons.person_add_rounded, color: Color(0xFF9C27B0)),
                                label: const Text('Add a Friend', style: TextStyle(color: Color(0xFF9C27B0), fontSize: 16, fontWeight: FontWeight.bold)),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  backgroundColor: const Color(0xFF9C27B0).withOpacity(0.05),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ).animate().slideY(begin: 0.1, end: 0, delay: 300.ms).fadeIn(delay: 300.ms),
                  
                  const SizedBox(height: 48),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.1),
                        foregroundColor: Colors.redAccent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        ref.read(authProvider.notifier).logout();
                        context.go('/login');
                      },
                      child: const Text('Log Out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ).animate().slideY(begin: 0.1, end: 0, delay: 400.ms).fadeIn(delay: 400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
