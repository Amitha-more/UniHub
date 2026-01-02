import 'package:cloud_firestore/cloud_firestore.dart';

enum MatchStatus { pending, dismissed, claimed }

class ItemMatch {
  final String id;
  final String lostItemId;
  final String foundItemId;
  final double similarityScore; // 0.0 to 1.0
  final Map<String, double> matchFactors; // What contributed to the match
  final DateTime createdAt;
  final MatchStatus status;

  const ItemMatch({
    required this.id,
    required this.lostItemId,
    required this.foundItemId,
    required this.similarityScore,
    required this.matchFactors,
    required this.createdAt,
    this.status = MatchStatus.pending,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lostItemId': lostItemId,
      'foundItemId': foundItemId,
      'similarityScore': similarityScore,
      'matchFactors': matchFactors,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status.name,
    };
  }

  factory ItemMatch.fromJson(Map<String, dynamic> json) {
    return ItemMatch(
      id: json['id'] ?? '',
      lostItemId: json['lostItemId'] ?? '',
      foundItemId: json['foundItemId'] ?? '',
      similarityScore: (json['similarityScore'] ?? 0.0).toDouble(),
      matchFactors: Map<String, double>.from(json['matchFactors'] ?? {}),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      status: MatchStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => MatchStatus.pending,
      ),
    );
  }

  ItemMatch copyWith({
    String? id,
    String? lostItemId,
    String? foundItemId,
    double? similarityScore,
    Map<String, double>? matchFactors,
    DateTime? createdAt,
    MatchStatus? status,
  }) {
    return ItemMatch(
      id: id ?? this.id,
      lostItemId: lostItemId ?? this.lostItemId,
      foundItemId: foundItemId ?? this.foundItemId,
      similarityScore: similarityScore ?? this.similarityScore,
      matchFactors: matchFactors ?? this.matchFactors,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
    );
  }

  String get matchPercentage => '${(similarityScore * 100).round()}%';
  
  bool get isPending => status == MatchStatus.pending;
  bool get isDismissed => status == MatchStatus.dismissed;
  bool get isClaimed => status == MatchStatus.claimed;
}