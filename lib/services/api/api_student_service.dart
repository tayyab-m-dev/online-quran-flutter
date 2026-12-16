import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'api_auth_service.dart';

class ApiStudentService {
  ApiStudentService._();

  static final ApiStudentService instance = ApiStudentService._();

  static String createSessionId() {
    final random = Random.secure();
    String hex(int length) => List<String>.generate(
      length,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();

    return '${hex(8)}-${hex(4)}-4${hex(3)}-'
        '${(8 + random.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
  }

  Future<Map<String, dynamic>> loadDashboard() async {
    final headers = await ApiAuthService.instance.activeStudentHeaders();
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    final uri = Uri.parse('${ApiAuthService.baseUrl}/api/student/dashboard')
        .replace(queryParameters: {'timezone_offset_minutes': '$offset'});
    final response = await http
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 15));
    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        (data['message'] ?? 'Unable to load your dashboard.').toString(),
      );
    }

    final dashboard = data['dashboard'];
    if (dashboard is! Map) {
      throw const FormatException('The dashboard response is incomplete.');
    }
    return Map<String, dynamic>.from(dashboard);
  }

  Future<void> recordReadingSession({
    required String sessionId,
    required int surahNumber,
    required int startAyah,
    required int endAyah,
    required int ayahsRead,
    required int translationAyahs,
    required int durationSeconds,
  }) async {
    if (!await _isActiveStudent()) return;

    final response = await http
        .post(
          Uri.parse('${ApiAuthService.baseUrl}/api/student/reading-sessions'),
          headers: await ApiAuthService.instance.activeStudentHeaders(),
          body: jsonEncode({
            'session_id': sessionId,
            'surah_number': surahNumber,
            'start_ayah_number': startAyah,
            'end_ayah_number': endAyah,
            'ayahs_read_count': ayahsRead,
            'translation_ayahs_count': translationAyahs,
            'duration_seconds': durationSeconds,
            'timezone_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, 'Unable to record reading activity.');
  }

  Future<void> recordListeningSession({
    required String sessionId,
    required int surahNumber,
    required int durationSeconds,
  }) async {
    if (!await _isActiveStudent()) return;

    final response = await http
        .post(
          Uri.parse('${ApiAuthService.baseUrl}/api/student/listening-sessions'),
          headers: await ApiAuthService.instance.activeStudentHeaders(),
          body: jsonEncode({
            'session_id': sessionId,
            'surah_number': surahNumber,
            'duration_seconds': durationSeconds,
            'timezone_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, 'Unable to record listening activity.');
  }

  Future<bool> _isActiveStudent() async {
    return ApiAuthService.instance.hasActiveStudentSession();
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('The server returned an invalid response.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  void _ensureSuccess(http.Response response, String fallback) {
    final data = _decodeResponse(response);
    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['success'] == true) {
      return;
    }
    throw Exception((data['message'] ?? fallback).toString());
  }
}
