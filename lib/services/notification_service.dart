import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase_options.dart';
import '../models/notification_preferences.dart';
import '../models/app_notification.dart';

// This function must be top-level for background FCM handling
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized in the background isolate before using any Firebase services
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {
    // It's okay if Firebase is already initialized or options are not needed on this platform
  }
  print('Handling background message: ${message.messageId}');
  print('Notification Title: ${message.notification?.title}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _scheduledEventsKey = 'scheduledLocalEventReminders';
  static const String _fcmChannelId = 'fcm_default_channel';
  static const String _fcmChannelName = 'FCM Notifications';
  static const String _fcmChannelDescription =
      'Default channel for FCM notifications.';

  Future<void> initialize() async {
    // Initialize timezone data
    tz.initializeTimeZones();
    // Set the local timezone
    // String timeZoneName = await FlutterNativeTimezone.getLocalTimezone(); // Requires flutter_native_timezone plugin
    // tz.setLocalLocation(tz.getLocation(timeZoneName)); // Or use a default/selected one

    // --- FCM Initialization ---
    await _requestFCMPermissions();
    await _registerFCMToken();
    await _enableForegroundPresentation();
    await _ensureAndroidFcmChannel();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      print('Received foreground FCM message: ${message.notification?.title}');
      final notification = message.notification;
      if (notification != null) {
        const AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
          _fcmChannelId,
          _fcmChannelName,
          channelDescription: _fcmChannelDescription,
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
        );
        const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );
        const NotificationDetails details = NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        );

        await _flutterLocalNotificationsPlugin.show(
          message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
          notification.title,
          notification.body,
          details,
        );
      }
    });

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // --- Local Notifications Initialization ---
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings(
            '@mipmap/ic_launcher'); // Replace with your app icon

    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
    );

    final InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
    );

    try {
      await FirebaseMessaging.instance.setAutoInitEnabled(true);
    } catch (e) {
      print('Failed to set FCM auto-init: $e');
    }
  }

  Future<void> _enableForegroundPresentation() async {
    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      print('Failed to set iOS foreground presentation options: $e');
    }
  }

  Future<void> _ensureAndroidFcmChannel() async {
    try {
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          _fcmChannelId,
          _fcmChannelName,
          description: _fcmChannelDescription,
          importance: Importance.high,
        );
        await androidPlugin.createNotificationChannel(channel);
      }
    } catch (e) {
      print('Failed to create Android FCM channel: $e');
    }
  }

  Future<void> _requestFCMPermissions() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Android 13+ requires POST_NOTIFICATIONS runtime permission
    try {
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      print('Android notifications permission request failed: $e');
    }
  }

  Future<void> _registerFCMToken() async {
    final String? token = await _firebaseMessaging.getToken();
    print('FCM Token: $token');
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && token != null) {
      try {
        await _firestore.collection('users').doc(user.uid).set({
          'fcmToken': token,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        print('Error saving FCM token: $e');
      }
    }
  }

  // --- Local Notification Callbacks ---
  void _onDidReceiveNotificationResponse(
      NotificationResponse notificationResponse) async {
    final String? payload = notificationResponse.payload;
    if (payload != null) {
      print('Local notification payload: $payload');
      // Here, navigate to the event details screen using the eventId from the payload
      // e.g., navigatorKey.currentState?.pushNamed('/event-details', arguments: payload);
    }
  }

  void _onDidReceiveLocalNotification(
      int id, String? title, String? body, String? payload) async {
    // Handle foreground notification for older iOS versions
    print('Received foreground local notification on old iOS: $title');
  }

  // --- Local Event Reminder Logic ---
  Future<void> scheduleLocalEventReminder({
    required String eventId,
    required String title,
    required String body,
    required DateTime eventDateTime,
    Duration remindBefore = const Duration(hours: 1),
  }) async {
    final tz.TZDateTime scheduledNotificationDateTime =
        tz.TZDateTime.from(eventDateTime, tz.local).subtract(remindBefore);

    if (scheduledNotificationDateTime.isBefore(tz.TZDateTime.now(tz.local))) {
      print('Event reminder time for "$title" is in the past. Not scheduling.');
      return;
    }

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'event_reminders_channel_id', // Channel ID
      'Event Reminders', // Channel Name
      channelDescription: 'Channel for event reminder notifications.',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    const DarwinNotificationDetails iosPlatformChannelSpecifics =
        DarwinNotificationDetails(
            presentSound: true, presentAlert: true, presentBadge: true);
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: iosPlatformChannelSpecifics);

    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        eventId.hashCode, // Use eventId's hashcode as a unique notification ID
        title,
        body,
        scheduledNotificationDateTime,
        platformChannelSpecifics,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: eventId, // Pass eventId to handle tap
      );
      print(
          'Successfully scheduled local reminder for event: "$title" at $scheduledNotificationDateTime');
      await _markReminderAsScheduled(eventId, true);
    } catch (e) {
      print('Error scheduling local notification for $eventId: $e');
    }
  }

  Future<void> cancelLocalEventReminder(String eventId) async {
    try {
      await _flutterLocalNotificationsPlugin.cancel(eventId.hashCode);
      print('Cancelled local reminder for eventId: $eventId');
      await _markReminderAsScheduled(eventId, false);
    } catch (e) {
      print('Error cancelling local notification for $eventId: $e');
    }
  }

  Future<bool> isLocalReminderScheduled(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> scheduledIds =
        prefs.getStringList(_scheduledEventsKey) ?? [];
    return scheduledIds.contains(eventId);
  }

  Future<void> _markReminderAsScheduled(String eventId, bool scheduled) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> scheduledIds =
        prefs.getStringList(_scheduledEventsKey) ?? [];
    if (scheduled) {
      if (!scheduledIds.contains(eventId)) {
        scheduledIds.add(eventId);
      }
    } else {
      scheduledIds.remove(eventId);
    }
    await prefs.setStringList(_scheduledEventsKey, scheduledIds);
  }

  // --- Server-side Event Reminder Enrollment (via Cloud Functions/FCM) ---
  Future<void> enableServerSideEventReminder({
    required String eventId,
  }) async {
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      print('No authenticated user. Cannot enable server-side reminder.');
      return;
    }

    try {
      final eventRef = _firestore.collection('events').doc(eventId);
      await eventRef.update({
        'reminderUsers': FieldValue.arrayUnion([userId]),
      });
      print('Enabled server-side reminder for event $eventId');
    } catch (e) {
      print('Failed to enable server-side reminder for $eventId: $e');
    }
  }

  Future<void> disableServerSideEventReminder({
    required String eventId,
  }) async {
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      print('No authenticated user. Cannot disable server-side reminder.');
      return;
    }

    try {
      final eventRef = _firestore.collection('events').doc(eventId);
      await eventRef.update({
        'reminderUsers': FieldValue.arrayRemove([userId]),
      });
      print('Disabled server-side reminder for event $eventId');
    } catch (e) {
      print('Failed to disable server-side reminder for $eventId: $e');
    }
  }

  Future<bool> isServerSideReminderEnabled(String eventId) async {
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return false;

    try {
      final eventDoc = await _firestore.collection('events').doc(eventId).get();
      if (!eventDoc.exists || eventDoc.data() == null) return false;
      final data = eventDoc.data()!;
      final List<String> reminderUsers =
          List<String>.from(data['reminderUsers'] ?? []);
      return reminderUsers.contains(userId);
    } catch (e) {
      print('Error checking server-side reminder status: $e');
      return false;
    }
  }

  // --- Kept original Firestore check, might be used for other UI logic or if mixing with server-side ---
  // This method's relevance depends on whether 'notificationEnabledUsers' in Firestore
  // still plays a role in your overall notification strategy.
  // For purely local notifications managed by this service, isLocalReminderScheduled is more direct.
  Future<bool> isServerSideNotificationEnabled(String eventId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return false;

    try {
      final eventDoc = await _firestore.collection('events').doc(eventId).get();
      if (!eventDoc.exists || eventDoc.data() == null) return false;

      final notificationEnabledUsers =
          List<String>.from(eventDoc.data()!['notificationEnabledUsers'] ?? []);
      return notificationEnabledUsers.contains(userId);
    } catch (e) {
      print('Error checking server-side notification status: $e');
      return false;
    }
  }

  // ============ ENHANCED NOTIFICATION FEATURES ============

  /// Get user's notification preferences
  Future<NotificationPreferences> getUserPreferences() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return NotificationPreferences.defaultPreferences('');
    }

    try {
      final doc = await _firestore
          .collection('notification_preferences')
          .doc(userId)
          .get();

      if (doc.exists) {
        return NotificationPreferences.fromFirestore(doc);
      } else {
        // Create default preferences
        final defaultPrefs = NotificationPreferences.defaultPreferences(userId);
        await _firestore
            .collection('notification_preferences')
            .doc(userId)
            .set(defaultPrefs.toFirestore());
        return defaultPrefs;
      }
    } catch (e) {
      print('Error fetching notification preferences: $e');
      return NotificationPreferences.defaultPreferences(userId);
    }
  }

  /// Update user's notification preferences
  Future<void> updateUserPreferences(
      NotificationPreferences preferences) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      await _firestore
          .collection('notification_preferences')
          .doc(userId)
          .set(preferences.copyWith(updatedAt: Timestamp.now()).toFirestore());
      print('Notification preferences updated successfully');
    } catch (e) {
      print('Error updating notification preferences: $e');
      rethrow;
    }
  }

  /// Subscribe to FCM topic (e.g., category or club)
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      print('Subscribed to topic: $topic');
    } catch (e) {
      print('Error subscribing to topic $topic: $e');
    }
  }

  /// Unsubscribe from FCM topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      print('Unsubscribed from topic: $topic');
    } catch (e) {
      print('Error unsubscribing from topic $topic: $e');
    }
  }

  /// Schedule multiple reminders for an event based on user preferences
  Future<void> scheduleMultipleEventReminders({
    required String eventId,
    required String title,
    required String body,
    required DateTime eventDateTime,
    List<int>? customTimings, // Minutes before event
  }) async {
    final prefs = await getUserPreferences();
    final timings = customTimings ?? prefs.reminderTimings;

    for (final minutes in timings) {
      await scheduleLocalEventReminder(
        eventId: '${eventId}_$minutes',
        title: _getReminderTitle(title, minutes),
        body: body,
        eventDateTime: eventDateTime,
        remindBefore: Duration(minutes: minutes),
      );
    }
  }

  String _getReminderTitle(String eventTitle, int minutes) {
    if (minutes < 60) {
      return '⏰ $eventTitle starts in $minutes minutes';
    } else if (minutes < 1440) {
      final hours = (minutes / 60).round();
      return '⏰ $eventTitle starts in $hours hour${hours > 1 ? 's' : ''}';
    } else {
      final days = (minutes / 1440).round();
      return '⏰ $eventTitle starts in $days day${days > 1 ? 's' : ''}';
    }
  }

  /// Cancel all reminders for an event
  Future<void> cancelAllEventReminders(String eventId) async {
    final prefs = await getUserPreferences();
    for (final minutes in prefs.reminderTimings) {
      await cancelLocalEventReminder('${eventId}_$minutes');
    }
    // Also cancel the base reminder
    await cancelLocalEventReminder(eventId);
  }

  /// Save notification to in-app history
  Future<void> saveNotificationToHistory({
    required String title,
    required String body,
    required NotificationType type,
    NotificationPriority priority = NotificationPriority.normal,
    String? imageUrl,
    Map<String, dynamic>? data,
    String? actionUrl,
  }) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final notification = AppNotification(
        id: '',
        userId: userId,
        title: title,
        body: body,
        type: type,
        priority: priority,
        imageUrl: imageUrl,
        data: data ?? {},
        createdAt: Timestamp.now(),
        actionUrl: actionUrl,
      );

      await _firestore
          .collection('notifications')
          .add(notification.toFirestore());
      print('Notification saved to history');
    } catch (e) {
      print('Error saving notification to history: $e');
    }
  }

  /// Get user's notification history
  Stream<List<AppNotification>> getNotificationHistory({int limit = 50}) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromFirestore(doc))
            .toList());
  }

  /// Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  /// Mark all notifications as read
  Future<void> markAllNotificationsAsRead() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': Timestamp.now(),
        });
      }

      await batch.commit();
      print('All notifications marked as read');
    } catch (e) {
      print('Error marking all notifications as read: $e');
    }
  }

  /// Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  /// Clear all notification history
  Future<void> clearAllNotifications() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('All notifications cleared');
    } catch (e) {
      print('Error clearing notifications: $e');
    }
  }

  /// Get unread notification count
  Stream<int> getUnreadNotificationCount() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return Stream.value(0);
    }

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Show rich notification with image and actions
  Future<void> showRichNotification({
    required String title,
    required String body,
    String? imageUrl,
    String? payload,
    NotificationPriority priority = NotificationPriority.normal,
  }) async {
    final prefs = await getUserPreferences();
    if (prefs.isInQuietHours()) {
      print('Notification suppressed due to quiet hours');
      return;
    }

    final androidDetails = AndroidNotificationDetails(
      _fcmChannelId,
      _fcmChannelName,
      channelDescription: _fcmChannelDescription,
      importance: _mapPriorityToImportance(priority),
      priority: _mapPriorityToAndroidPriority(priority),
      showWhen: true,
      styleInformation: imageUrl != null
          ? BigPictureStyleInformation(
              FilePathAndroidBitmap(imageUrl),
              contentTitle: title,
              summaryText: body,
            )
          : BigTextStyleInformation(body),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'view_action',
          'View',
          showsUserInterface: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Importance _mapPriorityToImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.normal:
        return Importance.defaultImportance;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.urgent:
        return Importance.max;
    }
  }

  Priority _mapPriorityToAndroidPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.normal:
        return Priority.defaultPriority;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.urgent:
        return Priority.max;
    }
  }

  /// Test notification (for debugging)
  Future<void> sendTestNotification() async {
    await showRichNotification(
      title: '🎉 Test Notification',
      body: 'This is a test notification from UniHub',
      priority: NotificationPriority.high,
    );

    await saveNotificationToHistory(
      title: 'Test Notification',
      body: 'This is a test notification',
      type: NotificationType.system,
    );
  }

  /// Send broadcast notification to event attendees
  Future<void> sendEventBroadcast({
    required String eventId,
    required String title,
    required String message,
    required List<String> recipientIds,
  }) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || recipientIds.isEmpty) return;

    try {
      // Create a batch to write notifications for all users
      // Note: Firestore batch limit is 500. For larger events, we'd need to chunk this.
      // For this implementation, we'll assume < 500 attendees or implement simple chunking.

      const int batchSize = 450; // Safe margin below 500

      for (var i = 0; i < recipientIds.length; i += batchSize) {
        final batch = _firestore.batch();
        final end = (i + batchSize < recipientIds.length)
            ? i + batchSize
            : recipientIds.length;
        final chunk = recipientIds.sublist(i, end);

        for (final recipientId in chunk) {
          final docRef = _firestore.collection('notifications').doc();
          final notification = AppNotification(
            id: docRef.id,
            userId: recipientId,
            title: title,
            body: message,
            type: NotificationType.eventUpdated,
            priority: NotificationPriority.high,
            data: {'eventId': eventId},
            createdAt: Timestamp.now(),
            isRead: false,
          );

          batch.set(docRef, notification.toFirestore());
        }

        await batch.commit();
      }

      print('Broadcast sent to ${recipientIds.length} users');
    } catch (e) {
      print('Error sending broadcast: $e');
      rethrow;
    }
  }
}
