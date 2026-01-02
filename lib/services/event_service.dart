import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; // Ensure this import is present
import '../models/event.dart';
import '../utils/keyword_utils.dart';
import '../core/errors/app_exception.dart';
// import '../core/retry.dart';
// import '../core/safe_execute.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> createEvent({
    required String title,
    required String description,
    required DateTime dateTime,
    required String location,
    String? clubId,
    required String organizer,
    String? bannerUrl,
    required String venue,
    required List<String> categories,
    required bool isFree,
    required int maxSeats,
    required bool isNotificationEnabled,
    required String createdBy,
    int? maxParticipants,
  }) async {
    try {
      final String eventId = _firestore.collection('events').doc().id;
      final Timestamp now = Timestamp.now();

      // 1. Generate keywords
      final String searchableText =
          '$title $description $organizer $venue ${categories.join(" ")}';
      final List<String> keywords =
          generateKeywords(searchableText); // CORRECTED
      print('[EventService.createEvent] Generated keywords: $keywords');

      final Event newEvent = Event(
        id: eventId,
        title: title,
        description: description,
        dateTime: dateTime,
        location: location,
        clubId: clubId,
        organizer: organizer,
        bannerUrl: bannerUrl,
        venue: venue,
        categories: categories,
        isFree: isFree,
        maxSeats: maxSeats,
        registeredCount: 0,
        status: 'upcoming',
        createdBy: createdBy,
        createdAt: now,
        updatedAt: now,
        registeredUserIds: [],
        registeredUsers: [],
        notificationEnabledUsers: [],
        isNotificationEnabled: isNotificationEnabled,
        maxParticipants: maxParticipants,
        attendedUserIds: [], // Initialize empty
        // If your Event model was updated to include a keywords field,
        // you would also initialize it here, e.g., keywords: keywords,
      );

      // 2. Get the map from the model and add keywords
      final Map<String, dynamic> eventData = newEvent.toFirestore();
      eventData['keywords'] = keywords; // Add keywords to the map to be saved

      await _firestore
          .collection('events')
          .doc(eventId)
          .set(eventData); // Use the modified eventData
      print(
          '[EventService.createEvent] Event created with ID: $eventId and keywords.');
    } catch (e, st) {
      print('Error creating event: $e');
      throw AppException.from(e, st, {'op': 'createEvent'});
    }
  }

  Future<void> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required DateTime dateTime,
    required String location,
    String? clubId,
    required String organizer,
    String? bannerUrl,
    required String venue,
    required List<String> categories,
    required bool isFree,
    required int maxSeats,
    required bool isNotificationEnabled,
    required String
        createdBy, // Although createdBy typically doesn't change on update
    int? maxParticipants,
  }) async {
    try {
      // 1. Generate keywords for updated data
      final String searchableText =
          '$title $description $organizer $venue ${categories.join(" ")}';
      final List<String> keywords =
          generateKeywords(searchableText); // CORRECTED
      print(
          '[EventService.updateEvent] Generated keywords for update: $keywords');

      final Map<String, dynamic> updatedData = {
        'title': title,
        'description': description,
        'dateTime': Timestamp.fromDate(dateTime),
        'location': location,
        'clubId': clubId,
        'organizer': organizer,
        'bannerUrl': bannerUrl,
        'venue': venue,
        'categories': categories,
        'isFree': isFree,
        'maxSeats': maxSeats,
        'isNotificationEnabled': isNotificationEnabled,
        'maxParticipants': maxParticipants,
        'updatedAt': FieldValue.serverTimestamp(),
        'keywords': keywords, // Add keywords to the update map
      };

      await _firestore.collection('events').doc(eventId).update(updatedData);
      print(
          '[EventService.updateEvent] Event updated for ID: $eventId with new keywords.');
    } catch (e, st) {
      print('Error updating event: $e');
      throw AppException.from(e, st, {'op': 'updateEvent', 'eventId': eventId});
    }
  }

  Stream<List<Event>> getUpcomingEvents(
      {int limit = 20, DocumentSnapshot? startAfter}) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('events')
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.now())
        .where('status', whereIn: ['upcoming', 'ongoing']).orderBy('dateTime',
            descending: false);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    if (limit > 0) {
      query = query.limit(limit);
    }

    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList());
  }

  /// Auto-update event status based on dateTime
  /// Called periodically or on app launch
  Future<void> updateExpiredEvents() async {
    try {
      final now = Timestamp.now();

      // Find all events that are past but still marked as upcoming
      final expiredEvents = await _firestore
          .collection('events')
          .where('dateTime', isLessThan: now)
          .where('status', isEqualTo: 'upcoming')
          .get();

      print(
          '[EventService] Found ${expiredEvents.docs.length} expired events to update');

      if (expiredEvents.docs.isEmpty) return;

      // Batch update with chunking (Firestore limit: 500 ops per batch)
      final chunks = _chunkList(expiredEvents.docs, 450); // Safe margin

      for (final chunk in chunks) {
        final batch = _firestore.batch();
        for (var doc in chunk) {
          batch.update(doc.reference, {
            'status': 'completed',
            'completedAt': now,
            'updatedAt': now,
          });
        }
        await batch.commit();
      }

      print(
          '[EventService] Successfully marked ${expiredEvents.docs.length} events as completed');
    } catch (e, _) {
      print('[EventService] Error updating expired events: $e');
      // Non-fatal at startup; swallow after logging
    }
  }

  /// Archive old completed events (move to archive collection)
  /// Recommended: Run this as a scheduled Cloud Function
  Future<void> archiveOldEvents({int daysOld = 30}) async {
    try {
      final cutoffDate =
          Timestamp.fromDate(DateTime.now().subtract(Duration(days: daysOld)));

      // Find completed events older than cutoff
      final oldEvents = await _firestore
          .collection('events')
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isLessThan: cutoffDate)
          .get();

      print(
          '[EventService] Found ${oldEvents.docs.length} old events to archive');

      if (oldEvents.docs.isEmpty) return;

      final chunks = _chunkList(oldEvents.docs,
          200); // Conservative chunk size for copy+delete (2 ops per doc)

      for (final chunk in chunks) {
        final batch = _firestore.batch();
        for (var doc in chunk) {
          // Copy to archive collection
          final archiveRef =
              _firestore.collection('archived_events').doc(doc.id);
          batch.set(archiveRef, {
            ...doc.data(),
            'archivedAt': Timestamp.now(),
          });

          // Delete from main collection
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      print(
          '[EventService] Successfully archived ${oldEvents.docs.length} events');
    } catch (e, _) {
      print('[EventService] Error archiving old events: $e');
      // Non-fatal maintenance; swallow after logging
    }
  }

  /// Hard delete old archived events (cleanup)
  /// Use with caution - this permanently deletes data
  Future<void> deleteOldArchivedEvents({int daysOld = 90}) async {
    try {
      final cutoffDate =
          Timestamp.fromDate(DateTime.now().subtract(Duration(days: daysOld)));

      final oldArchived = await _firestore
          .collection('archived_events')
          .where('archivedAt', isLessThan: cutoffDate)
          .get();

      print(
          '[EventService] Found ${oldArchived.docs.length} archived events to delete permanently');

      if (oldArchived.docs.isEmpty) return;

      final chunks = _chunkList(oldArchived.docs, 450);

      for (final chunk in chunks) {
        final batch = _firestore.batch();
        for (var doc in chunk) {
          // Delete banner image if exists
          final bannerUrl = doc.data()['bannerUrl'] as String?;
          if (bannerUrl != null && bannerUrl.isNotEmpty) {
            try {
              final Reference storageRef =
                  FirebaseStorage.instance.refFromURL(bannerUrl);
              await storageRef.delete();
              print('[EventService] Deleted banner: $bannerUrl');
            } catch (e) {
              print('[EventService] Error deleting banner: $e');
            }
          }

          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      print(
          '[EventService] Permanently deleted ${oldArchived.docs.length} archived events');
    } catch (e, _) {
      print('[EventService] Error deleting archived events: $e');
      // Non-fatal maintenance; swallow after logging
    }
  }

  /// Helper to split list into chunks
  List<List<T>> _chunkList<T>(List<T> list, int chunkSize) {
    final List<List<T>> chunks = [];
    for (var i = 0; i < list.length; i += chunkSize) {
      chunks.add(list.sublist(
          i, i + chunkSize > list.length ? list.length : i + chunkSize));
    }
    return chunks;
  }

  Stream<Event> getEventDetails(String eventId) {
    return _firestore
        .collection('events')
        .doc(eventId)
        .snapshots()
        .map((doc) => Event.fromFirestore(doc));
  }

  Future<void> registerForEvent(String eventId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw Exception('User not logged in');
    }
    try {
      await _firestore.runTransaction((transaction) async {
        final eventRef = _firestore.collection('events').doc(eventId);
        final eventDoc = await transaction.get(eventRef);

        if (!eventDoc.exists) {
          throw const NotFoundException('Event not found');
        }

        final event = Event.fromFirestore(eventDoc);
        if (event.registeredUserIds.contains(userId)) {
          print('User already registered for this event.');
          return;
        }

        if (event.registeredCount >= event.maxSeats && event.maxSeats > 0) {
          throw const ValidationException('Event is full');
        }

        transaction.update(eventRef, {
          'registeredUserIds': FieldValue.arrayUnion([userId]),
          'registeredCount': FieldValue.increment(1),
        });
      });
    } catch (e, st) {
      print('Error registering for event: $e');
      throw AppException.from(
          e, st, {'op': 'registerForEvent', 'eventId': eventId});
    }
  }

  Future<void> cancelRegistration(String eventId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw Exception('User not logged in');
    }
    try {
      await _firestore.runTransaction((transaction) async {
        final eventRef = _firestore.collection('events').doc(eventId);
        final eventDoc = await transaction.get(eventRef);

        if (!eventDoc.exists) {
          throw const NotFoundException('Event not found');
        }
        final event = Event.fromFirestore(eventDoc);

        if (!event.registeredUserIds.contains(userId)) {
          print('User was not registered for this event.');
          return;
        }

        transaction.update(eventRef, {
          'registeredUserIds': FieldValue.arrayRemove([userId]),
          'registeredCount': FieldValue.increment(-1),
        });
      });
    } catch (e, st) {
      print('Error cancelling registration: $e');
      throw AppException.from(
          e, st, {'op': 'cancelRegistration', 'eventId': eventId});
    }
  }

  Future<bool> isUserRegistered(String eventId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return false;

    final eventDoc = await _firestore.collection('events').doc(eventId).get();
    if (!eventDoc.exists) return false;

    final event = Event.fromFirestore(eventDoc);
    return event.registeredUserIds.contains(userId);
  }

  Stream<List<Event>> getRegisteredEvents() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value([]);
    }
    return _firestore
        .collection('events')
        .where('registeredUserIds', arrayContains: userId)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.now())
        .where('status', whereIn: ['upcoming', 'ongoing']) // Exclude completed
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList());
  }

  Future<void> deleteEvent(String eventId, String? bannerUrl) async {
    try {
      await _firestore.collection('events').doc(eventId).delete();
      print('Event $eventId deleted successfully from Firestore.');

      if (bannerUrl != null && bannerUrl.isNotEmpty) {
        try {
          final Reference storageRef =
              FirebaseStorage.instance.refFromURL(bannerUrl);
          await storageRef.delete();
          print(
              'Successfully deleted event image from Firebase Storage: $bannerUrl');
        } catch (e, _) {
          print(
              'Error deleting event image $bannerUrl from Firebase Storage: $e. Firestore document was deleted.');
          // Non-fatal, image delete failed
        }
      }
    } on FirebaseException catch (e, st) {
      print('Error deleting event $eventId from Firestore: ${e.message}');
      throw AppException.from(e, st, {'op': 'deleteEvent', 'eventId': eventId});
    } catch (e, st) {
      print('An unexpected error occurred while deleting event $eventId: $e');
      throw AppException.from(e, st, {'op': 'deleteEvent', 'eventId': eventId});
    }
  }
}
