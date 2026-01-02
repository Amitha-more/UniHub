import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/club.dart';
import '../models/user_model.dart';
import '../utils/keyword_utils.dart';

class ClubService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _clubsCollectionName = 'clubs';
  final String _usersCollectionName = 'users'; // If you fetch user details

  Future<String> createClub(Club club) async {
    try {
      final DocumentReference docRef = _firestore.collection(_clubsCollectionName).doc();
      final Club clubWithId = club.copyWith(id: docRef.id);

      // 1. Generate keywords
      final String searchableText = '${clubWithId.name} ${clubWithId.description}';
      final List<String> keywords = generateKeywords(searchableText);
      print('[ClubService.createClub] Generated keywords: $keywords');

      // 2. Get data map and add keywords
      final Map<String, dynamic> clubData = clubWithId.toFirestore();
      clubData['keywords'] = keywords;

      await docRef.set(clubData);
      print('Club created successfully with ID: ${docRef.id} and keywords.');
      return docRef.id;
    } catch (e) {
      print('Error creating club: $e');
      throw Exception('Failed to create club: ${e.toString()}');
    }
  }

  Future<void> updateClub(Club club) async {
    if (club.id.isEmpty) {
      throw ArgumentError('Club ID cannot be empty when updating a club.');
    }
    try {
      // 1. Generate keywords
      final String searchableText = '${club.name} ${club.description}';
      final List<String> keywords = generateKeywords(searchableText);
      print('[ClubService.updateClub] Generated keywords for update: $keywords');

      // 2. Get data map and add keywords
      final Map<String, dynamic> clubData = club.toFirestore();
      clubData['keywords'] = keywords;

      await _firestore
          .collection(_clubsCollectionName)
          .doc(club.id)
          .update(clubData);
      print('Club updated successfully: ${club.id} with new keywords.');
    } catch (e) {
      print('Error updating club ${club.id}: $e');
      throw Exception('Failed to update club: ${e.toString()}');
    }
  }

  Future<Club?> getClubById(String clubId) async {
    if (clubId.isEmpty) return null;
    try {
      final DocumentSnapshot<Map<String, dynamic>> docSnapshot =
      await _firestore.collection(_clubsCollectionName).doc(clubId).get();
      if (docSnapshot.exists) {
        return Club.fromFirestore(docSnapshot, null);
      }
      return null;
    } catch (e) {
      print('Error getting club by ID $clubId: $e');
      throw Exception('Failed to get club by ID: ${e.toString()}');
    }
  }

  Stream<Club?> getClubStreamById(String clubId) {
    if (clubId.isEmpty) return Stream.value(null);
    return _firestore
        .collection(_clubsCollectionName)
        .doc(clubId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return Club.fromFirestore(snapshot, null);
    }).handleError((error) {
      print("Error in club stream for $clubId: $error");
      return null;
    });
  }

  Stream<List<Club>> getAllClubsStream({int? limit}) {
    Query<Map<String, dynamic>> query = _firestore
        .collection(_clubsCollectionName)
        .orderBy('createdAt', descending: true);

    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => Club.fromFirestore(doc, null))
        .toList()).handleError((error) {
      print("Error getting all clubs stream: $error");
      return <Club>[];
    });
  }

  Future<void> deleteClub(String clubId) async {
    if (clubId.isEmpty) throw ArgumentError('Club ID cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).delete();
      print('Club deleted: $clubId');
    } catch (e) {
      print('Error deleting club $clubId: $e');
      throw Exception('Failed to delete club: ${e.toString()}');
    }
  }

  Future<void> requestToJoinClub(String clubId, String userId) async {
    if (clubId.isEmpty || userId.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'joinRequests': FieldValue.arrayUnion([userId])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to request join: ${e.message}');
    }
  }

  Future<void> leaveClub(String clubId, String userId) async {
    if (clubId.isEmpty || userId.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'members': FieldValue.arrayRemove([userId]),
        'admins': FieldValue.arrayRemove([userId]),
        'joinRequests': FieldValue.arrayRemove([userId])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to leave club: ${e.message}');
    }
  }

  Future<void> approveJoinRequest(String clubId, String userIdToApprove) async {
    if (clubId.isEmpty || userIdToApprove.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'members': FieldValue.arrayUnion([userIdToApprove]),
        'joinRequests': FieldValue.arrayRemove([userIdToApprove])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to approve request: ${e.message}');
    }
  }

  Future<void> rejectJoinRequest(String clubId, String userIdToReject) async {
    if (clubId.isEmpty || userIdToReject.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'joinRequests': FieldValue.arrayRemove([userIdToReject])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to reject request: ${e.message}');
    }
  }

  Future<void> addAdminToClub(String clubId, String userIdToMakeAdmin) async {
    if (clubId.isEmpty || userIdToMakeAdmin.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'admins': FieldValue.arrayUnion([userIdToMakeAdmin]),
        'members': FieldValue.arrayUnion([userIdToMakeAdmin])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to add admin: ${e.message}');
    }
  }

  Future<void> removeMemberFromClub(String clubId, String userIdToRemove) async {
    if (clubId.isEmpty || userIdToRemove.isEmpty) throw ArgumentError('IDs cannot be empty.');
    try {
      await _firestore.collection(_clubsCollectionName).doc(clubId).update({
        'members': FieldValue.arrayRemove([userIdToRemove]),
        'admins': FieldValue.arrayRemove([userIdToRemove])
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to remove member: ${e.message}');
    }
  }

  Future<UserModel?> fetchUser(String uid) async {
    if (uid.isEmpty) return null;
    try {
      final doc = await _firestore.collection(_usersCollectionName).doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print("Error fetching user $uid: $e");
      return null;
    }
  }

  /// Batched users fetch to avoid N+1 queries in UI. Firestore whereIn supports up to 10 values.
  Future<Map<String, UserModel?>> fetchUsersByIds(List<String> uids) async {
    final Map<String, UserModel?> result = {};
    if (uids.isEmpty) return result;

    // Deduplicate and chunk by 10
    final unique = uids.toSet().toList();
    const int chunkSize = 10;
    for (int i = 0; i < unique.length; i += chunkSize) {
      final chunk = unique.sublist(i, i + chunkSize > unique.length ? unique.length : i + chunkSize);
      try {
        final snap = await _firestore
            .collection(_usersCollectionName)
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final doc in snap.docs) {
          result[doc.id] = UserModel.fromFirestore(doc);
        }
      } catch (e) {
        print('Error batch fetching users for chunk $chunk: $e');
        // Continue with other chunks
      }
    }

    // Fill missing entries with null for stability
    for (final id in unique) {
      result.putIfAbsent(id, () => null);
    }
    return result;
  }
}

//keyword for search bar
Future<void> addClub({
  required String name,
  required String description,
  String? bannerUrl,
}) async {
  final keywords = [
    ...generateKeywords(name),
    ...generateKeywords(description),
  ];

  await FirebaseFirestore.instance.collection('clubs').add({
    'name': name,
    'description': description,
    'bannerUrl': bannerUrl,
    'keywords': keywords,
    'createdAt': FieldValue.serverTimestamp(),
  });
}
