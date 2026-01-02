// lib/services/faculty_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/faculty_member.dart'; // Adjust path if your model is elsewhere

class FacultyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionPath = 'faculty contact'; // Your Firestore collection name for faculty

  Stream<List<FacultyMember>> getFacultyMembers() {
    return _firestore
        .collection(_collectionPath)
        .orderBy('department') // Primary sort by department
        .orderBy('name')       // Secondary sort by name
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => FacultyMember.fromFirestore(doc))
        .toList());
  }
}
