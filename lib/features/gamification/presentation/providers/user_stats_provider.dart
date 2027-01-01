import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/exp_animator.dart';
import '../../data/models/user_stats_model.dart';

final userStatsProvider = StateNotifierProvider<UserStatsNotifier, UserStats>((ref) {
  final user = ref.watch(authProvider);
  return UserStatsNotifier(user?.id);
});

class UserStatsNotifier extends StateNotifier<UserStats> {
  final String? userId;

  UserStatsNotifier(this.userId)
      : super(UserStats(
            id: userId ?? 'default_user',
            exp: 0,
            coins: 0,
            tier: 1,
            lastActive: DateTime.now().toIso8601String(),
            freezeTickets: 0)) {
    if (userId != null) {
      _loadStats();
    }
  }

  Future<void> _loadStats() async {
    if (userId == null) return;
    try {
      // Fetch from Backend API
      final response = await ApiClient.dio.get('/gamification/profile/$userId');
      if (response.statusCode == 200) {
        final data = response.data['stats'];
        final stats = UserStats.fromJson(data);
        state = stats;
        
        // Cache to local DB
        final db = await DatabaseHelper.instance.database;
        final existing = await db.query('user_stats', where: 'id = ?', whereArgs: [userId]);
        if (existing.isEmpty) {
          await db.insert('user_stats', stats.toJson());
        } else {
          await db.update('user_stats', stats.toJson(), where: 'id = ?', whereArgs: [userId]);
        }
      }
    } catch (e) {
      // Fallback to local DB
      final db = await DatabaseHelper.instance.database;
      final List<Map<String, dynamic>> maps = await db.query('user_stats', where: 'id = ?', whereArgs: [userId]);
      if (maps.isNotEmpty) {
        state = UserStats.fromJson(maps.first);
      }
    }
  }

  Future<void> addExp(int amount) async {
    // In a real app, this should call an API. 
    // For now we simulate it locally to keep the Gamemaster level up test working.
    final newExp = state.exp + amount;
    final currentTier = TierData.getTierByExp(state.exp);
    final nextTier = TierData.getTierByExp(newExp);
    
    int newCoins = state.coins;
    
    if (nextTier.level > currentTier.level) {
      newCoins += (nextTier.level * 50).toInt();
    }

    final newStats = state.copyWith(
      exp: newExp,
      coins: newCoins,
      tier: nextTier.level,
      lastActive: DateTime.now().toIso8601String(),
    );
    
    state = newStats;
    // We don't have a direct API to just add EXP yet, but we'll save locally.
    if (userId != null) {
      final db = await DatabaseHelper.instance.database;
      await db.update('user_stats', newStats.toJson(), where: 'id = ?', whereArgs: [userId]);
    }

    // Trigger aesthetic EXP animation!
    ExpAnimator.show(amount);
  }

  Future<void> useFreezeTicket() async {
    if (state.freezeTickets > 0) {
      final newStats = state.copyWith(
        freezeTickets: state.freezeTickets - 1,
        lastActive: DateTime.now().toIso8601String(),
      );
      state = newStats;
      if (userId != null) {
        final db = await DatabaseHelper.instance.database;
        await db.update('user_stats', newStats.toJson(), where: 'id = ?', whereArgs: [userId]);
      }
    }
  }

  // Reload forces a sync from backend (used after shop purchases)
  Future<void> reload() async {
    await _loadStats();
  }
}
