class BadgeModel {
  final String id; // user_badge id
  final String userId;
  final String badgeId;
  final String name;
  final String? description;
  final String icon;

  BadgeModel({
    required this.id,
    required this.userId,
    required this.badgeId,
    required this.name,
    this.description,
    required this.icon,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    return BadgeModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      badgeId: json['badge_id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      icon: json['icon'] ?? '',
    );
  }
}
