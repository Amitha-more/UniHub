import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/club_gallery_item.dart';

class ClubGalleryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // ==================== GALLERY ITEMS ====================

  /// Upload a gallery item (image or video)
  Future<String> uploadGalleryItem({
    required String clubId,
    required File file,
    required GalleryItemType type,
    String? caption,
    List<String> tags = const [],
    String? eventId,
    File? thumbnail, // For videos
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Validate file size
    final fileSize = await file.length();
    const maxImageSizeMB = 10;
    const maxVideoSizeMB = 50;
    final maxImageSizeBytes = maxImageSizeMB * 1024 * 1024;
    final maxVideoSizeBytes = maxVideoSizeMB * 1024 * 1024;

    if (type == GalleryItemType.image && fileSize > maxImageSizeBytes) {
      final sizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(1);
      throw Exception(
          'Image size ($sizeMB MB) exceeds $maxImageSizeMB MB limit. Please compress or choose a smaller image.');
    }

    if (type == GalleryItemType.video && fileSize > maxVideoSizeBytes) {
      final sizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(1);
      throw Exception(
          'Video size ($sizeMB MB) exceeds $maxVideoSizeMB MB limit. Please compress or choose a smaller video.');
    }

    // Get user name
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userName = userDoc.data()?['name'] ?? 'Unknown User';

    // Upload main file
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
    final ref = _storage.ref().child('clubs/$clubId/gallery/$fileName');
    await ref.putFile(file);
    final url = await ref.getDownloadURL();

    // Upload thumbnail for videos
    String? thumbnailUrl;
    if (type == GalleryItemType.video && thumbnail != null) {
      final thumbFileName =
          '${DateTime.now().millisecondsSinceEpoch}_thumb_${thumbnail.path.split('/').last}';
      final thumbRef = _storage
          .ref()
          .child('clubs/$clubId/gallery/thumbnails/$thumbFileName');
      await thumbRef.putFile(thumbnail);
      thumbnailUrl = await thumbRef.getDownloadURL();
    }

    final galleryItem = ClubGalleryItem(
      id: '',
      clubId: clubId,
      uploaderId: user.uid,
      uploaderName: userName,
      type: type,
      url: url,
      thumbnailUrl: thumbnailUrl,
      caption: caption ?? '',
      tags: tags,
      eventId: eventId,
      uploadedAt: Timestamp.now(),
    );

    final docRef = await _firestore
        .collection('club_gallery')
        .add(galleryItem.toFirestore());
    return docRef.id;
  }

  /// Get all gallery items for a club
  Stream<List<ClubGalleryItem>> getClubGallery(String clubId) {
    return _firestore
        .collection('club_gallery')
        .where('clubId', isEqualTo: clubId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClubGalleryItem.fromFirestore(doc))
            .toList());
  }

  /// Get gallery items filtered by type
  Stream<List<ClubGalleryItem>> getClubGalleryByType(
      String clubId, GalleryItemType type) {
    return _firestore
        .collection('club_gallery')
        .where('clubId', isEqualTo: clubId)
        .where('type', isEqualTo: type.toString().split('.').last)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClubGalleryItem.fromFirestore(doc))
            .toList());
  }

  /// Get gallery items for a specific event
  Stream<List<ClubGalleryItem>> getEventGallery(String eventId) {
    return _firestore
        .collection('club_gallery')
        .where('eventId', isEqualTo: eventId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClubGalleryItem.fromFirestore(doc))
            .toList());
  }

  /// Get a single gallery item
  Future<ClubGalleryItem?> getGalleryItemById(String itemId) async {
    final doc = await _firestore.collection('club_gallery').doc(itemId).get();
    if (!doc.exists) return null;
    return ClubGalleryItem.fromFirestore(doc);
  }

  /// Update gallery item
  Future<void> updateGalleryItem({
    required String itemId,
    String? caption,
    List<String>? tags,
  }) async {
    final updates = <String, dynamic>{};

    if (caption != null) updates['caption'] = caption;
    if (tags != null) updates['tags'] = tags;

    if (updates.isNotEmpty) {
      await _firestore.collection('club_gallery').doc(itemId).update(updates);
    }
  }

  /// Delete gallery item
  Future<void> deleteGalleryItem(String itemId) async {
    final item = await getGalleryItemById(itemId);
    if (item == null) return;

    // Delete file from storage
    try {
      final ref = _storage.refFromURL(item.url);
      await ref.delete();

      // Delete thumbnail if exists
      if (item.thumbnailUrl != null) {
        final thumbRef = _storage.refFromURL(item.thumbnailUrl!);
        await thumbRef.delete();
      }
    } catch (e) {
      print('Error deleting files from storage: $e');
    }

    // Delete from Firestore
    await _firestore.collection('club_gallery').doc(itemId).delete();
  }

  /// Like/Unlike gallery item
  Future<void> toggleLikeGalleryItem(String itemId, String userId) async {
    final itemRef = _firestore.collection('club_gallery').doc(itemId);
    final itemDoc = await itemRef.get();

    if (!itemDoc.exists) return;

    final likes = List<String>.from(itemDoc.data()?['likes'] ?? []);

    if (likes.contains(userId)) {
      likes.remove(userId);
    } else {
      likes.add(userId);
    }

    await itemRef.update({'likes': likes});
  }

  // ==================== UTILITY ====================

  /// Check if user can modify gallery item
  Future<bool> canModifyGalleryItem(String itemId, String userId) async {
    final item = await getGalleryItemById(itemId);
    if (item == null) return false;

    // Check if user is the uploader
    if (item.uploaderId == userId) return true;

    // Check if user is global admin
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return false;
    final isGlobalAdmin = (userDoc.data()?['isGlobalAdmin'] ?? false) as bool;
    return isGlobalAdmin;
  }

  /// Get gallery statistics
  Future<Map<String, int>> getGalleryStats(String clubId) async {
    final snapshot = await _firestore
        .collection('club_gallery')
        .where('clubId', isEqualTo: clubId)
        .get();

    int imageCount = 0;
    int videoCount = 0;

    for (final doc in snapshot.docs) {
      final type = doc.data()['type'] as String;
      if (type == 'image') {
        imageCount++;
      } else if (type == 'video') {
        videoCount++;
      }
    }

    return {
      'total': snapshot.size,
      'images': imageCount,
      'videos': videoCount,
    };
  }
}
