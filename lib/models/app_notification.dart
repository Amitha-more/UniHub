import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  eventCreated,
  eventReminder,
  eventUpdated,
  eventCancelled,
  registrationConfirmed,
  registrationCancelled,
  noteUploaded,
  clubAnnouncement,
  eventStartingSoon,
  system,
}

enum NotificationPriority {
  low,
  normal,
  high,
  urgent,
}

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final NotificationPriority priority;
  final String? imageUrl;
  final Map<String, dynamic> data;
  final bool isRead;
  final Timestamp createdAt;
  final Timestamp? readAt;
  final String? actionUrl; // Deep link or route to navigate to

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.priority = NotificationPriority.normal,
    this.imageUrl,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
    this.readAt,
    this.actionUrl,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: _parseNotificationType(data['type']),
      priority: _parseNotificationPriority(data['priority']),
      imageUrl: data['imageUrl'],
      data: Map<String, dynamic>.from(data['data'] ?? {}),
      isRead: data['isRead'] ?? false,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      readAt: data['readAt'],
      actionUrl: data['actionUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'priority': priority.name,
      'imageUrl': imageUrl,
      'data': data,
      'isRead': isRead,
      'createdAt': createdAt,
      'readAt': readAt,
      'actionUrl': actionUrl,
    };
  }

  static NotificationType _parseNotificationType(String? type) {
    if (type == null) return NotificationType.system;
    try {
      return NotificationType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => NotificationType.system,
      );
    } catch (e) {
      return NotificationType.system;
    }
  }

  static NotificationPriority _parseNotificationPriority(String? priority) {
    if (priority == null) return NotificationPriority.normal;
    try {
      return NotificationPriority.values.firstWhere(
        (e) => e.name == priority,
        orElse: () => NotificationPriority.normal,
      );
    } catch (e) {
      return NotificationPriority.normal;
    }
  }

  AppNotification copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    NotificationType? type,
    NotificationPriority? priority,
    String? imageUrl,
    Map<String, dynamic>? data,
    bool? isRead,
    Timestamp? createdAt,
    Timestamp? readAt,
    String? actionUrl,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      imageUrl: imageUrl ?? this.imageUrl,
      data: data ?? this.data,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      actionUrl: actionUrl ?? this.actionUrl,
    );
  }

  String getTypeDisplayName() {
    switch (type) {
      case NotificationType.eventCreated:
        return 'New Event';
      case NotificationType.eventReminder:
        return 'Event Reminder';
      case NotificationType.eventUpdated:
        return 'Event Updated';
      case NotificationType.eventCancelled:
        return 'Event Cancelled';
      case NotificationType.registrationConfirmed:
        return 'Registration Confirmed';
      case NotificationType.registrationCancelled:
        return 'Registration Cancelled';
      case NotificationType.noteUploaded:
        return 'New Note Available';
      case NotificationType.clubAnnouncement:
        return 'Club Announcement';
      case NotificationType.eventStartingSoon:
        return 'Event Starting Soon';
      case NotificationType.system:
        return 'System';
    }
  }

  String getRelativeTime() {
    final now = DateTime.now();
    final notificationTime = createdAt.toDate();
    final difference = now.difference(notificationTime);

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
