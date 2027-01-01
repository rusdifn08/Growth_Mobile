import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../services/local_storage_service.dart';

class User {
  final String id;
  final String username;
  final String? friendCode;
  final String? avatarUrl;

  User({required this.id, required this.username, this.friendCode, this.avatarUrl});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      friendCode: json['friend_code'],
      avatarUrl: json['avatar_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'friend_code': friendCode,
      'avatar_url': avatarUrl,
    };
  }
}

class AuthNotifier extends StateNotifier<User?> {
  AuthNotifier() : super(null);

  void setUser(User user) {
    state = user;
  }
  
  void setOfflineUser(String username) {
    state = User(
      id: 'offline-uuid',
      username: username,
      friendCode: username == 'rusdifn8' ? '123456' : '654321',
    );
  }

  Future<void> updateProfile(String newUsername, String? newAvatarUrl) async {
    if (state == null) return;
    try {
      final response = await ApiClient.dio.put('/auth/profile/${state!.id}', data: {
        'username': newUsername,
        'avatar_url': newAvatarUrl,
      });
      state = User.fromJson(response.data);
      // Persist to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(state!.toJson()));
    } catch (e) {
      print('Failed to update profile: $e');
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await LocalStorageService.remove('auth_token');
    } catch (_) {}
    state = null;
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, User?>((ref) {
  return AuthNotifier();
});
