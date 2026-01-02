import 'package:cloud_firestore/cloud_firestore.dart';

enum PostType {
  announcement,
  general,
  event,
  poll,
}

class ClubPost {
  final String id;
  final String clubId;
  final String authorId;
  final String authorName;
  final String content;
  final PostType type;
  final List<String> imageUrls;
  final String? eventId; // If post is linked to an event
  final List<String> likes; // User IDs who liked
  final int commentCount;
  final bool isPinned;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  ClubPost({
    required this.id,
    required this.clubId,
    required this.authorId,
    required this.authorName,
    required this.content,
    this.type = PostType.general,
    this.imageUrls = const [],
    this.eventId,
    this.likes = const [],
    this.commentCount = 0,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClubPost.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClubPost(
      id: doc.id,
      clubId: data['clubId'] ?? '',
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      content: data['content'] ?? '',
      type: _parsePostType(data['type']),
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      eventId: data['eventId'],
      likes: List<String>.from(data['likes'] ?? []),
      commentCount: data['commentCount'] ?? 0,
      isPinned: data['isPinned'] ?? false,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'clubId': clubId,
      'authorId': authorId,
      'authorName': authorName,
      'content': content,
      'type': type.name,
      'imageUrls': imageUrls,
      'eventId': eventId,
      'likes': likes,
      'commentCount': commentCount,
      'isPinned': isPinned,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  static PostType _parsePostType(String? type) {
    if (type == null) return PostType.general;
    try {
      return PostType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => PostType.general,
      );
    } catch (e) {
      return PostType.general;
    }
  }

  bool isLikedBy(String userId) => likes.contains(userId);

  ClubPost copyWith({
    String? id,
    String? clubId,
    String? authorId,
    String? authorName,
    String? content,
    PostType? type,
    List<String>? imageUrls,
    String? eventId,
    List<String>? likes,
    int? commentCount,
    bool? isPinned,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return ClubPost(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      content: content ?? this.content,
      type: type ?? this.type,
      imageUrls: imageUrls ?? this.imageUrls,
      eventId: eventId ?? this.eventId,
      likes: likes ?? this.likes,
      commentCount: commentCount ?? this.commentCount,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String getRelativeTime() {
    final now = DateTime.now();
    final postTime = createdAt.toDate();
    final difference = now.difference(postTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${(difference.inDays / 7).floor()}w ago';
    }
  }
}
