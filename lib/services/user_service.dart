import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  // Singleton pattern
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get the current user's name
  /// Returns 'Student' if not found or error occurs
  Future<String> getCurrentUserName() async {
    final user = _auth.currentUser;
    if (user == null) return 'Student';

    try {
      // Try to get from cache first for speed
      try {
        final docSnapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .get(const GetOptions(source: Source.cache));

        if (docSnapshot.exists && docSnapshot.data() != null) {
          return docSnapshot.data()!['name'] ?? 'Student';
        }
      } catch (_) {
        // Cache miss or error, proceed to server
      }

      // Fetch from server
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (userDoc.exists) {
        return userDoc.data()?['name'] ?? 'Student';
      }
      return 'Student';
    } catch (e) {
      print('Error fetching user name: $e');
      return 'Student';
    }
  }

  /// Get full user profile
  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      return userDoc.data();
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }

  /// Check if user is a global admin
  Future<bool> isGlobalAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists && userDoc.data()?['isGlobalAdmin'] == true) {
        return true;
      }
      return false;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String name,
    required String phone,
    required String branch,
    String? email,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'name': name,
        'email': email ?? user.email,
        'phone': phone,
        'branch': branch,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error updating profile: $e');
      throw Exception('Failed to update profile: $e');
    }
  }
}
