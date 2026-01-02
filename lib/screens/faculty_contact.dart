// lib/screens/faculty_contact.dart
import 'package:flutter/material.dart';
import '../models/faculty_member.dart'; // Import the model
import '../services/faculty_service.dart'; // Import the service
import '../widgets/app_back_button.dart';
import '../theme/app_theme.dart';

class FacultyContactScreen extends StatefulWidget {
  const FacultyContactScreen({super.key});

  @override
  State<FacultyContactScreen> createState() => _FacultyContactScreenState();
}

class _FacultyContactScreenState extends State<FacultyContactScreen> {
  final FacultyService _facultyService = FacultyService();

  Widget buildContactCard(FacultyMember faculty) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16, top: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(faculty.name,
                        style: tokens.headingSmall.copyWith(fontSize: 18));
                  }),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.work_outline,
                          size: 20, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      // faculty.designation will now default to 'Faculty' if not in DB
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(faculty.designation,
                            style: tokens.bodyMedium);
                      }),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.phone, size: 20, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      // faculty.phoneNumber will now correctly map from 'phone' in DB
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(faculty.phoneNumber,
                            style: tokens.bodyMedium);
                      }),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.email, size: 20, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(faculty.email, style: tokens.bodyMedium);
                      }),
                    ],
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.grey[300],
              backgroundImage:
                  faculty.photoUrl != null && faculty.photoUrl!.isNotEmpty
                      ? NetworkImage(faculty.photoUrl!)
                      : null,
              child: faculty.photoUrl == null || faculty.photoUrl!.isEmpty
                  ? Text(
                      faculty.name.isNotEmpty
                          ? faculty.name[0].toUpperCase()
                          : '?',
                      style: TextStyle(fontSize: 24, color: Colors.grey[700]),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Faculty Contact',
              style: tokens.headingXL.copyWith(fontSize: 30));
        }),
      ),
      body: StreamBuilder<List<FacultyMember>>(
        stream: _facultyService.getFacultyMembers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No faculty members found.'));
          }

          final facultyList = snapshot.data!;

          final Map<String, List<FacultyMember>> groupedFaculty = {};
          for (var faculty in facultyList) {
            groupedFaculty
                .putIfAbsent(faculty.department, () => [])
                .add(faculty);
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: groupedFaculty.keys.length,
            itemBuilder: (context, index) {
              final String department = groupedFaculty.keys.elementAt(index);
              final List<FacultyMember> membersInDepartment =
                  groupedFaculty[department]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0, bottom: 0.0),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text(department,
                          style: tokens.headingSmall.copyWith(fontSize: 20));
                    }),
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: membersInDepartment.length,
                    itemBuilder: (context, memberIndex) {
                      return buildContactCard(membersInDepartment[memberIndex]);
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
