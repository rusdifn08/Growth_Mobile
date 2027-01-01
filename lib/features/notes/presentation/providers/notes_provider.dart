import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/providers/auth_provider.dart';

class Note {
  final String id;
  final String title;
  final String content;
  final String date;
  final String tag;
  final Color color;
  final String? deadline;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.date,
    required this.tag,
    required this.color,
    this.deadline,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      date: json['date'],
      tag: json['tag'],
      color: Color(int.parse(json['color'].toString().replaceAll('#', '0xFF'))),
      deadline: json['deadline'],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date,
      'tag': tag,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'deadline': deadline,
    };
  }
}

class NotesNotifier extends StateNotifier<List<Note>> {
  final String? userId;

  NotesNotifier(this.userId) : super([]) {
    _loadFromCache();
    if (userId != null) {
      fetchNotes();
    }
  }

  void _loadFromCache() {
    final data = LocalStorageService.getList('cached_notes');
    if (data != null) {
      state = data.map((item) => Note.fromJson(item as Map<String, dynamic>)).toList();
    }
  }

  void _saveToCache(List<Note> notes) {
    final data = notes.map((e) => e.toJson()).toList();
    LocalStorageService.saveList('cached_notes', data);
  }

  Future<void> fetchNotes() async {
    if (userId == null) return;
    try {
      final response = await ApiClient.dio.get('/notes/user/$userId');
      final List<dynamic> data = response.data;
      state = data.map((item) => Note.fromJson(item)).toList();
      _saveToCache(state);
    } catch (e) {
      debugPrint('Error fetching notes: $e');
    }
  }

  Future<void> addNote(Note note) async {
    if (userId == null) return;
    state = [note, ...state];
    _saveToCache(state);

    try {
      final hexColor = '#${note.color.value.toRadixString(16).substring(2)}';
      final response = await ApiClient.dio.post('/notes', data: {
        'user_id': userId,
        'title': note.title,
        'content': note.content,
        'date': note.date,
        'tag': note.tag,
        'color': hexColor,
        'deadline': note.deadline,
      });
      final newNote = Note.fromJson(response.data);
      state = state.map((n) => n.id == note.id ? newNote : n).toList();
      _saveToCache(state);
    } catch (e) {
      debugPrint('Error adding note: $e');
      state = state.where((n) => n.id != note.id).toList();
      _saveToCache(state);
    }
  }

  Future<void> updateNote(String id, {required String title, required String content, required String date, required String tag, required Color color, String? deadline}) async {
    final oldNote = state.firstWhere((n) => n.id == id);
    final newNote = Note(
      id: id,
      title: title,
      content: content,
      date: date,
      tag: tag,
      color: color,
      deadline: deadline,
    );

    state = state.map((n) => n.id == id ? newNote : n).toList();
    _saveToCache(state);

    try {
      final hexColor = '#${color.value.toRadixString(16).substring(2)}';
      await ApiClient.dio.put('/notes/$id', data: {
        'title': title,
        'content': content,
        'date': date,
        'tag': tag,
        'color': hexColor,
        'deadline': deadline,
      });
    } catch (e) {
      debugPrint('Error updating note: $e');
      // Revert if needed, but keeping optimistic update is fine
    }
  }

  Future<void> deleteNote(String id) async {
    state = state.where((n) => n.id != id).toList();
    _saveToCache(state);

    try {
      await ApiClient.dio.delete('/notes/$id');
    } catch (e) {
      debugPrint('Error deleting note: $e');
    }
  }
}

final notesProvider = StateNotifierProvider<NotesNotifier, List<Note>>((ref) {
  final authState = ref.watch(authProvider);
  return NotesNotifier(authState?.id);
});
