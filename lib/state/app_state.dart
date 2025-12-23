import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  final String firstName;
  final String level;
  final String mainGoal;
  final int sessionsPerWeek;
  final int sessionDurationMinutes;
  final List<String> equipment;

  const UserProfile({
    required this.firstName,
    required this.level,
    required this.mainGoal,
    required this.sessionsPerWeek,
    required this.sessionDurationMinutes,
    required this.equipment,
  });

  UserProfile copyWith({
    String? firstName,
    String? level,
    String? mainGoal,
    int? sessionsPerWeek,
    int? sessionDurationMinutes,
    List<String>? equipment,
  }) {
    return UserProfile(
      firstName: firstName ?? this.firstName,
      level: level ?? this.level,
      mainGoal: mainGoal ?? this.mainGoal,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      sessionDurationMinutes:
          sessionDurationMinutes ?? this.sessionDurationMinutes,
      equipment: equipment ?? this.equipment,
    );
  }
}

class WorkoutSession {
  final String id;
  final String title;
  final DateTime date;
  final int durationMinutes;
  final int calories;
  final int postureScore;
  final int reps;

  const WorkoutSession({
    required this.id,
    required this.title,
    required this.date,
    required this.durationMinutes,
    required this.calories,
    required this.postureScore,
    required this.reps,
  });
}

class ExerciseDefinition {
  final String name;
  final String sets;
  final String focus;
  final String? videoUrl;

  const ExerciseDefinition({
    required this.name,
    required this.sets,
    required this.focus,
    this.videoUrl,
  });
}

class WorkoutPlanDay {
  final int weekday; // 1 = lundi, 7 = dimanche
  final String dayLabel;
  final bool isRest;
  final String? title;
  final int? durationMinutes;
  final String? intensity;
  final int? estimatedCalories;
  final List<ExerciseDefinition> exercises;

  const WorkoutPlanDay({
    required this.weekday,
    required this.dayLabel,
    required this.isRest,
    this.title,
    this.durationMinutes,
    this.intensity,
    this.estimatedCalories,
    this.exercises = const <ExerciseDefinition>[],
  });
}

class AppState extends ChangeNotifier {
  AppState() {
    _loadAuthData();
  }

  UserProfile _profile = const UserProfile(
    firstName: 'Alex',
    level: 'Intermediaire',
    mainGoal: 'Remise en forme',
    sessionsPerWeek: 4,
    sessionDurationMinutes: 30,
    equipment: <String>['Poids du corps', 'Halteres'],
  );

  UserProfile get profile => _profile;

  String? _authToken;
  String? get authToken => _authToken;

  String _userRole = 'athlete';
  String get userRole => _userRole;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  Future<void> _loadAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString('auth_token');
      _userRole = prefs.getString('user_role') ?? 'athlete';
    } catch (e) {
      debugPrint('Error loading auth data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setAuthToken(String token) async {
    _authToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    notifyListeners();
  }

  Future<void> setUserRole(String role) async {
    _userRole = role;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', role);
    notifyListeners();
  }

  Future<void> clearAuthToken() async {
    _authToken = null;
    _userRole = 'athlete';
    _weeklyPlan.clear();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_role');
    
    notifyListeners();
  }

  final List<WorkoutPlanDay> _weeklyPlan = <WorkoutPlanDay>[];

  List<WorkoutPlanDay> get weeklyPlan => List.unmodifiable(_weeklyPlan);

  bool get hasProgram => _weeklyPlan.isNotEmpty;

  void setWeeklyPlan(List<WorkoutPlanDay> days) {
    _weeklyPlan
      ..clear()
      ..addAll(days);
    notifyListeners();
  }

  void updateProfile({
    String? firstName,
    String? level,
    String? mainGoal,
    int? sessionsPerWeek,
    int? sessionDurationMinutes,
    List<String>? equipment,
  }) {
    _profile = _profile.copyWith(
      firstName: firstName,
      level: level,
      mainGoal: mainGoal,
      sessionsPerWeek: sessionsPerWeek,
      sessionDurationMinutes: sessionDurationMinutes,
      equipment: equipment,
    );
    notifyListeners();
  }

  final List<WorkoutSession> _history = <WorkoutSession>[];

  List<WorkoutSession> get history => List.unmodifiable(_history);

  WorkoutSession? _lastSession;

  WorkoutSession? get lastSession => _lastSession;

  void completeSession({
    required String workoutTitle,
    required int durationMinutes,
    required int calories,
    required int postureScore,
    required int reps,
  }) {
    final now = DateTime.now();
    final session = WorkoutSession(
      id: now.microsecondsSinceEpoch.toString(),
      title: workoutTitle,
      date: now,
      durationMinutes: durationMinutes,
      calories: calories,
      postureScore: postureScore,
      reps: reps,
    );
    _lastSession = session;
    _history.add(session);
    notifyListeners();
  }

  int get totalSessions => _history.length;

  int get totalCaloriesAllTime {
    return _history.fold<int>(0, (sum, s) => sum + s.calories);
  }

  int get totalMinutesAllTime {
    return _history.fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }

  DateTime _startOfCurrentWeek() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekday = today.weekday; // 1 = Monday
    return today.subtract(Duration(days: weekday - 1));
  }

  List<WorkoutSession> get thisWeekSessions {
    final start = _startOfCurrentWeek();
    final end = start.add(const Duration(days: 7));
    return _history
        .where(
          (s) => !s.date.isBefore(start) && s.date.isBefore(end),
        )
        .toList();
  }

  int get completedSessionsThisWeek => thisWeekSessions.length;

  int get totalMinutesThisWeek {
    return thisWeekSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }

  int get totalCaloriesThisWeek {
    return thisWeekSessions.fold<int>(0, (sum, s) => sum + s.calories);
  }

  int get weeklyTargetSessions => _profile.sessionsPerWeek;

  int get weeklyCompletionPercent {
    if (weeklyTargetSessions <= 0) {
      return 0;
    }
    final ratio = completedSessionsThisWeek / weeklyTargetSessions;
    final percent = (ratio * 100).round();
    if (percent < 0) {
      return 0;
    }
    if (percent > 100) {
      return 100;
    }
    return percent;
  }

  Map<int, int> get sessionsPerWeekdayThisWeek {
    final map = <int, int>{};
    for (var i = 1; i <= 7; i++) {
      map[i] = 0;
    }
    for (final session in thisWeekSessions) {
      final weekday = session.date.weekday;
      map[weekday] = (map[weekday] ?? 0) + 1;
    }
    return map;
  }

  int estimateCaloriesForSession({
    required int durationMinutes,
    String? intensity,
  }) {
    if (durationMinutes <= 0) {
      return 0;
    }
    final level = (intensity ?? 'Moderee').toLowerCase();
    int factor;
    if (level.contains('elevee')) {
      factor = 10;
    } else if (level.contains('legere')) {
      factor = 6;
    } else {
      factor = 8;
    }

    final goal = _profile.mainGoal.toLowerCase();
    if (goal.contains('perte') || goal.contains('poids') || goal.contains('seche')) {
      factor += 1;
    }

    return durationMinutes * factor;
  }

  WorkoutPlanDay? get todayPlan {
    if (_weeklyPlan.isEmpty) {
      return null;
    }
    final todayWeekday = DateTime.now().weekday;
    final byWeekday = _weeklyPlan
        .where((day) => day.weekday == todayWeekday && !day.isRest)
        .toList();
    if (byWeekday.isNotEmpty) {
      return byWeekday.first;
    }
    final nonRest = _weeklyPlan.where((day) => !day.isRest).toList();
    if (nonRest.isNotEmpty) {
      return nonRest.first;
    }
    return _weeklyPlan.first;
  }

  WorkoutPlanDay? get nextPlannedDay {
    if (_weeklyPlan.isEmpty) {
      return null;
    }
    final todayWeekday = DateTime.now().weekday;
    final nonRest = _weeklyPlan.where((d) => !d.isRest).toList();
    if (nonRest.isEmpty) {
      return _weeklyPlan.first;
    }
    nonRest.sort((a, b) => a.weekday.compareTo(b.weekday));
    for (final day in nonRest) {
      if (day.weekday > todayWeekday) {
        return day;
      }
    }
    return nonRest.first;
  }

  String statusForDay(WorkoutPlanDay day) {
    if (day.isRest) {
      return 'Repos';
    }
    final sessions = thisWeekSessions;
    final hasSession = sessions.any(
      (s) => s.date.weekday == day.weekday && s.title == (day.title ?? ''),
    );
    return hasSession ? 'Termine' : 'Planifie';
  }

  List<WorkoutPlanDay> get recommendedWorkouts {
    final nonRest = _weeklyPlan.where((d) => !d.isRest).toList();
    if (nonRest.length >= 4) {
      return nonRest.sublist(0, 4);
    }
    return nonRest;
  }
}
