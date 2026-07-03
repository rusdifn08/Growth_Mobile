import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';

class FocusSession {
  final String id;
  final int durationMinutes;
  final String taskName;
  final String completedAt;

  FocusSession({
    required this.id,
    required this.durationMinutes,
    required this.taskName,
    required this.completedAt,
  });

  factory FocusSession.fromJson(Map<String, dynamic> json) {
    return FocusSession(
      id: json['id'],
      durationMinutes: json['duration_minutes'],
      taskName: json['task_name'],
      completedAt: json['completed_at'],
    );
  }
}

class FocusNotifier extends StateNotifier<List<FocusSession>> {
  FocusNotifier() : super([]) {
    fetchSessions();
  }

  Future<void> fetchSessions() async {
    try {
      final response = await ApiClient.dio.get('/focus');
      final List<dynamic> data = response.data;
      state = data.map((item) => FocusSession.fromJson(item)).toList();
    } catch (e) {
      debugPrint('Error fetching focus sessions: $e');
    }
  }

  Future<void> saveSession(int minutes, String taskName) async {
    try {
      final response = await ApiClient.dio.post('/focus', data: {
        'duration_minutes': minutes,
        'task_name': taskName,
      });
      final newSession = FocusSession.fromJson(response.data);
      state = [newSession, ...state];
    } catch (e) {
      debugPrint('Error saving focus session: $e');
    }
  }
}

final focusProvider = StateNotifierProvider<FocusNotifier, List<FocusSession>>((ref) {
  return FocusNotifier();
});
