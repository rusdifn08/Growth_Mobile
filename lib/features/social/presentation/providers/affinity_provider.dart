import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../data/models/affinity_model.dart';
import 'package:flutter/material.dart';

class AffinityState {
  final List<AffinityConnection> connections;
  final bool isLoading;

  AffinityState({this.connections = const [], this.isLoading = false});

  AffinityState copyWith({List<AffinityConnection>? connections, bool? isLoading}) {
    return AffinityState(
      connections: connections ?? this.connections,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

final affinityProvider = StateNotifierProvider<AffinityNotifier, AffinityState>((ref) {
  final authState = ref.watch(authProvider);
  return AffinityNotifier(authState?.id);
});

class AffinityNotifier extends StateNotifier<AffinityState> {
  final String? currentUserId;

  AffinityNotifier(this.currentUserId) : super(AffinityState()) {
    if (currentUserId != null) {
      fetchAffinities();
    }
  }

  Future<void> fetchAffinities() async {
    if (currentUserId == null) return;
    state = state.copyWith(isLoading: true);
    try {
      final response = await ApiClient.dio.get('/affinity/user/$currentUserId');
      if (response.statusCode == 200) {
        final List data = response.data;
        final connections = data.map((e) => AffinityConnection.fromJson(e)).toList();
        state = state.copyWith(connections: connections, isLoading: false);
      }
    } catch (e) {
      debugPrint('Error fetching affinities: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> requestAffinity(String receiverId, String affinityType) async {
    if (currentUserId == null) return false;
    try {
      final response = await ApiClient.dio.post('/affinity/request', data: {
        'requester_id': currentUserId,
        'receiver_id': receiverId,
        'affinity_type': affinityType,
      });
      if (response.statusCode == 200) {
        await fetchAffinities();
        return true;
      }
    } catch (e) {
      debugPrint('Error requesting affinity: $e');
    }
    return false;
  }

  Future<bool> respondAffinity(String id, String status) async {
    try {
      final response = await ApiClient.dio.put('/affinity/respond/$id', data: {
        'status': status,
      });
      if (response.statusCode == 200) {
        await fetchAffinities();
        return true;
      }
    } catch (e) {
      debugPrint('Error responding affinity: $e');
    }
    return false;
  }

  Future<bool> sendInteraction(String receiverId, String action) async {
    if (currentUserId == null) return false;
    try {
      final response = await ApiClient.dio.post('/affinity/interact', data: {
        'sender_id': currentUserId,
        'receiver_id': receiverId,
        'action': action,
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error sending interaction: $e');
    }
    return false;
  }
}
