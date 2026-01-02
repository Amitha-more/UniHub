import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/note.dart';
import '../models/paginated_result.dart';
import 'api_service.dart';

class NoteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Backend base URL sourced from centralized ApiService (platform-aware and dart-define override)
  static String get backendBaseUrl => ApiService.baseUrl;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get user profile from users collection
  Future<Map<String, dynamic>?> _getUserProfile(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return userDoc.data();
      }
      return null;
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }

  // Upload note to Firebase Storage and Firestore
  Future<String> uploadNote({
    required String title,
    required String subject,
    required List<String> tags,
    required File file,
  }) async {
    return _uploadNoteInternal(
      title: title,
      subject: subject,
      tags: tags,
      file: file,
      monitorProgress: false,
    );
  }

  // Upload with progress tracking
  Future<String> uploadNoteWithProgress({
    required String title,
    required String subject,
    required List<String> tags,
    required File file,
    Function(double)? onProgress,
  }) async {
    return _uploadNoteInternal(
      title: title,
      subject: subject,
      tags: tags,
      file: file,
      monitorProgress: true,
      onProgress: onProgress,
    );
  }

  // Internal helper to handle upload logic
  Future<String> _uploadNoteInternal({
    required String title,
    required String subject,
    required List<String> tags,
    required File file,
    required bool monitorProgress,
    Function(double)? onProgress,
  }) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('User not authenticated');

      final noteRef = _firestore.collection('notes').doc();
      final noteId = noteRef.id;

      // Upload file to Firebase Storage
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final storageRef = _storage.ref().child('notes/$noteId/$fileName');

      print('Uploading file to Firebase Storage...');
      final uploadTask = storageRef.putFile(file);

      if (monitorProgress) {
        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final double progress =
              snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress?.call(progress);
          print('Upload progress: ${(progress * 100).toStringAsFixed(1)}%');
        });
      }

      // Wait for upload to complete
      final uploadResult = await uploadTask;
      final fileUrl = await uploadResult.ref.getDownloadURL();
      print('File uploaded successfully. URL: $fileUrl');

      // Get user profile from users collection
      final userProfile = await _getUserProfile(user.uid);

      // Extract name and email from user profile
      String uploaderName = 'Unknown User';
      String uploaderEmail = user.email ?? 'unknown@email.com';

      if (userProfile != null) {
        uploaderName = userProfile['name'] ?? 'Unknown User';
        uploaderEmail =
            userProfile['email'] ?? user.email ?? 'unknown@email.com';
      }

      // Create note document
      final noteData = {
        'id': noteId,
        'title': title,
        'subject': subject,
        'tags': tags,
        'uploaderId': user.uid,
        'uploaderName': uploaderName,
        'uploaderEmail': uploaderEmail,
        'fileUrl': fileUrl,
        'fileType': _getFileType(file.path),
        'fileSizeMB': (await file.length()) / (1024 * 1024),
        'uploadedAt': FieldValue.serverTimestamp(),
      };

      await noteRef.set(noteData);
      print('Note document created successfully in Firestore');

      await _recordAnalytics('note_created', noteId, subject: subject);

      return noteId;
    } catch (e) {
      print('Upload error: $e');
      // Cleanup logic would go here
      throw Exception('Failed to upload note: $e');
    }
  }

  // Search notes in Firestore (all branches) - legacy method, use searchNotesWithBranchFilter instead
  Future<List<Note>> searchNotes({
    String? query,
    String? subject,
    List<String>? tags,
  }) async {
    try {
      Query notesQuery = _firestore.collection('notes');

      // Filter out deleted notes
      notesQuery = notesQuery.where('isDeleted', isEqualTo: false);

      // Apply filters
      if (subject != null && subject.isNotEmpty) {
        notesQuery = notesQuery.where('subject', isEqualTo: subject);
      }

      // Execute query
      final querySnapshot = await notesQuery.get();
      final List<Note> notes = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;

        // Apply text search filter
        if (query != null && query.isNotEmpty) {
          final title = data['title']?.toString().toLowerCase() ?? '';
          final noteSubject = data['subject']?.toString().toLowerCase() ?? '';
          final noteTags = List<String>.from(data['tags'] ?? []);

          final queryLower = query.toLowerCase();
          final bool matches = title.contains(queryLower) ||
              noteSubject.contains(queryLower) ||
              noteTags.any((tag) => tag.toLowerCase().contains(queryLower));

          if (!matches) continue;
        }

        // Apply tag filter
        if (tags != null && tags.isNotEmpty) {
          final noteTags = List<String>.from(data['tags'] ?? []);
          final bool hasMatchingTag = tags.any((searchTag) => noteTags.any(
              (noteTag) =>
                  noteTag.toLowerCase().contains(searchTag.toLowerCase())));

          if (!hasMatchingTag) continue;
        }

        notes.add(Note.fromMap(data));
      }

      return notes;
    } catch (e) {
      throw Exception('Failed to search notes: $e');
    }
  }

  // Get recommendations from backend - CRITICAL: No fallback to unfiltered search
  Future<List<Note>> getRecommendations({
    String? subject,
    List<String>? tags,
    int limit = 10,
  }) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw Exception(
            'User not authenticated - please log in to get personalized recommendations');
      }

      // Get Firebase ID token
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Unable to authenticate request');
      }

      // Delegate HTTP call to centralized ApiService (handles baseUrl, timeouts, retries, mapping)
      final apiResult = await ApiService.getRecommendations(
        userId: user.uid,
        idToken: idToken,
        subject: subject,
        tags: tags,
        limit: limit,
      );

      if (apiResult['success'] == true) {
        final List<dynamic> recommendationsData = apiResult['data'] ?? [];
        final notes = recommendationsData
            .map((item) => Note.fromMap({
                  'id': item['noteId'] ?? '',
                  'noteId': item['noteId'] ?? '',
                  'title': item['title'] ?? '',
                  'subject': item['subject'] ?? '',
                  'tags': List<String>.from(item['tags'] ?? []),
                  'uploaderId': item['uploaderId'] ?? '',
                  'uploaderName': item['uploaderName'] ?? 'Unknown User',
                  'fileUrl': item['fileUrl'] ?? '',
                  'fileType': item['fileType'] ?? 'PDF',
                  'fileSizeMB': (item['fileSizeMB'] as num?)?.toDouble() ?? 0.0,
                  'uploadedAt': DateTime.now().millisecondsSinceEpoch,
                  'score': (item['score'] as num?)?.toDouble() ?? 0.0,
                }))
            .toList();

        // Filter out hidden notes
        return await _filterHiddenNotes(notes);
      }

      // CRITICAL: Do not fall back to unfiltered search; maintain branch-only behavior
      throw Exception('Backend recommendation API failed');
    } catch (e) {
      print('Recommendation error: $e');
      // Maintain branch-only behavior; surface the error to UI
      throw Exception('Unable to get personalized recommendations: $e');
    }
  }

  // Search all notes from Firestore (all branches)
  @Deprecated('Use searchNotesWithBranchFilterPaginated instead')
  Future<List<Note>> searchNotesWithBranchFilter({
    String? query,
    String? subject,
    List<String>? tags,
  }) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw Exception('Please log in to search notes');
      }

      // Query Firestore directly to get all notes (regardless of branch)
      Query notesQuery = _firestore.collection('notes');

      // Note: Do NOT filter by isDeleted at query-time, because many legacy
      // documents may not have this field set at all. We'll filter in code
      // by skipping docs where isDeleted == true.

      // Apply subject filter if provided
      if (subject != null && subject.isNotEmpty) {
        notesQuery = notesQuery.where('subject', isEqualTo: subject);
      }

      // Execute query
      final querySnapshot = await notesQuery.get();
      final List<Note> notes = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;

        // Skip deleted notes (treat missing field as not deleted)
        if ((data['isDeleted'] as bool?) == true) {
          continue;
        }

        // Apply text search filter (query)
        if (query != null && query.trim().isNotEmpty) {
          final title = data['title']?.toString().toLowerCase() ?? '';
          final noteSubject = data['subject']?.toString().toLowerCase() ?? '';
          final noteTags = List<String>.from(data['tags'] ?? []);

          final queryLower = query.toLowerCase();
          final bool matches = title.contains(queryLower) ||
              noteSubject.contains(queryLower) ||
              noteTags.any((tag) => tag.toLowerCase().contains(queryLower));

          if (!matches) continue;
        }

        // Apply tag filter if provided
        if (tags != null && tags.isNotEmpty) {
          final noteTags = List<String>.from(data['tags'] ?? []);
          final bool hasMatchingTag = tags.any((searchTag) => noteTags.any(
              (noteTag) =>
                  noteTag.toLowerCase().contains(searchTag.toLowerCase())));

          if (!hasMatchingTag) continue;
        }

        notes.add(Note.fromMap(data));
      }

      // Filter out hidden notes
      return await _filterHiddenNotes(notes);
    } catch (e) {
      print('Search failed: $e');
      throw Exception(
          'Unable to search notes: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  // Search all notes with pagination support (all branches)
  Future<PaginatedResult<Note>> searchNotesWithBranchFilterPaginated({
    String? query,
    String? subject,
    List<String>? tags,
    DocumentSnapshot? startAfter,
    int limit = 20,
  }) async {
    try {
      print(
          '📚 SERVICE: searchNotesWithBranchFilterPaginated called - query=$query, subject=$subject, tags=$tags, limit=$limit');

      final user = currentUser;
      if (user == null) {
        throw Exception('Please log in to search notes');
      }

      // NOTE: Text search and tag filtering must be done client-side in Firestore
      // because they require contains/array-contains-any operations not supported efficiently.
      // So we need to fetch more documents than the limit and filter them.

      // When there's a text query or tag filter, we need to fetch more documents
      // to ensure we get enough results after client-side filtering
      final bool hasClientSideFilter =
          (query != null && query.trim().isNotEmpty) ||
              (tags != null && tags.isNotEmpty);
      final int fetchLimit =
          hasClientSideFilter ? limit * 5 : limit; // Fetch 5x more if filtering

      print(
          '📚 SERVICE: hasClientSideFilter=$hasClientSideFilter, fetchLimit=$fetchLimit');

      // Build base query - DO NOT filter by isDeleted in query as many docs may not have this field
      // We'll filter it client-side instead
      Query notesQuery = _firestore
          .collection('notes')
          .orderBy('uploadedAt', descending: true);

      // Apply subject filter if provided (this CAN be done in Firestore)
      if (subject != null && subject.isNotEmpty) {
        notesQuery = notesQuery.where('subject', isEqualTo: subject);
      }

      // Apply pagination
      if (startAfter != null) {
        notesQuery = notesQuery.startAfterDocument(startAfter);
      }

      notesQuery =
          notesQuery.limit(fetchLimit + 1); // Fetch one extra to check hasMore

      // Execute query
      print('📚 SERVICE: Executing Firestore query...');
      final querySnapshot = await notesQuery.get();
      print(
          '📚 SERVICE: Got ${querySnapshot.docs.length} documents from Firestore');

      final List<Note> notes = [];
      DocumentSnapshot? lastDoc;
      bool hasMore = false;

      // Process results - only count documents that pass all filters
      int processedCount = 0;
      int filteredOutCount = 0;

      for (var doc in querySnapshot.docs) {
        processedCount++;
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;

        // Filter out deleted notes (client-side check)
        if ((data['isDeleted'] as bool?) == true) {
          filteredOutCount++;
          print('📚 SERVICE: Skipping deleted note: ${data['title']}');
          continue;
        }

        // Apply text search filter (query)
        if (query != null && query.trim().isNotEmpty) {
          final title = data['title']?.toString().toLowerCase() ?? '';
          final noteSubject = data['subject']?.toString().toLowerCase() ?? '';
          final noteTags = List<String>.from(data['tags'] ?? []);

          final queryLower = query.toLowerCase();
          final bool matches = title.contains(queryLower) ||
              noteSubject.contains(queryLower) ||
              noteTags.any((tag) => tag.toLowerCase().contains(queryLower));

          if (!matches) {
            filteredOutCount++;
            continue;
          }
        }

        // Apply tag filter if provided
        if (tags != null && tags.isNotEmpty) {
          final noteTags = List<String>.from(data['tags'] ?? []);
          final bool hasMatchingTag = tags.any((searchTag) => noteTags.any(
              (noteTag) =>
                  noteTag.toLowerCase().contains(searchTag.toLowerCase())));

          if (!hasMatchingTag) {
            filteredOutCount++;
            print(
                '📚 SERVICE: Note "${data['title']}" tags $noteTags don\'t match search tags $tags');
            continue;
          }
        }

        // Document passed all filters - check if we've reached the limit
        if (notes.length >= limit) {
          hasMore = true;
          lastDoc = doc; // Save the last document for pagination
          break;
        }

        print(
            '📚 SERVICE: ✅ Keeping note: ${data['title']} with tags: ${data['tags']}');
        notes.add(Note.fromMap(data));
        lastDoc = doc;
      }

      print(
          '📚 SERVICE: Processed $processedCount docs, filtered out $filteredOutCount, kept ${notes.length} notes');

      // Filter out hidden notes
      final filteredNotes = await _filterHiddenNotes(notes);
      print(
          '📚 SERVICE: After hiding filter: ${filteredNotes.length} notes, hasMore=$hasMore');

      return PaginatedResult<Note>(
        items: filteredNotes,
        lastDocument: lastDoc,
        hasMore: hasMore,
      );
    } catch (e) {
      print('📚 SERVICE ERROR: Paginated search failed: $e');
      throw Exception(
          'Unable to search notes: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  // Browse notes with filters and pagination (all branches)
  Future<Map<String, dynamic>> browseNotes({
    String? subject,
    List<String>? tags,
    String sortBy = 'recent',
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      // Use direct Firestore search (all branches)
      final notes = await searchNotesWithBranchFilter(
        subject: subject,
        tags: tags,
      );

      // Apply sorting
      switch (sortBy) {
        case 'title':
          notes.sort((a, b) => a.title.compareTo(b.title));
          break;
        case 'subject':
          notes.sort((a, b) => a.subject.compareTo(b.subject));
          break;
        case 'recent':
        default:
          notes.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
          break;
      }

      // Apply pagination
      final startIndex = offset;
      final endIndex = (startIndex + limit).clamp(0, notes.length);
      final paginatedNotes = notes.sublist(startIndex, endIndex);

      return {
        'notes': paginatedNotes,
        'totalCount': notes.length,
        'hasMore': endIndex < notes.length,
      };
    } catch (e) {
      throw Exception(
          'Failed to browse notes: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  // Get available subjects
  Future<List<String>> getSubjects() async {
    // Optimized: Return static list instead of reading entire DB
    // TODO: Fetch from a 'metadata' document in Firestore if dynamic updates are needed
    return [
      'Computer Science',
      'Mathematics',
      'Physics',
      'Chemistry',
      'Biology',
      'Engineering',
      'Economics',
      'Psychology',
      'History',
      'Literature'
    ]..sort();
  }

  // Get popular tags
  Future<List<String>> getPopularTags() async {
    // Optimized: Return static list instead of reading 50 random docs
    // TODO: Fetch from a 'metadata' document in Firestore
    return [
      'exam',
      'notes',
      'assignment',
      'lecture',
      'lab',
      'project',
      'midterm',
      'final',
      'study-guide',
      'reference'
    ];
  }

  // Download note file
  Future<String> getDownloadUrl(String noteId) async {
    try {
      final doc = await _firestore.collection('notes').doc(noteId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data['fileUrl'] ?? '';
      }
      return '';
    } catch (e) {
      print('Error getting download URL: $e');
      return '';
    }
  }

  // Record interaction for recommendations
  Future<void> recordInteraction(String noteId, String interactionType,
      {String? subject}) async {
    try {
      final user = currentUser;
      if (user == null) return;

      // Record in backend for recommendations
      await _recordInteraction(noteId, interactionType, subject: subject);

      // Record analytics
      if (interactionType == 'download') {
        await _recordAnalytics('note_download', noteId, subject: subject);
      }
    } catch (e) {
      // Fail silently for analytics
    }
  }

  // Private helper methods
  String _getFileType(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();
    switch (extension) {
      case 'pdf':
        return 'PDF';
      case 'doc':
      case 'docx':
        return 'DOCX';
      case 'jpg':
      case 'jpeg':
        return 'JPG';
      case 'png':
        return 'PNG';
      default:
        return extension.toUpperCase();
    }
  }

  Future<void> _recordAnalytics(String type, String noteId,
      {String? subject}) async {
    try {
      final user = currentUser;
      if (user == null) return;

      final idToken = await user.getIdToken();

      await http.post(
        Uri.parse('$backendBaseUrl/analytics'),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'type': type,
          'noteId': noteId,
          'subject': subject,
          'uploaderId': user.uid,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } catch (e) {
      // Fail silently for analytics
    }
  }

  Future<void> _recordInteraction(String noteId, String interactionType,
      {String? subject}) async {
    try {
      final user = currentUser;
      if (user == null) return;

      final idToken = await user.getIdToken();

      await http.post(
        Uri.parse('$backendBaseUrl/api/recommendations/interaction'),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'userId': user.uid,
          'noteId': noteId,
          'interactionType': interactionType,
          'subject': subject,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } catch (e) {
      // Fail silently
    }
  }

  // Report a note
  Future<bool> reportNote({
    required String noteId,
    required String reason,
    String? details,
  }) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw Exception('Please log in to report notes');
      }

      // Check if user already reported this note
      final existingReport = await _firestore
          .collection('reports')
          .where('userId', isEqualTo: user.uid)
          .where('noteId', isEqualTo: noteId)
          .get();

      if (existingReport.docs.isNotEmpty) {
        throw Exception('You have already reported this note');
      }

      // Get Firebase ID token
      final idToken = await user.getIdToken();

      // Call backend API
      final response = await http.post(
        Uri.parse('$backendBaseUrl/api/notes/report'),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'userId': user.uid,
          'noteId': noteId,
          'reason': reason,
          'details': details,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      } else {
        throw Exception('Failed to submit report: ${response.statusCode}');
      }
    } catch (e) {
      print('Report error: $e');
      throw Exception(
          'Failed to report note: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  // Check if user has already reported a note
  Future<bool> hasUserReportedNote(String noteId) async {
    try {
      final user = currentUser;
      if (user == null) return false;

      final existingReport = await _firestore
          .collection('reports')
          .where('userId', isEqualTo: user.uid)
          .where('noteId', isEqualTo: noteId)
          .get();

      return existingReport.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Get report count for a note (for display purposes)
  Future<int> getReportCount(String noteId) async {
    try {
      final snapshot = await _firestore
          .collection('reports')
          .where('noteId', isEqualTo: noteId)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Hide a note for the current user (stored in user's hiddenNotes subcollection)
  Future<void> hideNoteForUser(String noteId) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw Exception('Please log in to hide notes');
      }

      // Store in user's hiddenNotes subcollection
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('hiddenNotes')
          .doc(noteId)
          .set({
        'noteId': noteId,
        'hiddenAt': FieldValue.serverTimestamp(),
      });

      print('Note $noteId hidden for user ${user.uid}');
    } catch (e) {
      print('Hide note error: $e');
      throw Exception(
          'Failed to hide note: ${e.toString().replaceAll('Exception: ', '')}');
    }
  }

  // Unhide a note for the current user
  Future<void> unhideNoteForUser(String noteId) async {
    try {
      final user = currentUser;
      if (user == null) return;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('hiddenNotes')
          .doc(noteId)
          .delete();

      print('Note $noteId unhidden for user ${user.uid}');
    } catch (e) {
      print('Unhide note error: $e');
    }
  }

  // Check if a note is hidden by the current user
  Future<bool> isNoteHiddenByUser(String noteId) async {
    try {
      final user = currentUser;
      if (user == null) return false;

      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('hiddenNotes')
          .doc(noteId)
          .get();

      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Get all hidden note IDs for the current user
  Future<Set<String>> getHiddenNoteIds() async {
    try {
      final user = currentUser;
      if (user == null) return {};

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('hiddenNotes')
          .get();

      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      return {};
    }
  }

  // Filter out hidden notes from a list
  Future<List<Note>> _filterHiddenNotes(List<Note> notes) async {
    final hiddenNoteIds = await getHiddenNoteIds();
    if (hiddenNoteIds.isEmpty) return notes;

    return notes.where((note) => !hiddenNoteIds.contains(note.id)).toList();
  }
}
