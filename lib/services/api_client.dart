import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class AuthResult {
  final String token;
  final String role;

  AuthResult({required this.token, required this.role});
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client
  ();

  static const String baseUrl = 'https://intensely-pleasing-bear.ngrok-free.app/api';

  final http.Client _client;

  Future<Map<String, dynamic>> _handleJsonResponse(http.Response response) async {
    final status = response.statusCode;
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      } else {
        throw const FormatException('Unexpected JSON format');
      }
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }

    if (status < 200 || status >= 300) {
      final message = body['error']?.toString() ?? 'Erreur serveur ($status)';
      throw Exception(message);
    }

    return body;
  }

  Future<AuthResult> login({required String email, required String password}) async {
    try {
      print('Attempting to login to: $baseUrl/auth/login');
      final uri = Uri.parse('$baseUrl/auth/login');
      print('Request URL: $uri');
      
      final response = await _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(<String, dynamic>{
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 30));
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final body = await _handleJsonResponse(response);
        final token = body['token']?.toString();
        if (token == null || token.isEmpty) {
          throw Exception('Token manquant dans la reponse');
        }
        final user = body['user'] as Map<String, dynamic>? ?? const <String, dynamic>{};
        final role = (user['role'] ?? 'athlete').toString();
        return AuthResult(token: token, role: role);
      } else {
        throw Exception('Échec de la connexion: ${response.statusCode}');
      }
    } catch (e) {
      print('Login error: $e');
      if (e is http.ClientException) {
        throw Exception('Erreur de connexion au serveur: ${e.message}');
      } else if (e is TimeoutException) {
        throw Exception('La connexion a expiré. Veuillez réessayer.');
      }
      rethrow;
    }
  }

  Future<AuthResult> register({required String email, required String password}) async {
    final uri = Uri.parse('$baseUrl/auth/register');
    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{
        'email': email,
        'password': password,
      }),
    );
    final body = await _handleJsonResponse(response);
    final token = body['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception('Token manquant dans la reponse');
    }
    final user = body['user'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final role = (user['role'] ?? 'athlete').toString();
    return AuthResult(token: token, role: role);
  }

  Future<Map<String, dynamic>> getProfile({required String token}) async {
    final uri = Uri.parse('$baseUrl/profile');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    final body = await _handleJsonResponse(response);
    return body;
  }

  Future<void> updateProfile({
    required String token,
    required String firstName,
    required String level,
    required String mainGoal,
    required int sessionsPerWeek,
    required int sessionDurationMinutes,
    required List<String> equipment,
  }) async {
    final uri = Uri.parse('$baseUrl/profile');
    final response = await _client.put(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'first_name': firstName,
        'level': level,
        'main_goal': mainGoal,
        'sessions_per_week': sessionsPerWeek,
        'session_duration_minutes': sessionDurationMinutes,
        'equipment': equipment,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<void> createSession({
    required String token,
    required String customTitle,
    required int durationMinutes,
    required int calories,
    required int postureScore,
    required int reps,
    String source = 'mobile',
  }) async {
    final uri = Uri.parse('$baseUrl/sessions');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'custom_title': customTitle,
        'duration_minutes': durationMinutes,
        'calories': calories,
        'posture_score': postureScore,
        'reps': reps,
        'source': source,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> getProgramWeek({required String token}) async {
    final uri = Uri.parse('$baseUrl/program/week');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }

    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }

    if (decoded is! List) {
      throw Exception('Format de programme invalide');
    }

    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> adminCreateUser({
    required String token,
    required String email,
    required String password,
    String role = 'athlete',
  }) async {
    final uri = Uri.parse('$baseUrl/admin/users');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'email': email,
        'password': password,
        'role': role,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> getCoachAthletes({required String token}) async {
    final uri = Uri.parse('$baseUrl/coach/athletes');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de liste athletes invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getCoachAthleteProfile({
    required String token,
    required int athleteId,
  }) async {
    final uri = Uri.parse('$baseUrl/coach/athlete/$athleteId/profile');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    return _handleJsonResponse(response);
  }

  Future<Map<String, dynamic>> getCoachAthleteStats({
    required String token,
    required int athleteId,
  }) async {
    final uri = Uri.parse('$baseUrl/coach/athlete/$athleteId/sessions/stats');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    return _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> getCoachAthleteSessions({
    required String token,
    required int athleteId,
  }) async {
    final uri = Uri.parse('$baseUrl/coach/athlete/$athleteId/sessions');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de liste de seances invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> adminGetExercises({
    required String token,
    String? search,
    String? focus,
  }) async {
    final query = <String, String>{};
    if (search != null && search.isNotEmpty) {
      query['search'] = search;
    }
    if (focus != null && focus.isNotEmpty) {
      query['focus'] = focus;
    }

    final uri = Uri.parse('$baseUrl/admin/exercises').replace(
      queryParameters: query.isEmpty ? null : query,
    );
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de liste dexercices invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> adminCreateExercise({
    required String token,
    required String name,
    String? defaultSets,
    String? focus,
    String? equipmentNeeded,
    String? videoUrl,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/exercises');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'name': name,
        'default_sets': defaultSets,
        'focus': focus,
        'equipment_needed': equipmentNeeded,
        'video_url': videoUrl,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> adminGetWorkouts({
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/workouts');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de liste de workouts invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> adminCreateWorkout({
    required String token,
    required String title,
    String? intensity,
    int? defaultDuration,
    int? estimatedCalories,
    String? goalTag,
    List<Map<String, dynamic>> exercises = const <Map<String, dynamic>>[],
  }) async {
    final uri = Uri.parse('$baseUrl/admin/workouts');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'title': title,
        'intensity': intensity,
        'default_duration': defaultDuration,
        'estimated_calories': estimatedCalories,
        'goal_tag': goalTag,
        'exercises': exercises,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<void> adminAssignProgram({
    required String token,
    required int userId,
    required List<Map<String, dynamic>> days,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/program/assign');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'user_id': userId,
        'days': days,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> adminGetUsers({
    required String token,
    String? role,
    String? search,
  }) async {
    final query = <String, String>{};
    if (role != null && role.isNotEmpty) {
      query['role'] = role;
    }
    if (search != null && search.isNotEmpty) {
      query['search'] = search;
    }

    final uri = Uri.parse('$baseUrl/admin/users').replace(
      queryParameters: query.isEmpty ? null : query,
    );
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de liste dutilisateurs invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> adminUpdateUserRole({
    required String token,
    required int userId,
    required String role,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/users/role');
    final response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, dynamic>{
        'user_id': userId,
        'role': role,
      }),
    );
    await _handleJsonResponse(response);
  }

  Future<Map<String, dynamic>> adminGetStatsSummary({
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl/api/admin/stats/summary');
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    return _handleJsonResponse(response);
  }

  Future<List<Map<String, dynamic>>> adminGetStatsActivity({
    required String token,
    int days = 7,
  }) async {
    final uri = Uri.parse('$baseUrl/api/admin/stats/activity').replace(
      queryParameters: <String, String>{'days': days.toString()},
    );
    final response = await _client.get(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final status = response.statusCode;
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Reponse invalide du serveur ($status)');
    }
    if (status < 200 || status >= 300) {
      if (decoded is Map<String, dynamic> && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      throw Exception('Erreur serveur ($status)');
    }
    if (decoded is! List) {
      throw Exception('Format de statistiques dactivite invalide');
    }
    return decoded
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}

final ApiClient apiClient = ApiClient();
