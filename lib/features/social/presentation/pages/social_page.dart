import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../design_system/theme/app_colors.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';
import '../../../gamification/data/models/user_stats_model.dart';
import '../../../../core/network/api_client.dart';
import '../providers/affinity_provider.dart';

class SocialPage extends ConsumerStatefulWidget {
  const SocialPage({super.key});

  @override
  ConsumerState<SocialPage> createState() => _SocialPageState();
}

class _SocialPageState extends ConsumerState<SocialPage> {
  List<dynamic> _leaderboard = [];
  List<dynamic> _feed = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSocialData();
  }

  Future<void> _fetchSocialData() async {
    try {
      final leadRes = await ApiClient.dio.get('/social/leaderboard');
      final feedRes = await ApiClient.dio.get('/social/feed');
      setState(() {
        _leaderboard = leadRes.data['leaderboard'] ?? [];
        _feed = feedRes.data['feed'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      print('Failed to fetch social data: $e');
      setState(() => _isLoading = false);
    }
  }

  Color getTierColor(int tier) {
    switch (tier) {
      case 1: return Colors.grey.shade400;
      case 2: return Colors.lightGreen;
      case 3: return Colors.green;
      case 4: return Colors.blue;
      case 5: return Colors.indigo;
      case 6: return Colors.purple;
      case 7: return Colors.deepPurple;
      case 8: return Colors.orangeAccent;
      case 9: return Colors.redAccent;
      case 10: return Colors.amberAccent;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userStats = ref.watch(userStatsProvider);
    final affinityState = ref.watch(affinityProvider);
    final currentTier = TierData.getTierByLevel(userStats.tier);

    // Compute slots
    final accepted = affinityState.connections.where((c) => c.status == 'accepted').toList();
    final partnerCount = accepted.where((c) => c.affinityType == 'partner').length;
    final broCount = accepted.where((c) => c.affinityType == 'bro').length;
    final bestieCount = accepted.where((c) => c.affinityType == 'bestie').length;
    final confidantCount = accepted.where((c) => c.affinityType == 'confidant').length;
    
    // Pending requests
    final pendingRequests = affinityState.connections.where((c) => c.status == 'pending' && c.receiverId == ref.read(affinityProvider.notifier).currentUserId).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Basecamp', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black87)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add, color: AppColors.primary),
            onPressed: () => context.push('/profile'),
          )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- Affinity Section Banner ---
                  GestureDetector(
                    onTap: () => context.push('/affinity'),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: Row(
                        children: [
                          const Text('🌟', style: TextStyle(fontSize: 36)),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Affinity Connections', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              const Text('Pasangan · Saudara · Sahabat · Kepercayaan', style: TextStyle(color: Colors.white70, fontSize: 11)),
                              if (pendingRequests.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.amber,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${pendingRequests.length} permintaan masuk!',
                                    style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 18),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
                  const SizedBox(height: 32),
                  // ----------------------------

                  const Text('Leaderboard', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  const Text('Bersama mencapai target. Peringkat tertinggi di Basecamp!', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade100, width: 2),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Leaderboard from Backend API
                        if (_leaderboard.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Belum ada data.', style: TextStyle(color: Colors.grey)),
                          )
                        else
                          ..._leaderboard.map((entry) {
                            final tierLevel = entry['tier'] as int;
                            final exp = entry['exp'] as int;
                            final username = entry['username'] as String;
                            final avatarUrl = entry['avatar_url'] as String?;
                            
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: getTierColor(tierLevel), width: 2),
                                ),
                                child: CircleAvatar(
                                  backgroundImage: NetworkImage(avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=$username'),
                                ),
                              ),
                              title: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Tier $tierLevel'),
                              trailing: Text('$exp EXP', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                            );
                          }).toList(),
                      ],
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                  
                  const SizedBox(height: 32),
                  const Text('Live Activity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 16),
                  
                  // Live Feed from Backend
                  if (_feed.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Belum ada aktivitas di Basecamp.', style: TextStyle(color: Colors.grey))),
                    )
                  else
                    ..._feed.map((feed) {
                      final username = feed['username'] ?? 'User';
                      final action = feed['action_type'];
                      final desc = feed['description'];
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade100, width: 1.5),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 4, offset: const Offset(0, 2))]
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.notifications_active_rounded, color: AppColors.primary, size: 24),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      style: const TextStyle(color: Colors.black87, fontSize: 14),
                                      children: [
                                        TextSpan(text: '$username ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        TextSpan(text: desc),
                                      ]
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(action, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            )
                          ],
                        ),
                      ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.1, end: 0);
                    }).toList(),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildAffinitySlot(String label, int current, int max, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text('$current / $max', style: TextStyle(color: color.withOpacity(0.8), fontSize: 12)),
        ],
      ),
    );
  }
}

