import 'package:cloud_firestore/cloud_firestore.dart';

enum GalleryItemType {
  image,
  video,
}

class ClubGalleryItem {
  final String id;
  final String clubId;
  final String uploaderId;
  final String uploaderName;
  final String url;
  final String? thumbnailUrl; // For videos
  final GalleryItemType type;
  final String caption;
  final String? eventId; // If photo is from an event
  final List<String> tags;
  final List<String> likes;
  final Timestamp uploadedAt;

  ClubGalleryItem({
    required this.id,
    required this.clubId,
    required this.uploaderId,
    required this.uploaderName,
    required this.url,
    this.thumbnailUrl,
    this.type = GalleryItemType.image,
    this.caption = '',
    this.eventId,
    this.tags = const [],
    this.likes = const [],
    required this.uploadedAt,
  });

  factory ClubGalleryItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClubGalleryItem(
      id: doc.id,
      clubId: data['clubId'] ?? '',
      uploaderId: data['uploaderId'] ?? '',
      uploaderName: data['uploaderName'] ?? '',
      url: data['url'] ?? '',
      thumbnailUrl: data['thumbnailUrl'],
      type: data['type'] == 'video' ? GalleryItemType.video : GalleryItemType.image,
      caption: data['caption'] ?? '',
      eventId: data['eventId'],
      tags: List<String>.from(data['tags'] ?? []),
      likes: List<String>.from(data['likes'] ?? []),
      uploadedAt: data['uploadedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'clubId': clubId,
      'uploaderId': uploaderId,
      'uploaderName': uploaderName,
      'url': url,
      'thumbnailUrl': thumbnailUrl,
      'type': type.name,
      'caption': caption,
      'eventId': eventId,
      'tags': tags,
      'likes': likes,
      'uploadedAt': uploadedAt,
    };
  }

  bool isLikedBy(String userId) => likes.contains(userId);

  String getRelativeTime() {
    final now = DateTime.now();
    final uploadTime = uploadedAt.toDate();
    final difference = now.difference(uploadTime);

    if (difference.inDays < 1) {
      return 'Today';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else {
      return '${(difference.inDays / 30).floor()}mo ago';
    }
  }
}
