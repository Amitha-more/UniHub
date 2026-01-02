import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../core/errors/app_exception.dart';
import '../core/safe_execute.dart';
import '../core/retry.dart';

class ApiService {
  // Base URL helper across platforms
  static String get baseUrl {
    if (kIsWeb) {
      return const String.fromEnvironment('API_BASE_URL',
          defaultValue: 'http://localhost:8080');
    }
    if (Platform.isAndroid) {
      // Android emulator can reach host machine via 10.0.2.2
      return const String.fromEnvironment('API_BASE_URL',
          defaultValue: 'http://10.0.2.2:8080');
    }
    // iOS simulator & desktop
    return const String.fromEnvironment('API_BASE_URL',
        defaultValue: 'http://localhost:8080');
  }

  static Future<Map<String, dynamic>> search(String query) async {
    try {
      final uri = Uri.parse('$baseUrl/search')
          .replace(queryParameters: {'query': query});
      final response = await withTimeout(
        retry(() => http.get(
              uri,
              headers: const {'Content-Type': 'application/json'},
            )),
        const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw ServerException('Failed to search: ${response.statusCode}');
      }
    } catch (e, st) {
      throw AppException.from(
          e, st, {'op': 'search', 'endpoint': 'GET /search'});
    }
  }

  static Future<Map<String, dynamic>> getRecommendations({
    required String userId,
    required String idToken,
    String? subject,
    List<String>? tags,
    int limit = 10,
  }) async {
    try {
      final queryParams = <String, String>{
        'userId': userId,
        'limit': limit.toString(),
      };

      if (subject != null && subject.isNotEmpty) {
        queryParams['subject'] = subject;
      }

      if (tags != null && tags.isNotEmpty) {
        queryParams['tags'] = tags.join(',');
      }

      final uri = Uri.parse('$baseUrl/api/recommendations/personalized')
          .replace(queryParameters: queryParams);

      final response = await withTimeout(
        retry(() => http.get(
              uri,
              headers: {
                'Authorization': 'Bearer $idToken',
                'Content-Type': 'application/json',
              },
            )),
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw ServerException(
            'Failed to get recommendations: ${response.statusCode}');
      }
    } catch (e, st) {
      throw AppException.from(e, st, {
        'op': 'getRecommendations',
        'endpoint': 'GET /api/recommendations/personalized',
      });
    }
  }
}
