class Report {
  final String id;
  final String userId;
  final String noteId;
  final String reason;
  final String? details;
  final int timestamp;

  Report({
    required this.id,
    required this.userId,
    required this.noteId,
    required this.reason,
    this.details,
    required this.timestamp,
  });

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      noteId: map['noteId'] ?? '',
      reason: map['reason'] ?? '',
      details: map['details'],
      timestamp: map['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'noteId': noteId,
      'reason': reason,
      'details': details,
      'timestamp': timestamp,
    };
  }
}

// Common report reasons
class ReportReason {
  static const String inappropriate = 'Inappropriate Content';
  static const String spam = 'Spam';
  static const String copyright = 'Copyright Violation';
  static const String misleading = 'Misleading Information';
  static const String offensive = 'Offensive Content';
  static const String lowQuality = 'Low Quality/Irrelevant';
  static const String other = 'Other';

  static List<String> get all => [
    inappropriate,
    spam,
    copyright,
    misleading,
    offensive,
    lowQuality,
    other,
  ];
}
