import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SGPAService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> saveSGPACalculation({
    required List<Map<String, dynamic>> subjects,
    required double sgpa,
    required String semester,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _firestore.collection('users')
        .doc(user.uid)
        .collection('sgpa_calculations')
        .add({
      'subjects': subjects.map((subject) => {
        'name': subject['name'],
        'credits': subject['credits'],
        'grade': subject['grade'],
      }).toList(),
      'sgpa': sgpa,
      'semester': semester,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getSGPACalculations() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    return _firestore.collection('users')
        .doc(user.uid)
        .collection('sgpa_calculations')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}