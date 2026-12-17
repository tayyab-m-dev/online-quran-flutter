import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_auth_service.dart';

class ApiStudentPortalService {
  ApiStudentPortalService._();

  static final ApiStudentPortalService instance = ApiStudentPortalService._();

  Future<Map<String, dynamic>> loadProgress({
    required DateTime from,
    required DateTime to,
  }) async {
    final uri = Uri.parse('${ApiAuthService.baseUrl}/api/student/progress')
        .replace(
          queryParameters: {
            'from': _dateOnly(from),
            'to': _dateOnly(to),
            'timezone_offset_minutes':
                '${DateTime.now().timeZoneOffset.inMinutes}',
          },
        );
    final data = await _get(uri);
    final progress = data['progress'];
    if (progress is! Map) {
      throw const FormatException('The progress response is incomplete.');
    }
    return Map<String, dynamic>.from(progress);
  }

  Future<Map<String, dynamic>> loadProfile() async {
    final data = await _get(
      Uri.parse('${ApiAuthService.baseUrl}/api/student/profile'),
    );
    final profile = data['profile'];
    if (profile is! Map) {
      throw const FormatException('The profile response is incomplete.');
    }
    return Map<String, dynamic>.from(profile);
  }

  Future<Map<String, dynamic>> loadReadingHistory({
    required int limit,
    String? before,
  }) async {
    final queryParameters = <String, String>{
      'limit': '$limit',
      'timezone_offset_minutes': '${DateTime.now().timeZoneOffset.inMinutes}',
    };
    if (before != null) queryParameters['before'] = before;

    return _get(
      Uri.parse('${ApiAuthService.baseUrl}/api/student/reading-history')
          .replace(queryParameters: queryParameters),
    );
  }

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> updates,
  ) async {
    final data = await _send(
      'PATCH',
      Uri.parse('${ApiAuthService.baseUrl}/api/student/profile'),
      body: updates,
    );
    final profile = data['profile'];
    if (profile is! Map) {
      throw const FormatException(
        'The updated profile response is incomplete.',
      );
    }
    return Map<String, dynamic>.from(profile);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _send(
      'POST',
      Uri.parse('${ApiAuthService.baseUrl}/api/student/change-password'),
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  Future<Map<String, dynamic>> loadNotifications() async {
    return _get(
      Uri.parse('${ApiAuthService.baseUrl}/api/student/notifications'),
    );
  }

  Future<int> loadUnreadNotificationCount() async {
    final data = await _get(
      Uri.parse(
        '${ApiAuthService.baseUrl}/api/student/notifications/unread-count',
      ),
    );
    final count = data['unread_count'];
    if (count is! num || count < 0) {
      throw const FormatException(
        'The unread notification count is incomplete.',
      );
    }
    return count.toInt();
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _send(
      'PATCH',
      Uri.parse(
        '${ApiAuthService.baseUrl}/api/student/notifications/'
        '$notificationId/read',
      ),
    );
  }

  Future<void> markAllNotificationsRead() async {
    await _send(
      'PATCH',
      Uri.parse('${ApiAuthService.baseUrl}/api/student/notifications/read-all'),
    );
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final response = await http
        .get(uri, headers: await ApiAuthService.instance.activeStudentHeaders())
        .timeout(const Duration(seconds: 15));
    return _decodeSuccess(response);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    final headers = await ApiAuthService.instance.activeStudentHeaders();
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 15),
    );
    final response = await http.Response.fromStream(streamedResponse);
    return _decodeSuccess(response);
  }

  Map<String, dynamic> _decodeSuccess(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('The server returned an invalid response.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(
        (data['message'] ?? 'The request could not be completed.').toString(),
      );
    }
    return data;
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
