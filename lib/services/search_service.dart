import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/errors/app_exception.dart';
import '../core/safe_execute.dart';

class SearchService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Search both events and clubs together
  /// Filters out past events automatically
  Future<List<Map<String, dynamic>>> searchEventsAndClubs(String query) async {
    print('[SearchService] Firestore query for: "$query"');
    if (query.isEmpty) {
      print('[SearchService] Query is empty, returning empty list.');
      return [];
    }

    final String lowerQuery = query.toLowerCase();
    print('[SearchService] Using lowerQuery: "$lowerQuery" for arrayContains.');

    List<Map<String, dynamic>> combinedResults = [];
    final DateTime now = DateTime.now();

    try {
      // Search Events
      print('[SearchService] Querying "events" collection for keywords containing "$lowerQuery"...');
      final eventsSnap = await withTimeout(
        _db
          .collection("events")
          .where("keywords", arrayContains: lowerQuery)
          .get(),
        const Duration(seconds: 10),
      );
      print('[SearchService] Found ${eventsSnap.docs.length} event document(s) before filtering.');

      // Search Clubs
      print('[SearchService] Querying "clubs" collection for keywords containing "$lowerQuery"...');
      final clubsSnap = await withTimeout(
        _db
          .collection("clubs")
          .where("keywords", arrayContains: lowerQuery)
          .get(),
        const Duration(seconds: 10),
      );
      print('[SearchService] Found ${clubsSnap.docs.length} club document(s).');

      // Filter and merge events (exclude past events)
      final events = eventsSnap.docs.where((doc) {
        final data = doc.data();
        final dateTime = (data['dateTime'] as Timestamp?)?.toDate();
        
        // Filter out past events
        if (dateTime != null && dateTime.isBefore(now)) {
          print('[SearchService] Filtering out past event: ${doc.id} (${data['title']})');
          return false;
        }
        return true;
      }).map((doc) {
        print('[SearchService] Processing upcoming event doc ID: ${doc.id}');
        return {
          ...doc.data(),
          "id": doc.id,
          "type": "event",
          "docId_debug": doc.id,
        };
      }).toList();

      final clubs = clubsSnap.docs.map((doc) {
        print('[SearchService] Processing club doc ID: ${doc.id}');
        return {
          ...doc.data(),
          "id": doc.id,
          "type": "club",
          "docId_debug": doc.id,
        };
      }).toList();

      combinedResults = [...events, ...clubs];
      print('[SearchService] Total combined results after filtering: ${combinedResults.length} (${events.length} events, ${clubs.length} clubs)');

    } catch (e, st) {
      print('[SearchService] Error during Firestore query or processing: $e');
      throw AppException.from(e, st, {'op': 'searchEventsAndClubs', 'query': query});
    }
    return combinedResults;
  }
}
