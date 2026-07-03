import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../../data/models/achievement_model.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../todo/presentation/providers/todo_provider.dart';
import '../../../money/presentation/providers/money_provider.dart';
import 'user_stats_provider.dart';

final achievementProvider = StateNotifierProvider<AchievementNotifier, List<UserAchievement>>((ref) {
  return AchievementNotifier(ref);
});

class AchievementNotifier extends StateNotifier<List<UserAchievement>> {
  final Ref ref;

  AchievementNotifier(this.ref) : super([]) {
    _loadFromDB();
  }

  Future<void> _loadFromDB() async {
    final db = await DatabaseHelper.instance.database;
    final List<Map<String, dynamic>> maps = await db.query('user_achievements');
    state = List.generate(maps.length, (i) => UserAchievement.fromJson(maps[i]));
  }

  Future<void> _unlockBadge(String badgeId) async {
    // Check if already unlocked
    if (state.any((a) => a.badgeId == badgeId)) return;

    final newAchievement = UserAchievement(
      id: '${badgeId}_${DateTime.now().millisecondsSinceEpoch}',
      badgeId: badgeId,
      unlockedAt: DateTime.now().toIso8601String(),
    );

    final db = await DatabaseHelper.instance.database;
    await db.insert('user_achievements', newAchievement.toJson());
    
    state = [...state, newAchievement];
    
    // Give bonus EXP for unlocking a badge
    ref.read(userStatsProvider.notifier).addExp(100); 
  }

  Future<void> evaluateAchievements() async {
    // 1. Evaluate Habit Streaks
    final habits = ref.read(habitProvider);
    for (var h in habits) {
      if (h.streak >= 7) await _unlockBadge('streak_7');
      if (h.streak >= 30) await _unlockBadge('streak_30');
    }

    // 2. Evaluate Gamification Tier
    final userStats = ref.read(userStatsProvider);
    if (userStats.tier >= 5) await _unlockBadge('tier_5');
    if (userStats.tier >= 10) await _unlockBadge('tier_10');

    // 3. Evaluate Money Transactions (Using 5 for demo instead of 50)
    final money = ref.read(moneyProvider);
    if (money.length >= 5) await _unlockBadge('money_master');
    
    // 4. Evaluate Todos (Using 10 for demo instead of 100)
    final todos = ref.read(todoProvider);
    final completedTodos = todos.where((t) => t.isCompleted).length;
    if (completedTodos >= 10) await _unlockBadge('todo_killer');
  }
}
