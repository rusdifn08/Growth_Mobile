import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/badge_model.dart';
import '../../../../core/providers/auth_provider.dart';

final badgesProvider = StateNotifierProvider.family<BadgesNotifier, AsyncValue<List<BadgeModel>>, String>((ref, userId) {
  return BadgesNotifier(userId);
});

class BadgesNotifier extends StateNotifier<AsyncValue<List<BadgeModel>>> {
  final String userId;

  BadgesNotifier(this.userId) : super(const AsyncValue.loading()) {
    fetchBadges();
  }

  Future<void> fetchBadges() async {
    try {
      state = const AsyncValue.loading();
      final response = await ApiClient.dio.get('/badges/user/$userId');
      final data = (response.data as List).map((x) => BadgeModel.fromJson(x)).toList();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
