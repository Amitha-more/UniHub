import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CalculatorStorageService {
  static const String _sgpaKey = 'sgpa_calculation';
  static const String _cgpaKey = 'cgpa_calculation';

  Future<void> saveCalculation({required bool isCGPA, required List<Map<String, dynamic>> entries, required double result}) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'entries': entries,
      'result': result,
    };
    await prefs.setString(isCGPA ? _cgpaKey : _sgpaKey, jsonEncode(data));
  }

  Future<Map<String, dynamic>?> loadCalculation(bool isCGPA) async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(isCGPA ? _cgpaKey : _sgpaKey);
    if (str == null) return null;
    try {
      final decoded = jsonDecode(str);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearCalculation(bool isCGPA) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(isCGPA ? _cgpaKey : _sgpaKey);
  }
}