import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AnalyticsService {
  final String baseUrl;

  AnalyticsService({String? baseUrl}) : baseUrl = baseUrl ?? AppConstants.backendBaseUrl;

  Future<void> trackDownload({required String noteId}) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final uri = Uri.parse('$baseUrl/analytics');
    await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'type': 'note_download',
        'noteId': noteId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  Future<List<Map<String, dynamic>>> getRecommendations({
    required String subject,
    required List<String> tags,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final uri = Uri.parse('$baseUrl/recommendations').replace(queryParameters: {
      'subject': subject,
      'tags': tags.join(','),
    });
    final res = await http.get(uri, headers: {
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List;
      return data.cast<Map<String, dynamic>>();
    }
    return [];
  }
}


