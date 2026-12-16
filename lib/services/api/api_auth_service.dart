import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiAuthResult {
  final bool ok;
  final String message;
  final String? status;
  final Map<String, dynamic>? user;

  const ApiAuthResult({
    required this.ok,
    required this.message,
    this.status,
    this.user,
  });
}

class ApiAuthService {
  ApiAuthService._();

  static final ApiAuthService instance = ApiAuthService._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5000',
  );

  static const String _tokenKey = 'api_token';
  static const String _userKey = 'api_user';

  Future<ApiAuthResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'full_name': name.trim(),
              'email': email.trim(),
              'phone': phone.trim(),
              'password': password,
              'role': role,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeResponse(response);
      if (response.statusCode == 201 && data['success'] == true) {
        await _saveSession(data);
        final user = _readUser(data['user']);
        return ApiAuthResult(
          ok: true,
          message: (data['message'] ?? 'Account submitted.').toString(),
          status: user['status']?.toString(),
          user: user,
        );
      }

      return ApiAuthResult(
        ok: false,
        message: (data['message'] ?? 'Registration failed.').toString(),
      );
    } on FormatException {
      return const ApiAuthResult(
        ok: false,
        message: 'The server returned an invalid response.',
      );
    } catch (_) {
      return const ApiAuthResult(
        ok: false,
        message: 'Could not connect to the server. Check that the backend is running.',
      );
    }
  }

  Future<ApiAuthResult> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'remember_me': rememberMe,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeResponse(response);

      if (response.statusCode == 200 && data['success'] == true) {
        await _saveSession(data);
        final user = _readUser(data['user']);
        return ApiAuthResult(
          ok: true,
          message: (data['message'] ?? 'Login successful.').toString(),
          status: user['status']?.toString(),
          user: user,
        );
      }

      return ApiAuthResult(
        ok: false,
        message: (data['message'] ?? 'Login failed.').toString(),
        status: data['status']?.toString(),
      );
    } on FormatException {
      return const ApiAuthResult(
        ok: false,
        message: 'The server returned an invalid response.',
      );
    } catch (_) {
      return const ApiAuthResult(
        ok: false,
        message: 'Could not connect to the server. Check that the backend is running.',
      );
    }
  }

  Future<Map<String, dynamic>?> getCurrentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson == null) {
      await prefs.remove(_tokenKey);
      await prefs.remove('api_role');
      return null;
    }

    final user = _readUser(jsonDecode(userJson));
    if (user.isEmpty) return null;
    return user;
  }

  Future<Map<String, dynamic>> refreshCurrentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      throw Exception('Please sign in again.');
    }

    final response = await http
        .get(
          Uri.parse('$baseUrl/api/auth/me'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final user = _readUser(data['user']);
      await _saveUser(prefs, user);
      return user;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      await logout();
    }
    throw Exception(
      (data['message'] ?? 'Unable to check account status.').toString(),
    );
  }

  Future<Map<String, String>> activeStudentHeaders() async {
    final session = await getCurrentSession();
    if (session?['status'] != 'ACTIVE' || session?['role'] != 'student') {
      throw StateError('An active student account is required.');
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      throw StateError('Please sign in again.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<bool> hasActiveStudentSession() async {
    final session = await getCurrentSession();
    if (session?['status'] != 'ACTIVE' || session?['role'] != 'student') {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<String> contactSupport(String message) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      throw Exception('Please sign in again.');
    }

    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/support'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'message': message.trim()}),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeResponse(response);

    if (response.statusCode == 201 && data['success'] == true) {
      return (data['message'] ?? 'Support request submitted.').toString();
    }
    throw Exception(
      (data['message'] ?? 'Could not submit your support request.').toString(),
    );
  }

  Future<String?> getCurrentRole() async {
    final user = await getCurrentSession();
    if (user == null || user['status'] != 'ACTIVE') return null;
    return user['role']?.toString().toLowerCase();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Expected a JSON object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Map<String, dynamic> _readUser(dynamic value) {
    if (value is! Map) return <String, dynamic>{};
    return Map<String, dynamic>.from(value);
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final token = data['token'];
    final user = _readUser(data['user']);
    if (token is! String || token.isEmpty || user.isEmpty) {
      throw const FormatException(
        'The server response did not include a session.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await _saveUser(prefs, user);
  }

  Future<void> _saveUser(
    SharedPreferences prefs,
    Map<String, dynamic> user,
  ) async {
    final role = (user['role'] ?? '').toString().toLowerCase();
    final status = (user['status'] ?? '').toString().toUpperCase();
    await prefs.setString(
      _userKey,
      jsonEncode({...user, 'role': role, 'status': status}),
    );
  }
}
