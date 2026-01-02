import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/club_post.dart';
import '../models/club_comment.dart';

class ClubPostService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==================== POSTS ====================

  /// Create a new post
  Future<String> createPost({
    required String clubId,
    required String content,
    PostType type = PostType.general,
    List<String> imageUrls = const [],
    String? eventId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get user name
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userName = userDoc.data()?['name'] ?? 'Unknown User';

    final post = ClubPost(
      id: '',
      clubId: clubId,
      authorId: user.uid,
      authorName: userName,
      content: content,
      type: type,
      imageUrls: imageUrls,
      eventId: eventId,
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    );

    final docRef = await _firestore.collection('club_posts').add(post.toFirestore());
    return docRef.id;
  }

  /// Get all posts for a club
  Stream<List<ClubPost>> getClubPosts(String clubId) {
    return _firestore
        .collection('club_posts')
        .where('clubId', isEqualTo: clubId)
        .orderBy('isPinned', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ClubPost.fromFirestore(doc)).toList());
  }

  /// Get a single post
  Future<ClubPost?> getPostById(String postId) async {
    final doc = await _firestore.collection('club_posts').doc(postId).get();
    if (!doc.exists) return null;
    return ClubPost.fromFirestore(doc);
  }

  /// Update post
  Future<void> updatePost({
    required String postId,
    String? content,
    List<String>? imageUrls,
    bool? isPinned,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': Timestamp.now(),
    };

    if (content != null) updates['content'] = content;
    if (imageUrls != null) updates['imageUrls'] = imageUrls;
    if (isPinned != null) updates['isPinned'] = isPinned;

    await _firestore.collection('club_posts').doc(postId).update(updates);
  }

  /// Delete post
  Future<void> deletePost(String postId) async {
    // Delete all comments first
    final commentsSnapshot = await _firestore
        .collection('club_comments')
        .where('postId', isEqualTo: postId)
        .get();

    final batch = _firestore.batch();
    for (final doc in commentsSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // Delete the post
    batch.delete(_firestore.collection('club_posts').doc(postId));
    await batch.commit();
  }

  /// Pin/Unpin post
  Future<void> togglePinPost(String postId, bool isPinned) async {
    await _firestore.collection('club_posts').doc(postId).update({
      'isPinned': isPinned,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Like/Unlike post
  Future<void> toggleLikePost(String postId, String userId) async {
    final postRef = _firestore.collection('club_posts').doc(postId);
    final postDoc = await postRef.get();
    
    if (!postDoc.exists) return;

    final likes = List<String>.from(postDoc.data()?['likes'] ?? []);
    
    if (likes.contains(userId)) {
      likes.remove(userId);
    } else {
      likes.add(userId);
    }

    await postRef.update({
      'likes': likes,
      'updatedAt': Timestamp.now(),
    });
  }

  // ==================== COMMENTS ====================

  /// Add a comment to a post
  Future<String> addComment({
    required String postId,
    required String content,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get user name
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userName = userDoc.data()?['name'] ?? 'Unknown User';

    final comment = ClubComment(
      id: '',
      postId: postId,
      authorId: user.uid,
      authorName: userName,
      content: content,
      createdAt: Timestamp.now(),
    );

    final batch = _firestore.batch();

    // Add comment
    final commentRef = _firestore.collection('club_comments').doc();
    batch.set(commentRef, comment.toFirestore());

    // Increment comment count
    final postRef = _firestore.collection('club_posts').doc(postId);
    batch.update(postRef, {
      'commentCount': FieldValue.increment(1),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();
    return commentRef.id;
  }

  /// Get comments for a post
  Stream<List<ClubComment>> getPostComments(String postId) {
    return _firestore
        .collection('club_comments')
        .where('postId', isEqualTo: postId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ClubComment.fromFirestore(doc)).toList());
  }

  /// Delete comment
  Future<void> deleteComment(String commentId, String postId) async {
    final batch = _firestore.batch();

    // Delete comment
    batch.delete(_firestore.collection('club_comments').doc(commentId));

    // Decrement comment count
    final postRef = _firestore.collection('club_posts').doc(postId);
    batch.update(postRef, {
      'commentCount': FieldValue.increment(-1),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();
  }

  /// Like/Unlike comment
  Future<void> toggleLikeComment(String commentId, String userId) async {
    final commentRef = _firestore.collection('club_comments').doc(commentId);
    final commentDoc = await commentRef.get();
    
    if (!commentDoc.exists) return;

    final likes = List<String>.from(commentDoc.data()?['likes'] ?? []);
    
    if (likes.contains(userId)) {
      likes.remove(userId);
    } else {
      likes.add(userId);
    }

    await commentRef.update({'likes': likes});
  }

  // ==================== UTILITY ====================

  /// Check if user is admin or post author
  Future<bool> canModifyPost(String postId, String userId) async {
    final post = await getPostById(postId);
    if (post == null) return false;

    // Check if user is the author
    if (post.authorId == userId) return true;

    // Check if user is global admin
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return false;
    final isGlobalAdmin = (userDoc.data()?['isGlobalAdmin'] ?? false) as bool;
    return isGlobalAdmin;
  }
}
