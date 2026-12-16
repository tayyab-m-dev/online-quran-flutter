import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_auth_service.dart';

class ApiStudentCoursesService {
  ApiStudentCoursesService._();

  static final ApiStudentCoursesService instance = ApiStudentCoursesService._();

  Future<String> _token() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('api_token');
    if (token == null || token.isEmpty) {
      throw Exception('Please sign in with an active student account.');
    }
    return token;
  }

  Future<Map<String, dynamic>> _request({
    required String path,
    required String method,
    Map<String, dynamic>? body,
  }) async {
    final headers = {
      'Authorization': 'Bearer ${await _token()}',
      'Content-Type': 'application/json',
    };
    final uri = Uri.parse('${ApiAuthService.baseUrl}/api/student/$path');
    final response = switch (method) {
      'POST' =>
        await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 15)),
      'PATCH' =>
        await http
            .patch(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 15)),
      _ =>
        await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15)),
    };
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The server returned an invalid response.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw Exception(
        decoded['message'] ?? 'Unable to load course information.',
      );
    }
    return decoded;
  }

  Future<Map<String, dynamic>> submitApplication({
    required String courseId,
    required String readingLevel,
    required String learningGoals,
    required String preferredSchedule,
    String message = '',
  }) {
    return _request(
      path: 'applications',
      method: 'POST',
      body: {
        'course_id': courseId,
        'reading_level': readingLevel,
        'learning_goals': learningGoals,
        'preferred_schedule': preferredSchedule,
        'message': message,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getApplications() async {
    final response = await _request(path: 'applications', method: 'GET');
    return List<Map<String, dynamic>>.from(response['applications']);
  }

  Future<List<Map<String, dynamic>>> getMyCourses() async {
    final response = await _request(path: 'courses/mine', method: 'GET');
    return List<Map<String, dynamic>>.from(response['courses']);
  }

  Future<Map<String, dynamic>> getCourseDetails(String courseId) async {
    final response = await _request(path: 'courses/$courseId', method: 'GET');
    return Map<String, dynamic>.from(response['course']);
  }

  Future<void> updateLessonStatus({
    required String courseId,
    required String lessonId,
    required String status,
  }) async {
    await _request(
      path: 'courses/$courseId/lessons/$lessonId',
      method: 'PATCH',
      body: {'status': status},
    );
  }
}
