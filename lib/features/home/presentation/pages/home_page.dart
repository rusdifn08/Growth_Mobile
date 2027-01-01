import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'dart:ui';
import 'dart:async';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:home_widget/home_widget.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/ota_service.dart';
import '../../../../design_system/atoms/glass_card.dart';
import '../widgets/organisms/neumorphic_dashboard_card.dart';

// Import providers
import '../../../todo/presentation/providers/todo_provider.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../money/presentation/providers/money_provider.dart';
import '../../../notes/presentation/providers/notes_provider.dart';

import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/nav_provider.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';
import '../../../gamification/data/models/user_stats_model.dart';
import '../../../gamification/presentation/providers/shop_provider.dart';
import '../../../gamification/data/models/shop_model.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      OtaService.checkForUpdates(context);
    });
  }

  Future<void> _pinWidget(BuildContext context, String dataKey, String title) async {
    try {
      await HomeWidget.saveWidgetData<String>('widget_title', title);
      await HomeWidget.updateWidget(
        name: 'HomeWidgetProvider',
        iOSName: 'HomeWidgetProvider',
      );
      await HomeWidget.requestPinWidget(
        name: 'HomeWidgetProvider',
        androidName: 'HomeWidgetProvider',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Widget added to home screen!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pin widget: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 2), (Timer timer) {
      if (_currentPage < 3) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  String _formatIDR(double amount) {
    String formatted = amount.abs().toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    return amount < 0 ? '-Rp $formatted' : 'Rp $formatted';
  }

  String _getTierSvg(Color color) {
    String hexColor = '#${color.value.toRadixString(16).substring(2, 8)}';
    return '''<svg width="24" height="24" viewBox="0 0 24 24" fill="$hexColor" xmlns="http://www.w3.org/2000/svg">
      <path d="M12 2L15.09 8.26L22 9.27L17 14.14L18.18 21.02L12 17.77L5.82 21.02L7 14.14L2 9.27L8.91 8.26L12 2Z" />
    </svg>''';
  }

  double _calculateTierProgress(int exp, GamificationTier current, GamificationTier next) {
    if (next.expRequired <= current.expRequired) return 1.0;
    return ((exp - current.expRequired) / (next.expRequired - current.expRequired)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    // Watch Real Data
    final todos = ref.watch(todoProvider);
    final habits = ref.watch(habitProvider);
    final money = ref.watch(moneyProvider);
    final notes = ref.watch(notesProvider);
    
    final user = ref.watch(authProvider);
    final chatState = ref.watch(chatProvider);
    
    // Gamification Stats
    final userStats = ref.watch(userStatsProvider);
    final currentTier = TierData.getTierByLevel(userStats.tier);
    final nextTier = TierData.getTierByLevel(userStats.tier < 10 ? userStats.tier + 1 : 10);
    
    final completedTodos = todos.where((t) => t.isCompleted).length;
    final totalTodos = todos.length;
    
    final totalBalance = ref.read(moneyProvider.notifier).getTotalBalance();
    
    final inventoryAsync = ref.watch(inventoryProvider);
    String? equippedPetUrl;
    inventoryAsync.whenData((inv) {
      final pet = inv.where((i) => i.category == 'Pet' && i.isEquipped).firstOrNull;
      if (pet != null) equippedPetUrl = pet.imageUrl;
    });

    final totalIncome = money.where((tx) => !tx.isExpense).fold(0.0, (sum, tx) => sum + tx.amount);
    final totalExpense = money.where((tx) => tx.isExpense).fold(0.0, (sum, tx) => sum + tx.amount);
    final moneyProgress = totalIncome > 0 ? ((totalIncome - totalExpense) / totalIncome).clamp(0.0, 1.0) : 0.0;

    Color getTierColor(int tier) {
      switch (tier) {
        case 1: return const Color(0xFF8D5A3F); // Tier 1: Bronze/Brown
        case 2: return const Color(0xFFB0BEC5); // Tier 2: Silver
        case 3: return const Color(0xFFFFB300); // Tier 3: Gold
        case 4: return const Color(0xFF4FC3F7); // Tier 4: Light Blue
        case 5: return const Color(0xFFAB47BC); // Tier 5: Purple
        case 6: return const Color(0xFF81D4FA); // Tier 6: Ice Blue
        case 7: return const Color(0xFFFF9800); // Tier 7: Master Gold
        case 8: return const Color(0xFF5E35B1); // Tier 8: Cosmic Purple
        case 9: return const Color(0xFF90CAF9); // Tier 9: Ice Crown
        case 10: return const Color(0xFFFFD54F); // Tier 10: Dark Dragon Gold
        default: return Colors.grey;
      }
    }
    
    final tierColor = getTierColor(userStats.tier);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 20, bottom: 120),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Profile
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${user?.username ?? 'Guest'}!',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.grey.shade800),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: tierColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            children: [
                              SvgPicture.string(_getTierSvg(tierColor), width: 14, height: 14),
                              const SizedBox(width: 6),
                              Text(
                                'Tier ${currentTier.level}: ${currentTier.name}',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: tierColor),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.centerLeft,
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 1000),
                              curve: Curves.easeOutCubic,
                              tween: Tween<double>(begin: 0, end: _calculateTierProgress(userStats.exp, currentTier, nextTier)),
                              builder: (context, value, child) {
                                return FractionallySizedBox(
                                  widthFactor: value,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      gradient: LinearGradient(
                                        colors: [
                                          tierColor.withOpacity(0.5),
                                          tierColor,
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      context.push('/profile');
                    },
                    onLongPress: () {
                      if (user?.username == 'rusdifn08') {
                        // Gamemaster level up test
                        ref.read(userStatsProvider.notifier).addExp(1500); // Level up fast
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gamemaster: Added 1500 EXP!')));
                      }
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        // Glow Animation (Elegant Minimalist)
                        Container(
                          width: userStats.tier <= 5 ? 75 : 60,
                          height: userStats.tier <= 5 ? 75 : 60,
                          decoration: BoxDecoration(
                            shape: userStats.tier > 5 ? BoxShape.circle : BoxShape.rectangle,
                            borderRadius: userStats.tier <= 5 ? BorderRadius.circular(12) : null,
                            boxShadow: [
                              BoxShadow(color: tierColor.withOpacity(0.6), blurRadius: 16, spreadRadius: 2),
                            ],
                          ),
                        ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                         .fade(begin: 0.5, end: 1.0, duration: 2000.ms),
                        
                        // The Profile Picture
                        Container(
                          width: userStats.tier <= 5 ? 70 : 52, // Larger for tier 1-5 to fit the square border
                          height: userStats.tier <= 5 ? 70 : 52,
                          decoration: BoxDecoration(
                            shape: userStats.tier > 5 ? BoxShape.circle : BoxShape.rectangle,
                            borderRadius: userStats.tier <= 5 ? BorderRadius.circular(8) : null,
                            color: Colors.white,
                            image: DecorationImage(
                              image: NetworkImage(user?.avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${user?.username ?? 'default'}'),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        
                        // Tier Border Overlay from API
                        Container(
                          width: 82, // Sized perfectly to surround the avatar
                          height: 82,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage('${ApiClient.baseUrl}/gamification/border/${userStats.tier}'),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        
                        // Equipped Pet
                        if (equippedPetUrl != null)
                          Positioned(
                            bottom: -10,
                            right: -25,
                            child: Image.network(
                              equippedPetUrl!,
                              width: 50,
                              height: 50,
                              fit: BoxFit.contain,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2, end: 0),
          
          const SizedBox(height: 32),

          // Auto-swiping Carousel
          SizedBox(
            height: 250,
            child: PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(), // Makes manual swiping smoother and less rigid
              onPageChanged: (page) {
                setState(() {
                  _currentPage = page;
                });
              },
              children: [
                NeumorphicDashboardCard(
                  title: 'To Do List',
                  progress: totalTodos > 0 ? (completedTodos / totalTodos) : 0.0,
                  baseColor: const Color(0xFF1E3A8A), // Navy Blue
                  onTap: () => ref.read(navProvider.notifier).state = 2,
                  items: todos.take(3).map((t) => DashboardListItem(
                    title: t.title,
                    subtitle: t.subtitle,
                    isChecked: t.isCompleted,
                  )).toList(),
                ),
                NeumorphicDashboardCard(
                  title: 'Tracking Habits',
                  progress: habits.isNotEmpty ? habits.where((h) => h.isCompleted).length / habits.length : 0.0,
                  baseColor: const Color(0xFFFF7A51), // Coral
                  showLiquidOrb: false,
                  onTap: () => ref.read(navProvider.notifier).state = 1,
                  onLongPress: () => _pinWidget(context, 'habits', 'Habits'),
                  items: habits.take(3).map((h) => DashboardListItem(
                    title: h.title,
                    subtitle: '${h.streak} day streak',
                    showCheckbox: true,
                    isChecked: h.isCompleted,
                    onTap: () {
                      ref.read(habitProvider.notifier).toggleHabit(h.id);
                    },
                  )).toList(),
                ),
                NeumorphicDashboardCard(
                  title: 'Money Wallet',
                  progress: moneyProgress,
                  baseColor: const Color(0xFF2196F3), // Blue
                  onTap: () => ref.read(navProvider.notifier).state = 4,
                  items: [
                    DashboardListItem(
                      title: 'Current Balance',
                      subtitle: _formatIDR(totalBalance),
                      showCheckbox: false,
                    ),
                    if (money.isNotEmpty)
                      DashboardListItem(
                        title: 'Latest Trans.',
                        subtitle: '${money.first.isExpense ? '-' : '+'}${_formatIDR(money.first.amount)}',
                        showCheckbox: false,
                      )
                  ],
                ),
                NeumorphicDashboardCard(
                  title: 'My Notes',
                  progress: notes.isNotEmpty ? 1.0 : 0.0,
                  baseColor: const Color(0xFF9C27B0), // Purple
                  onTap: () => ref.read(navProvider.notifier).state = 5,
                  onLongPress: () => _pinWidget(context, 'notes', 'Notes'),
                  items: notes.take(3).map((n) => DashboardListItem(
                    title: n.title,
                    subtitle: n.tag,
                    showCheckbox: false,
                    onTap: () => ref.read(navProvider.notifier).state = 5,
                  )).toList(),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 500.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 16),
          
          // Page Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) => _buildIndicator(index)),
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 32),

          // Quick Access
          const Text(
            'Quick Access',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ).animate().fadeIn(delay: 300.ms),
          
          const SizedBox(height: 16),
          
          SizedBox(
            height: 115,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none, 
              children: [
                _buildGlassPillFeature(context, 'Habits', Icons.track_changes_rounded, const Color(0xFFFF7A51), const Color(0xFFFFD1C1), () => ref.read(navProvider.notifier).state = 1),
                const SizedBox(width: 16),
                _buildGlassPillFeature(context, 'To Do', Icons.check_circle_rounded, const Color(0xFF4CAF50), const Color(0xFFC8E6C9), () => ref.read(navProvider.notifier).state = 2),
                const SizedBox(width: 16),
                _buildGlassPillFeature(context, 'Money', Icons.account_balance_wallet_rounded, const Color(0xFF2196F3), const Color(0xFFBBDEFB), () => ref.read(navProvider.notifier).state = 4),
                const SizedBox(width: 16),
                _buildGlassPillFeature(context, 'Notes', Icons.edit_document, const Color(0xFF9C27B0), const Color(0xFFE1BEE7), () => ref.read(navProvider.notifier).state = 5),
              ],
            ),
          ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.2, end: 0),

          const SizedBox(height: 32),

          // More Features (Horizontal Scroll)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'More Features',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              TextButton(
                onPressed: () {
                  context.push('/all_features');
                },
                child: const Text('See All', style: TextStyle(color: Color(0xFF6B4EFF))),
              ),
            ],
          ).animate().fadeIn(delay: 500.ms),
          
          const SizedBox(height: 16),
          
          SizedBox(
            height: 120, // Height for horizontal cards
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              children: [
                _buildHorizontalActionTile(context, 'Quests', 'Daily Misi', Icons.explore_rounded, const Color(0xFFFF5252), null, () => context.push('/quests')),
                const SizedBox(width: 16),
                _buildHorizontalActionTile(context, 'Squads', 'Teams', Icons.group_work_rounded, const Color(0xFF3F51B5), null, () => context.push('/squads')),
                const SizedBox(width: 16),
                _buildHorizontalActionTile(context, 'Store', 'Buy Items', Icons.store_rounded, const Color(0xFF6B4EFF), null, () => context.push('/shop')),
                const SizedBox(width: 16),
                _buildHorizontalActionTile(context, 'Pro Planner', 'Time-blocking', Icons.calendar_month_rounded, const Color(0xFFFF9800), null, () => context.push('/planner')),
                const SizedBox(width: 16),
                _buildHorizontalActionTile(context, 'Chat', 'Messages', Icons.chat_bubble_rounded, const Color(0xFF00BCD4), 
                  chatState.unreadCount > 0 ? Badge(
                    label: Text(chatState.unreadCount.toString()),
                    child: Icon(Icons.chat_bubble_rounded, color: const Color(0xFF00BCD4), size: 24),
                  ) : null,
                  () => ref.read(navProvider.notifier).state = 3
                ),
                const SizedBox(width: 16),
                _buildHorizontalActionTile(context, 'Social', 'Community', Icons.public_rounded, const Color(0xFFE91E63), null, () => context.push('/social')),
              ],
            ),
          ).animate().fadeIn(delay: 600.ms).slideX(begin: 0.2, end: 0),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String subtitle, IconData icon, List<Color> gradientColors, double progress) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4), 
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const Icon(Icons.more_horiz, color: Colors.white),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          if (progress < 1.0) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white.withOpacity(0.2),
                valueColor: const AlwaysStoppedAnimation(Colors.white),
                minHeight: 6,
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildIndicator(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: _currentPage == index ? 24 : 8,
      decoration: BoxDecoration(
        color: _currentPage == index ? const Color(0xFF6B4EFF) : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _buildGlassPillFeature(BuildContext context, String title, IconData icon, Color iconColor, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.6),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade800)),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalActionTile(BuildContext context, String title, String subtitle, IconData icon, Color color, Widget? badgeWidget, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 24,
        child: SizedBox(
          width: 140, 
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: badgeWidget ?? Icon(icon, color: color, size: 24),
              ),
              const Spacer(),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
