class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String icon;

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class UserAchievement {
  final String id;
  final String badgeId;
  final String unlockedAt;

  UserAchievement({
    required this.id,
    required this.badgeId,
    required this.unlockedAt,
  });

  factory UserAchievement.fromJson(Map<String, dynamic> json) {
    return UserAchievement(
      id: json['id'],
      badgeId: json['badge_id'],
      unlockedAt: json['unlocked_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'badge_id': badgeId,
      'unlocked_at': unlockedAt,
    };
  }
}

class BadgesData {
  static const List<AchievementBadge> allBadges = [
    AchievementBadge(id: 'streak_7', title: 'Konsistensi Awal', description: 'Mencapai streak 7 pada habit apapun.', icon: '🔥'),
    AchievementBadge(id: 'streak_30', title: 'Bulan Penuh Dedikasi', description: 'Mencapai streak 30 pada habit apapun.', icon: '🌟'),
    AchievementBadge(id: 'tier_5', title: 'Sang Vanguard', description: 'Mencapai Tier 5 (Vanguard).', icon: '⚔️'),
    AchievementBadge(id: 'tier_10', title: 'Zenith', description: 'Mencapai puncaknya. Tier 10.', icon: '👑'),
    AchievementBadge(id: 'money_master', title: 'Master Keuangan', description: 'Mencatat 5 transaksi keuangan.', icon: '💰'),
    AchievementBadge(id: 'todo_killer', title: 'Pembunuh Tugas', description: 'Menyelesaikan 10 To-Do List.', icon: '✅'),
  ];
  
  static AchievementBadge? getBadgeById(String id) {
    try {
      return allBadges.firstWhere((b) => b.id == id);
    } catch (e) {
      return null;
    }
  }
}
