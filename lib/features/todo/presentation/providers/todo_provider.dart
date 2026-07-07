import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/database/database_helper.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/network/api_client.dart';

class Todo {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final Color color;
  final String? icon;
  bool isCompleted;
  final String? createdAt;
  final String? userId;

  Todo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.color,
    this.icon,
    this.isCompleted = false,
    this.createdAt,
    this.userId,
  });

  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id'],
      title: json['title'],
      subtitle: json['subtitle'],
      category: json['category'],
      color: Color(int.parse(json['color'].toString().replaceAll('#', '0xFF'))),
      icon: json['icon'],
      isCompleted: json['is_completed'] == 1 || json['is_completed'] == true,
      createdAt: json['createdAt'] ?? json['created_at'],
      userId: json['user_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'icon': icon,
      'is_completed': isCompleted ? 1 : 0,
      'createdAt': createdAt ?? DateTime.now().toIso8601String(),
      'user_id': userId,
    };
  }
}

class TodoNotifier extends StateNotifier<List<Todo>> {
  final Ref ref;
  final String? userId;

  TodoNotifier(this.ref, this.userId) : super([]) {
    _loadFromDB();
  }

  Future<void> _loadFromDB() async {
    if (userId == null) {
      state = [];
      return;
    }
    
    // First try fetching from backend for source of truth
    try {
      final response = await ApiClient.dio.get('/todos/user/$userId');
      final List<dynamic> data = response.data;
      final List<Todo> backendTodos = data.map((json) => Todo.fromJson(json)).toList();
      
      // Update local DB to match backend
      final db = await DatabaseHelper.instance.database;
      await db.delete('todos', where: 'user_id = ?', whereArgs: [userId]);
      for (final t in backendTodos) {
        await db.insert('todos', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      
      state = backendTodos;
    } catch (e) {
      print('Failed to fetch from backend: $e');
      // Fallback to local DB
      final db = await DatabaseHelper.instance.database;
      final List<Map<String, dynamic>> maps = await db.query('todos', where: 'user_id = ?', whereArgs: [userId]);
      state = List.generate(maps.length, (i) => Todo.fromJson(maps[i]));
    }
  }

  Future<void> addTodo(Todo todo) async {
    if (userId == null) return;
    final todoWithUser = Todo(
      id: todo.id,
      title: todo.title,
      subtitle: todo.subtitle,
      category: todo.category,
      color: todo.color,
      icon: todo.icon,
      isCompleted: todo.isCompleted,
      createdAt: todo.createdAt,
      userId: userId,
    );

    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'todos',
      todoWithUser.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    state = [...state, todoWithUser];

    // Sync with backend
    try {
      await ApiClient.dio.post('/todos', data: {
        'user_id': userId,
        'title': todoWithUser.title,
        'subtitle': todoWithUser.subtitle,
        'category': todoWithUser.category,
        'color': '#${todoWithUser.color.value.toRadixString(16).substring(2)}',
        'icon': todoWithUser.icon ?? '',
      });
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  Future<void> toggleTodo(String id) async {
    final db = await DatabaseHelper.instance.database;
    final todo = state.firstWhere((t) => t.id == id);
    final newIsCompleted = !todo.isCompleted;
    
    await db.update(
      'todos',
      {'is_completed': newIsCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (newIsCompleted) {
      ref.read(userStatsProvider.notifier).addExp(10); // 10 EXP per to-do
    }

    final newTodo = Todo(
      id: todo.id,
      title: todo.title,
      subtitle: todo.subtitle,
      category: todo.category,
      color: todo.color,
      icon: todo.icon,
      isCompleted: newIsCompleted,
      createdAt: todo.createdAt,
      userId: todo.userId,
    );

    state = [
      for (final t in state)
        if (t.id == id) newTodo else t
    ];

    // Sync with backend
    try {
      await ApiClient.dio.patch('/todos/$id');
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  Future<void> updateTodo(String id, {required String title, required String subtitle, required String category, required Color color}) async {
    final db = await DatabaseHelper.instance.database;
    final oldTodo = state.firstWhere((t) => t.id == id);
    
    final newTodo = Todo(
      id: id,
      title: title,
      subtitle: subtitle,
      category: category,
      color: color,
      icon: oldTodo.icon,
      isCompleted: oldTodo.isCompleted,
      createdAt: oldTodo.createdAt,
      userId: oldTodo.userId,
    );

    await db.update(
      'todos',
      newTodo.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );

    state = [
      for (final t in state)
        if (t.id == id) newTodo else t
    ];

    try {
      await ApiClient.dio.put('/todos/$id', data: {
        'title': title,
        'subtitle': subtitle,
        'category': category,
        'color': '#${color.value.toRadixString(16).substring(2)}',
        'icon': newTodo.icon ?? '',
      });
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  Future<void> deleteTodo(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
    state = state.where((todo) => todo.id != id).toList();

    // Sync with backend
    try {
      await ApiClient.dio.delete('/todos/$id');
    } catch (e) {
      print('Backend sync failed: $e');
    }
  }

  // Calculate completion rate for a specific date
  Future<double> getCompletionRateForDate(DateTime date) async {
    if (userId == null) return 0.0;
    final db = await DatabaseHelper.instance.database;
    final dateStr = date.toIso8601String().substring(0, 10);
    
    final todosForDate = await db.query('todos', where: 'createdAt LIKE ? AND user_id = ?', whereArgs: ['$dateStr%', userId]);
    if (todosForDate.isEmpty) return 0.0;
    
    final completedCount = todosForDate.where((t) => t['is_completed'] == 1).length;
    return completedCount / todosForDate.length;
  }
}

final todoProvider = StateNotifierProvider<TodoNotifier, List<Todo>>((ref) {
  final authState = ref.watch(authProvider);
  return TodoNotifier(ref, authState?.id);
});
