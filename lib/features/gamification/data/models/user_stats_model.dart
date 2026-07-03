class UserStats {
  final String id;
  final int exp;
  final int coins;
  final int tier;
  final String lastActive;
  final int freezeTickets;

  UserStats({
    required this.id,
    required this.exp,
    required this.coins,
    required this.tier,
    required this.lastActive,
    required this.freezeTickets,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      id: json['id'],
      exp: json['exp'],
      coins: json['coins'],
      tier: json['tier'],
      lastActive: json['last_active'],
      freezeTickets: json['freeze_tickets'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exp': exp,
      'coins': coins,
      'tier': tier,
      'last_active': lastActive,
      'freeze_tickets': freezeTickets,
    };
  }
  
  UserStats copyWith({
    String? id,
    int? exp,
    int? coins,
    int? tier,
    String? lastActive,
    int? freezeTickets,
  }) {
    return UserStats(
      id: id ?? this.id,
      exp: exp ?? this.exp,
      coins: coins ?? this.coins,
      tier: tier ?? this.tier,
      lastActive: lastActive ?? this.lastActive,
      freezeTickets: freezeTickets ?? this.freezeTickets,
    );
  }
}

class GamificationTier {
  final int level;
  final String name;
  final String philosophy;
  final int expRequired;
  
  const GamificationTier(this.level, this.name, this.philosophy, this.expRequired);
}

class TierData {
  static const List<GamificationTier> tiers = [
    GamificationTier(1, 'Spark', 'Percikan pertama.', 0),
    GamificationTier(2, 'Catalyst', 'Agen perubahan.', 100),
    GamificationTier(3, 'Momentum', 'Pergerakan yang stabil.', 350),
    GamificationTier(4, 'Architect', 'Sang perancang.', 975),
    GamificationTier(5, 'Vanguard', 'Pasukan garis depan.', 2537),
    GamificationTier(6, 'Mastermind', 'Sang perencana ulung.', 6443),
    GamificationTier(7, 'Prime', 'Kondisi puncak.', 16210),
    GamificationTier(8, 'Nova', 'Bintang yang meledak terang.', 40626),
    GamificationTier(9, 'Apex', 'Puncak rantai makanan.', 101665),
    GamificationTier(10, 'Zenith', 'Titik tertinggi di tata surya.', 254262),
  ];

  static GamificationTier getTierByLevel(int level) {
    return tiers.firstWhere((t) => t.level == level, orElse: () => tiers.last);
  }
  
  static GamificationTier getTierByExp(int exp) {
    GamificationTier current = tiers.first;
    for (var tier in tiers) {
      if (exp >= tier.expRequired) {
        current = tier;
      } else {
        break;
      }
    }
    return current;
  }
}
