class QuestModel {
  final String id; // user_quest id
  final String questId;
  final String userId;
  final int progress;
  final bool isCompleted;
  final bool isClaimed;
  final String title;
  final String? description;
  final String questType;
  final int targetCount;
  final int rewardExp;
  final int rewardCoins;

  QuestModel({
    required this.id,
    required this.questId,
    required this.userId,
    required this.progress,
    required this.isCompleted,
    required this.isClaimed,
    required this.title,
    this.description,
    required this.questType,
    required this.targetCount,
    required this.rewardExp,
    required this.rewardCoins,
  });

  factory QuestModel.fromJson(Map<String, dynamic> json) {
    return QuestModel(
      id: json['id'] ?? '',
      questId: json['quest_id'] ?? '',
      userId: json['user_id'] ?? '',
      progress: json['progress'] ?? 0,
      isCompleted: json['is_completed'] ?? false,
      isClaimed: json['is_claimed'] ?? false,
      title: json['title'] ?? '',
      description: json['description'],
      questType: json['quest_type'] ?? '',
      targetCount: json['target_count'] ?? 1,
      rewardExp: json['reward_exp'] ?? 0,
      rewardCoins: json['reward_coins'] ?? 0,
    );
  }
}
