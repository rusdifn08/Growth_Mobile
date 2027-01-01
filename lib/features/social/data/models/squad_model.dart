class SquadModel {
  final String id;
  final String name;
  final String? description;
  final int level;
  final int exp;

  SquadModel({
    required this.id,
    required this.name,
    this.description,
    required this.level,
    required this.exp,
  });

  factory SquadModel.fromJson(Map<String, dynamic> json) {
    return SquadModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      level: json['level'] ?? 1,
      exp: json['exp'] ?? 0,
    );
  }
}

class SquadMemberModel {
  final String id;
  final String squadId;
  final String userId;
  final String role;
  final String username;
  final String? avatarUrl;

  SquadMemberModel({
    required this.id,
    required this.squadId,
    required this.userId,
    required this.role,
    required this.username,
    this.avatarUrl,
  });

  factory SquadMemberModel.fromJson(Map<String, dynamic> json) {
    return SquadMemberModel(
      id: json['id'] ?? '',
      squadId: json['squad_id'] ?? '',
      userId: json['user_id'] ?? '',
      role: json['role'] ?? 'member',
      username: json['username'] ?? '',
      avatarUrl: json['avatar_url'],
    );
  }
}
