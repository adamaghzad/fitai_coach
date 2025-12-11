import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/workout_summary_screen.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class LiveCoachScreen extends StatefulWidget {
  const LiveCoachScreen({super.key});

  static const String routeName = '/live-coach';

  @override
  State<LiveCoachScreen> createState() => _LiveCoachScreenState();
}

class _LiveCoachScreenState extends State<LiveCoachScreen> {
  Timer? _timer;
  int _elapsedSeconds = 0;
  int _exerciseElapsedSeconds = 0;
  WorkoutPlanDay? _plan;
  List<ExerciseDefinition> _exercises = const <ExerciseDefinition>[];
  int _currentExerciseIndex = 0;
  static const int _exerciseTargetSeconds = 40;
  static const String _defaultTutorialUrl =
      'https://youtu.be/my0tLDaWyDU?si=CF-Xn12BJ5_MyFSj';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsedSeconds++;
        if (_exercises.isNotEmpty) {
          _exerciseElapsedSeconds++;
          if (_exerciseElapsedSeconds >= _exerciseTargetSeconds) {
            _goToNextExercise(auto: true);
          }
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_plan != null) return;
    final route = ModalRoute.of(context);
    _plan = route != null ? route.settings.arguments as WorkoutPlanDay? : null;
    _exercises = _plan?.exercises ?? const <ExerciseDefinition>[];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formattedElapsed() {
    final minutes = _elapsedSeconds ~/ 60;
    final seconds = _elapsedSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  void _goToNextExercise({bool auto = false}) {
    if (_exercises.isEmpty) {
      return;
    }
    if (_currentExerciseIndex < _exercises.length - 1) {
      setState(() {
        _currentExerciseIndex++;
        _exerciseElapsedSeconds = 0;
      });
    } else {
      _finishWorkout();
    }
  }

  Future<void> _finishWorkout() async {
    final appState = context.read<AppState>();
    final plan = _plan;
    final rawMinutes = (_elapsedSeconds / 60).ceil();
    final durationMinutes = rawMinutes > 0
        ? rawMinutes
        : (plan?.durationMinutes ?? appState.profile.sessionDurationMinutes);

    final workoutTitle = plan != null && plan.title != null
        ? '${plan.title} - $durationMinutes min'
        : 'Full Body - ${durationMinutes} min';

    final calories = plan?.estimatedCalories ??
        appState.estimateCaloriesForSession(
          durationMinutes: durationMinutes,
          intensity: plan?.intensity,
        );
    const postureScore = 84;
    const reps = 124;

    final token = appState.authToken;
    if (token != null) {
      try {
        await apiClient.createSession(
          token: token,
          customTitle: workoutTitle,
          durationMinutes: durationMinutes,
          calories: calories,
          postureScore: postureScore,
          reps: reps,
          source: 'program',
        );
      } catch (_) {
        // En cas d'erreur backend, on continue en local
      }
    }

    appState.completeSession(
      workoutTitle: workoutTitle,
      durationMinutes: durationMinutes,
      calories: calories,
      postureScore: postureScore,
      reps: reps,
    );

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      WorkoutSummaryScreen.routeName,
    );
  }

  String _normalizeVideoUrl(String urlStr) {
    var value = urlStr.trim();
    if (value.isEmpty) return value;

    // If scheme is missing, handle host-only or backend-relative paths.
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      if (value.startsWith('/')) {
        // Relative to API host (remove the /api suffix from baseUrl)
        final base = Uri.parse(ApiClient.baseUrl);
        final origin = Uri(
          scheme: base.scheme,
          host: base.host,
          port: base.hasPort ? base.port : null,
        );
        return origin.resolve(value).toString();
      }
      return 'https://$value';
    }

    return value;
  }

  Future<void> _openVideo(String urlStr) async {
    final normalized = _normalizeVideoUrl(urlStr);
    if (normalized.isEmpty) return;
    final url = Uri.parse(normalized);
    try {
      final ok = await launchUrl(url, mode: LaunchMode.inAppWebView);
      if (!ok) {
        // Best-effort fallback
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // Ignore launch errors for now
    }
  }

  String? _youtubeThumbnailUrl(String? videoUrl) {
    if (videoUrl == null) return null;
    final youtubeVideoId = videoUrl.split('/').last;
    return 'https://img.youtube.com/vi/$youtubeVideoId/hqdefault.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = _plan;
    final exercises = _exercises;
    final hasExercises = exercises.isNotEmpty;
    final currentExercise =
        hasExercises ? exercises[_currentExerciseIndex] : null;

    final currentExerciseName =
        currentExercise?.name ?? 'Exercice';
    final seriesLabel = currentExercise?.sets ?? 'Serie 1 sur 3 · 12 reps';
    final String? rawVideoUrl = currentExercise?.videoUrl;
    final String effectiveVideoUrl =
        (rawVideoUrl != null && rawVideoUrl.isNotEmpty)
            ? rawVideoUrl
            : _defaultTutorialUrl;
    final String? thumbUrl = _youtubeThumbnailUrl(effectiveVideoUrl);
    final bool isLastExercise =
        !hasExercises || _currentExerciseIndex == exercises.length - 1;
    final String primaryButtonLabel = hasExercises
        ? (isLastExercise ? 'Finir la seance' : 'Exercice suivant')
        : 'Finir';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentExerciseName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        seriesLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: Colors.white.withOpacity(0.08),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formattedElapsed(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF020617),
                            Color(0xFF0B1120),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 220,
                          height: 360,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            color: Colors.black,
                            border: Border.all(
                              color: Colors.white24,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(32),
                            child: GestureDetector(
                              onTap: () => _openVideo(effectiveVideoUrl),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: thumbUrl != null
                                        ? Image.network(
                                            thumbUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) {
                                              return Container(
                                                decoration: BoxDecoration(
                                                  gradient: RadialGradient(
                                                    colors: [
                                                      theme.colorScheme.primary
                                                          .withOpacity(0.25),
                                                      Colors.black,
                                                    ],
                                                    radius: 0.85,
                                                  ),
                                                ),
                                              );
                                            },
                                          )
                                        : Container(
                                            decoration: BoxDecoration(
                                              gradient: RadialGradient(
                                                colors: [
                                                  theme.colorScheme.primary
                                                      .withOpacity(0.25),
                                                  Colors.black,
                                                ],
                                                radius: 0.85,
                                              ),
                                            ),
                                          ),
                                  ),
                                  Center(
                                    child: Icon(
                                      Icons.play_circle_outline,
                                      size: 80,
                                      color:
                                          Colors.white.withOpacity(0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF020617),
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    _MetricTile(
                      label: 'Reps',
                      value: '8',
                    ),
                    const SizedBox(width: 12),
                    _MetricTile(
                      label: 'Intensite',
                      value: '70%',
                    ),
                    const SizedBox(width: 12),
                    _MetricTile(
                      label: 'Qualite',
                      value: '82/100',
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        if (hasExercises && !isLastExercise) {
                          _goToNextExercise(auto: false);
                        } else {
                          _finishWorkout();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                      ),
                      child: Text(primaryButtonLabel),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _youtubeThumbnailUrl(String? videoUrl) {
  if (videoUrl == null || videoUrl.isEmpty) {
    return null;
  }

  Uri? uri;
  try {
    uri = Uri.parse(videoUrl);
  } catch (_) {
    return null;
  }

  final host = uri.host.toLowerCase();
  String? id;

  if (host.contains('youtu.be')) {
    if (uri.pathSegments.isNotEmpty) {
      id = uri.pathSegments.first;
    }
  } else if (host.contains('youtube.com')) {
    if (uri.pathSegments.contains('watch')) {
      id = uri.queryParameters['v'];
    } else if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'embed') {
      if (uri.pathSegments.length >= 2) {
        id = uri.pathSegments[1];
      }
    }
  }

  if (id == null || id.isEmpty) {
    return null;
  }

  return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
