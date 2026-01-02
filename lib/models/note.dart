class Note {
  final String id;
  final String title;
  final String subject;
  final List<String> tags;
  final String uploaderId;
  final String uploaderName;
  final String fileUrl;
  final String fileType;
  final double fileSizeMB;
  final DateTime uploadedAt;
  final double? score; // For recommendations

  Note({
    required this.id,
    required this.title,
    required this.subject,
    required this.tags,
    required this.uploaderId,
    required this.uploaderName,
    required this.fileUrl,
    required this.fileType,
    required this.fileSizeMB,
    required this.uploadedAt,
    this.score,
  });

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] ?? map['noteId'] ?? '',
      title: map['title'] ?? '',
      subject: map['subject'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      uploaderId: map['uploaderId'] ?? '',
      uploaderName: map['uploaderName'] ?? 'Unknown User',
      fileUrl: map['fileUrl'] ?? '',
      fileType: map['fileType'] ?? 'PDF',
      fileSizeMB: (map['fileSizeMB'] as num?)?.toDouble() ?? 0.0,
      uploadedAt: _parseTimestamp(map['uploadedAt']),
      score: (map['score'] as num?)?.toDouble(),
    );
  }

  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();

    // Handle Firestore Timestamp
    if (timestamp.runtimeType.toString().contains('Timestamp')) {
      return timestamp.toDate();
    }

    // Handle int milliseconds
    if (timestamp is int) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }

    // Handle string
    if (timestamp is String) {
      return DateTime.tryParse(timestamp) ?? DateTime.now();
    }

    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'tags': tags,
      'uploaderId': uploaderId,
      'uploaderName': uploaderName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'fileSizeMB': fileSizeMB,
      'uploadedAt': uploadedAt.millisecondsSinceEpoch,
      'score': score,
    };
  }

  Note copyWith({
    String? id,
    String? title,
    String? subject,
    List<String>? tags,
    String? uploaderId,
    String? uploaderName,
    String? fileUrl,
    String? fileType,
    double? fileSizeMB,
    DateTime? uploadedAt,
    double? score,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      tags: tags ?? this.tags,
      uploaderId: uploaderId ?? this.uploaderId,
      uploaderName: uploaderName ?? this.uploaderName,
      fileUrl: fileUrl ?? this.fileUrl,
      fileType: fileType ?? this.fileType,
      fileSizeMB: fileSizeMB ?? this.fileSizeMB,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      score: score ?? this.score,
    );
  }
}
