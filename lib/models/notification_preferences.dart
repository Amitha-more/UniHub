import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationPreferences {
  final String userId;
  final bool eventCreated;
  final bool eventReminder;
  final bool eventUpdated;
  final bool eventCancelled;
  final bool noteUploaded;
  final bool clubAnnouncement;
  final bool registrationConfirmed;
  final bool eventStartingSoon;
  final bool quietHoursEnabled;
  final int quietHoursStart; // Hour (0-23)
  final int quietHoursEnd; // Hour (0-23)
  final List<String> subscribedCategories;
  final List<String> subscribedClubs;
  final List<int> reminderTimings; // Minutes before event [60, 120, 1440]
  final Timestamp updatedAt;

  NotificationPreferences({
    required this.userId,
    this.eventCreated = false, // Changed to FALSE - users must opt-in
    this.eventReminder = true,
    this.eventUpdated = true,
    this.eventCancelled = true,
    this.noteUploaded = false,
    this.clubAnnouncement = false, // Changed to FALSE - users must opt-in
    this.registrationConfirmed = true,
    this.eventStartingSoon = true,
    this.quietHoursEnabled = false,
    this.quietHoursStart = 22, // 10 PM
    this.quietHoursEnd = 8, // 8 AM
    this.subscribedCategories = const [],
    this.subscribedClubs = const [],
    this.reminderTimings = const [60, 120], // 1 hour and 2 hours before
    required this.updatedAt,
  });

  factory NotificationPreferences.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return NotificationPreferences(
      userId: doc.id,
      eventCreated: data['eventCreated'] ?? false, // Changed to FALSE
      eventReminder: data['eventReminder'] ?? true,
      eventUpdated: data['eventUpdated'] ?? true,
      eventCancelled: data['eventCancelled'] ?? true,
      noteUploaded: data['noteUploaded'] ?? false,
      clubAnnouncement: data['clubAnnouncement'] ?? false, // Changed to FALSE
      registrationConfirmed: data['registrationConfirmed'] ?? true,
      eventStartingSoon: data['eventStartingSoon'] ?? true,
      quietHoursEnabled: data['quietHoursEnabled'] ?? false,
      quietHoursStart: data['quietHoursStart'] ?? 22,
      quietHoursEnd: data['quietHoursEnd'] ?? 8,
      subscribedCategories: List<String>.from(data['subscribedCategories'] ?? []),
      subscribedClubs: List<String>.from(data['subscribedClubs'] ?? []),
      reminderTimings: List<int>.from(data['reminderTimings'] ?? [60, 120]),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventCreated': eventCreated,
      'eventReminder': eventReminder,
      'eventUpdated': eventUpdated,
      'eventCancelled': eventCancelled,
      'noteUploaded': noteUploaded,
      'clubAnnouncement': clubAnnouncement,
      'registrationConfirmed': registrationConfirmed,
      'eventStartingSoon': eventStartingSoon,
      'quietHoursEnabled': quietHoursEnabled,
      'quietHoursStart': quietHoursStart,
      'quietHoursEnd': quietHoursEnd,
      'subscribedCategories': subscribedCategories,
      'subscribedClubs': subscribedClubs,
      'reminderTimings': reminderTimings,
      'updatedAt': updatedAt,
    };
  }

  static NotificationPreferences defaultPreferences(String userId) {
    return NotificationPreferences(
      userId: userId,
      updatedAt: Timestamp.now(),
    );
  }

  bool isInQuietHours() {
    if (!quietHoursEnabled) return false;
    
    final now = DateTime.now();
    final currentHour = now.hour;

    if (quietHoursStart < quietHoursEnd) {
      // Normal case: e.g., 22:00 to 8:00 next day
      return currentHour >= quietHoursStart && currentHour < quietHoursEnd;
    } else {
      // Wrap around midnight: e.g., 22:00 to 8:00
      return currentHour >= quietHoursStart || currentHour < quietHoursEnd;
    }
  }

  NotificationPreferences copyWith({
    String? userId,
    bool? eventCreated,
    bool? eventReminder,
    bool? eventUpdated,
    bool? eventCancelled,
    bool? noteUploaded,
    bool? clubAnnouncement,
    bool? registrationConfirmed,
    bool? eventStartingSoon,
    bool? quietHoursEnabled,
    int? quietHoursStart,
    int? quietHoursEnd,
    List<String>? subscribedCategories,
    List<String>? subscribedClubs,
    List<int>? reminderTimings,
    Timestamp? updatedAt,
  }) {
    return NotificationPreferences(
      userId: userId ?? this.userId,
      eventCreated: eventCreated ?? this.eventCreated,
      eventReminder: eventReminder ?? this.eventReminder,
      eventUpdated: eventUpdated ?? this.eventUpdated,
      eventCancelled: eventCancelled ?? this.eventCancelled,
      noteUploaded: noteUploaded ?? this.noteUploaded,
      clubAnnouncement: clubAnnouncement ?? this.clubAnnouncement,
      registrationConfirmed: registrationConfirmed ?? this.registrationConfirmed,
      eventStartingSoon: eventStartingSoon ?? this.eventStartingSoon,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      subscribedCategories: subscribedCategories ?? this.subscribedCategories,
      subscribedClubs: subscribedClubs ?? this.subscribedClubs,
      reminderTimings: reminderTimings ?? this.reminderTimings,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
