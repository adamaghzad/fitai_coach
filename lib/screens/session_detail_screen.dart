import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fitai_coach/screens/live_coach_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:provider/provider.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({super.key});

  static const String routeName = '/session-detail';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final route = ModalRoute.of(context);
    final plan =
        route != null ? route.settings.arguments as WorkoutPlanDay? : null;

    final appState = context.read<AppState>();

    final sessionTitleBase = plan?.title ?? 'Full Body';
    final sessionDuration =
        plan?.durationMinutes ?? appState.profile.sessionDurationMinutes;
    final intensity = plan?.intensity ?? 'Moderee';
    final estimatedCalories = plan?.estimatedCalories ??
        appState.estimateCaloriesForSession(
          durationMinutes: sessionDuration,
          intensity: intensity,
        );

    List<ExerciseDefinition> defaultExercisesForDay(int weekday) {
      switch (weekday) {
        case 1:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Squats',
              sets: '3 x 12 reps',
              focus: 'Jambes, fessiers',
            ),
            ExerciseDefinition(
              name: 'Pompes',
              sets: '3 x 10 reps',
              focus: 'Pectoraux, triceps',
            ),
            ExerciseDefinition(
              name: 'Planche',
              sets: '3 x 30 sec',
              focus: 'Core, gainage',
            ),
          ];
        case 2:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Pompes',
              sets: '4 x 8 reps',
              focus: 'Pectoraux, triceps',
            ),
            ExerciseDefinition(
              name: 'Rowing halteres',
              sets: '3 x 12 reps',
              focus: 'Dos, biceps',
            ),
          ];
        case 3:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Planche',
              sets: '4 x 30 sec',
              focus: 'Core',
            ),
            ExerciseDefinition(
              name: 'Mountain climbers',
              sets: '3 x 30 sec',
              focus: 'Cardio, core',
            ),
          ];
        case 4:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Fentes',
              sets: '3 x 10 reps / jambe',
              focus: 'Jambes, fessiers',
            ),
            ExerciseDefinition(
              name: 'Souleve de terre halteres',
              sets: '3 x 12 reps',
              focus: 'Ischios, bas du dos',
            ),
          ];
        case 5:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Burpees',
              sets: '3 x 10 reps',
              focus: 'Full body, cardio',
            ),
            ExerciseDefinition(
              name: 'Squat jump',
              sets: '3 x 12 reps',
              focus: 'Jambes, cardio',
            ),
          ];
        case 6:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Marche sur place',
              sets: '5 min',
              focus: 'Cardio leger',
            ),
            ExerciseDefinition(
              name: 'Etirements dynamiques',
              sets: '10 min',
              focus: 'Mobilite globale',
            ),
          ];
        default:
          return const <ExerciseDefinition>[
            ExerciseDefinition(
              name: 'Squats',
              sets: '3 x 12 reps',
              focus: 'Jambes, fessiers',
            ),
            ExerciseDefinition(
              name: 'Pompes',
              sets: '3 x 10 reps',
              focus: 'Pectoraux, triceps',
            ),
          ];
      }
    }

    final int weekday = plan?.weekday ?? DateTime.now().weekday;
    final List<ExerciseDefinition> exercises =
        plan != null && plan.exercises.isNotEmpty
            ? plan.exercises
            : defaultExercisesForDay(weekday);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seance du jour'),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$sessionTitleBase - $sessionDuration min',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.speed_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Intensite: $intensity',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.local_fire_department_outlined,
                      size: 18,
                      color: Colors.orangeAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '~$estimatedCalories kcal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          Expanded(
            child: ListView.separated(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemBuilder: (context, index) {
                final ex = exercises[index];
                final thumbUrl = _youtubeThumbnailUrl(ex.videoUrl);
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: Colors.white.withOpacity(0.03),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        height: 64,
                        child: thumbUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(
                                      thumbUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) {
                                        return Container(
                                          color: Colors.white10,
                                          child: const Icon(
                                            Icons.self_improvement,
                                            color: Colors.white70,
                                            size: 22,
                                          ),
                                        );
                                      },
                                    ),
                                    const Align(
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.play_circle_outline,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withOpacity(0.18),
                                ),
                                child: const Icon(
                                  Icons.self_improvement,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ex.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ex.sets,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ex.focus,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white60,
                              ),
                            ),
                            if (ex.videoUrl != null && ex.videoUrl!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: TextButton.icon(
                                  onPressed: () async {
                                    final raw = _normalizeVideoUrl(ex.videoUrl!);
                                    if (raw.isEmpty) return;
                                    final url = Uri.parse(raw);
                                    try {
                                      final ok = await launchUrl(url,
                                          mode: LaunchMode.inAppWebView);
                                      if (!ok) {
                                        await launchUrl(url,
                                            mode: LaunchMode.externalApplication);
                                      }
                                    } catch (_) {
                                      // Ignore launch errors for now
                                    }
                                  },
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    foregroundColor: theme.colorScheme.primary,
                                  ),
                                  icon: const Icon(Icons.play_circle_outline, size: 18),
                                  label: const Text('Voir la video'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemCount: exercises.length,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      LiveCoachScreen.routeName,
                      arguments: plan,
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Demarrer la seance'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _normalizeVideoUrl(String urlStr) {
  var value = urlStr.trim();
  if (value.isEmpty) return value;

  if (!value.startsWith('http://') && !value.startsWith('https://')) {
    if (value.startsWith('/')) {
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
    // https://youtu.be/VIDEO_ID
    if (uri.pathSegments.isNotEmpty) {
      id = uri.pathSegments.first;
    }
  } else if (host.contains('youtube.com')) {
    if (uri.pathSegments.contains('watch')) {
      // https://www.youtube.com/watch?v=VIDEO_ID
      id = uri.queryParameters['v'];
    } else if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'embed') {
      // https://www.youtube.com/embed/VIDEO_ID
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

// Exercises now use ExerciseDefinition from AppState.
