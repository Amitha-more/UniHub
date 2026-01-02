// lib/models/faculty_member.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class FacultyMember {
  final String id; // This will typically be the Firestore document ID
  final String name;
  final String department;
  final String designation; // e.g., 'Professor', 'Assistant Professor'
  final String phoneNumber;
  final String email;
  final String? photoUrl; // Optional

  FacultyMember({
    required this.id,
    required this.name,
    required this.department,
    required this.designation,
    required this.phoneNumber,
    required this.email,
    this.photoUrl,
  });

  factory FacultyMember.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return FacultyMember(
      // If 'facultyId' is a field in your doc, use: data['facultyId'] ?? doc.id
      // Otherwise, doc.id is standard for the document's unique identifier.
      id: doc.id,
      name: data['name'] ?? 'N/A',
      department: data['department'] ?? 'N/A',
      designation: data['designation'] ?? 'Faculty',
      // Default if not present
      phoneNumber: data['phone'] ?? 'N/A',
      // Reads from your 'phone' field
      email: data['email'] ?? 'N/A',
      photoUrl: data['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'department': department,
      'designation': designation,
      'phone': phoneNumber,
      // Writes to 'phone' field
      'email': email,
      // 'facultyId': id, // Only include if 'facultyId' is a separate field you manage
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }
}
