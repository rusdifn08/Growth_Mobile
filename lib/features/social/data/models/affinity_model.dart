class AffinityConnection {
  final String id;
  final String requesterId;
  final String receiverId;
  final String affinityType; // partner, bro, bestie, confidant
  final String status; // pending, accepted
  final String createdAt;

  AffinityConnection({
    required this.id,
    required this.requesterId,
    required this.receiverId,
    required this.affinityType,
    required this.status,
    required this.createdAt,
  });

  factory AffinityConnection.fromJson(Map<String, dynamic> json) {
    return AffinityConnection(
      id: json['id'],
      requesterId: json['requester_id'],
      receiverId: json['receiver_id'],
      affinityType: json['affinity_type'],
      status: json['status'],
      createdAt: json['created_at'],
    );
  }
}
