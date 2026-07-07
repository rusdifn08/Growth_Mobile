import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/quest_model.dart';
import '../../../../core/providers/auth_provider.dart';

final questsProvider = StateNotifierProvider<QuestsNotifier, AsyncValue<List<QuestModel>>>((ref) {
  final user = ref.watch(authProvider);
  return QuestsNotifier(user?.id);
});

class QuestsNotifier extends StateNotifier<AsyncValue<List<QuestModel>>> {
  final String? userId;

  QuestsNotifier(this.userId) : super(const AsyncValue.loading()) {
    if (userId != null) {
      fetchQuests();
    }
  }

  Future<void> fetchQuests() async {
    if (userId == null) return;
    try {
      state = const AsyncValue.loading();
      final response = await ApiClient.dio.get('/quests/daily/$userId');
      final data = (response.data as List).map((x) => QuestModel.fromJson(x)).toList();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> claimQuest(String userQuestId) async {
    try {
      await ApiClient.dio.post('/quests/claim/$userQuestId');
      // Refresh quests after claiming
      fetchQuests();
      return true;
    } catch (e) {
      return false;
    }
  }
}
