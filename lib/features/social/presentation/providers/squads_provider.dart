import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/squad_model.dart';
import '../../../../core/providers/auth_provider.dart';

final squadsProvider = StateNotifierProvider<SquadsNotifier, AsyncValue<List<SquadMemberModel>>>((ref) {
  return SquadsNotifier();
});

class SquadsNotifier extends StateNotifier<AsyncValue<List<SquadMemberModel>>> {
  SquadsNotifier() : super(const AsyncValue.loading());

  Future<void> fetchSquadLeaderboard(String squadId) async {
    try {
      state = const AsyncValue.loading();
      final response = await ApiClient.dio.get('/squads/$squadId/leaderboard');
      final data = (response.data as List).map((x) => SquadMemberModel.fromJson(x)).toList();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<SquadModel?> createSquad(String name, String description, String userId) async {
    try {
      final response = await ApiClient.dio.post('/squads', data: {
        'name': name,
        'description': description,
        'user_id': userId,
      });
      return SquadModel.fromJson(response.data);
    } catch (e) {
      return null;
    }
  }
}
