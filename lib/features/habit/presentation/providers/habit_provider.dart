import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';

class Habit {
  final String id;
  final String title;
  final IconData icon;
  final String iconName;
  final Color color;
  final int streak;
  final String category;
  final String? description;
  final String? frequencyType; // 'daily', 'weekly', 'interval'
  final int? frequencyTarget; // e.g. 3 (times a week), or 2 (every 2 days)
  bool isCompleted;
  final String? userId;

  Habit({
    required this.id,
    required this.title,
    required this.icon,
    required this.iconName,
    required this.color,
    required this.streak,
    required this.category,
    this.description,
    this.frequencyType = 'daily',
    this.frequencyTarget,
    this.isCompleted = false,
    this.userId,
  });

  factory Habit.fromJson(Map<String, dynamic> json) {
    IconData getIcon(String i) {
      switch(i) {
        case 'water': return Icons.water_drop_rounded;
        case 'poop': return Icons.spa_rounded;
        case 'exercise': return Icons.directions_run_rounded;
        case 'read': return Icons.menu_book_rounded;
        case 'code': return Icons.code_rounded;
        case 'sleep': return Icons.bed_rounded;
        default: return Icons.star_rounded;
      }
    }
    
    return Habit(
      id: json['id'],
      title: json['title'],
      icon: getIcon(json['iconName'] ?? 'star'),
      iconName: json['iconName'] ?? 'star',
      color: Color(int.parse((json['color'] ?? '#4CAF50').toString().replaceAll('#', '0xFF'))),
      streak: json['streak'] ?? 0,
      category: json['category'] ?? 'General',
      description: json['description'],
      frequencyType: json['frequency_type'],
      frequencyTarget: json['frequency_target'],
      isCompleted: json['isCompleted'] == 1,
      userId: json['user_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'iconName': iconName,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'streak': streak,
      'category': category,
      'description': description,
      'frequency_type': frequencyType,
      'frequency_target': frequencyTarget,
      'createdAt': DateTime.now().toIso8601String(),
      'user_id': userId,
    };
  }
}

class HabitNotifier extends StateNotifier<List<Habit>> {
  final Ref ref;
  final String? userId;

  HabitNotifier(this.ref, this.userId) : super([]) {
    _loadFromDB();
  }


  Future<void> _loadFromDB() async {
    if (userId == null) {
      state = [];
      return;
    }
    final db = await DatabaseHelper.instance.database;
    final habitData = await db.query('habits', where: 'user_id = ?', whereArgs: [userId]);
    
    final today = DateTime.now().toIso8601String().substring(0, 10);
    
    List<Habit> loadedHabits = [];
    for (var item in habitData) {
      final habitMap = Map<String, dynamic>.from(item);
      final logs = await db.query('habit_logs', 
        where: 'habit_id = ? AND date = ?', 
        whereArgs: [habitMap['id'], today]
      );
      habitMap['isCompleted'] = logs.isNotEmpty ? logs.first['is_completed'] : 0;
      loadedHabits.add(Habit.fromJson(habitMap));
    }
    
    state = loadedHabits;
  }

  Future<void> addHabit(Habit habit) async {
    if (userId == null) return;
    final db = await DatabaseHelper.instance.database;
    final habitWithUser = Habit(
      id: habit.id,
      title: habit.title,
      icon: habit.icon,
      iconName: habit.iconName,
      color: habit.color,
      streak: habit.streak,
      category: habit.category,
      description: habit.description,
      frequencyType: habit.frequencyType,
      frequencyTarget: habit.frequencyTarget,
      isCompleted: habit.isCompleted,
      userId: userId,
    );
    await db.insert('habits', habitWithUser.toMap());
    state = [...state, habitWithUser];
    // Sync with backend
    try {
      await ApiClient.dio.post('/habits', data: {
        'user_id': userId,
        'title': habitWithUser.title,
        'subtitle': habitWithUser.description ?? '',
        'category': habitWithUser.category,
        'target_days': habitWithUser.frequencyTarget ?? 7,
        'color': '#${habitWithUser.color.value.toRadixString(16).substring(2)}',
        'icon': habitWithUser.iconName,
      });
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }


  Future<void> toggleHabit(String id) async {
    final habit = state.firstWhere((h) => h.id == id);
    final db = await DatabaseHelper.instance.database;
    
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final timeLogged = now.toIso8601String();
    
    final newIsCompleted = !habit.isCompleted;
    
    if (newIsCompleted) {
      await db.insert('habit_logs', {
        'id': '${id}_$today',
        'user_id': userId,
        'habit_id': id,
        'date': today,
        'time_logged': timeLogged,
        'is_completed': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      
      ref.read(userStatsProvider.notifier).addExp(15); // 15 EXP per habit check
    } else {
      await db.delete('habit_logs', where: 'habit_id = ? AND date = ?', whereArgs: [id, today]);
    }

    final newStreak = newIsCompleted ? habit.streak + 1 : (habit.streak - 1 < 0 ? 0 : habit.streak - 1);
    await db.update('habits', {'streak': newStreak}, where: 'id = ?', whereArgs: [id]);
    
    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.patch('/habits/$id');
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  
  
  Future<void> updateHabit(String id, {required String title, required String description, required String category, required Color color, required String iconName}) async {
    final db = await DatabaseHelper.instance.database;
    final habit = state.firstWhere((h) => h.id == id);
    
    await db.update('habits', {
      'title': title,
      'description': description,
      'category': category,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'iconName': iconName,
    }, where: 'id = ?', whereArgs: [id]);
    
    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.put('/habits/$id', data: {
        'title': title,
        'subtitle': description,
        'category': category,
        'target_days': habit.frequencyTarget ?? 7,
        'color': '#${color.value.toRadixString(16).substring(2)}',
        'icon': iconName,
      });
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  Future<void> deleteHabit(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
    await db.delete('habit_logs', where: 'habit_id = ?', whereArgs: [id]);
    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.delete('/habits/$id');
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  Future<Map<String, double>> getWeeklyCompletionRate(DateTime startOfWeek, DateTime endOfWeek) async {
    if (userId == null) return {};
    final db = await DatabaseHelper.instance.database;
    final habits = await db.query('habits', where: 'user_id = ?', whereArgs: [userId]);
    final totalHabits = habits.length;
    
    if (totalHabits == 0) return {};

    final Map<String, double> completionRates = {};
    
    for (int i = 0; i <= endOfWeek.difference(startOfWeek).inDays; i++) {
      final targetDate = startOfWeek.add(Duration(days: i));
      final dateStr = targetDate.toIso8601String().substring(0, 10);
      
      final logs = await db.query('habit_logs', where: 'date = ? AND is_completed = 1 AND user_id = ?', whereArgs: [dateStr, userId]);
      completionRates[dateStr] = logs.length / totalHabits;
    }
    
    return completionRates;
  }
}

final habitProvider = StateNotifierProvider<HabitNotifier, List<Habit>>((ref) {
  final authState = ref.watch(authProvider);
  return HabitNotifier(ref, authState?.id);
});
