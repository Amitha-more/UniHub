import 'package:cloud_firestore/cloud_firestore.dart';

class ClubComment {
  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String content;
  final List<String> likes;
  final Timestamp createdAt;

  ClubComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.content,
    this.likes = const [],
    required this.createdAt,
  });

  factory ClubComment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClubComment(
      id: doc.id,
      postId: data['postId'] ?? '',
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      content: data['content'] ?? '',
      likes: List<String>.from(data['likes'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'postId': postId,
      'authorId': authorId,
      'authorName': authorName,
      'content': content,
      'likes': likes,
      'createdAt': createdAt,
    };
  }

  bool isLikedBy(String userId) => likes.contains(userId);

  String getRelativeTime() {
    final now = DateTime.now();
    final commentTime = createdAt.toDate();
    final difference = now.difference(commentTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
