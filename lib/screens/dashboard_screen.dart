import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/live_coach_screen.dart';
import 'package:fitai_coach/screens/session_detail_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final profile = appState.profile;
    final firstName = profile.firstName;
    final todayPlan = appState.todayPlan;
    final hasProgram = todayPlan != null;
    final todayDurationMinutes = hasProgram
        ? (todayPlan!.durationMinutes ?? profile.sessionDurationMinutes)
        : 0;
    final todayTitle = hasProgram
        ? (todayPlan!.title ?? 'Seance personnalisee')
        : 'Aucun programme';
    final todayEstimatedCalories = hasProgram
        ? (todayPlan!.estimatedCalories ??
            appState.estimateCaloriesForSession(
              durationMinutes: todayDurationMinutes,
              intensity: todayPlan!.intensity,
            ))
        : 0;
    final completionPercent = appState.weeklyCompletionPercent;
    final recommended = appState.recommendedWorkouts;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour $firstName',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pret pour ta seance daujourdhui ?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),
            _TodaySessionCard(
              onStart: hasProgram
                  ? () {
                      Navigator.of(context).pushNamed(
                        LiveCoachScreen.routeName,
                        arguments: todayPlan!,
                      );
                    }
                  : null,
              completionPercent: completionPercent,
              durationMinutes: todayDurationMinutes,
              sessionTitle: '$todayTitle - $todayDurationMinutes min',
              estimatedCalories: todayEstimatedCalories,
            ),
            const SizedBox(height: 24),
            Text(
              'Ta progression',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _ProgressSection(),
            const SizedBox(height: 24),
            Text(
              'Recommande pour toi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  final day = recommended[index];
                  return _WorkoutCard(
                    day: day,
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        SessionDetailScreen.routeName,
                        arguments: day,
                      );
                    },
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemCount: recommended.length,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodaySessionCard extends StatelessWidget {
  final VoidCallback? onStart;

  final int completionPercent;
  final int durationMinutes;
  final String sessionTitle;
  final int estimatedCalories;

  const _TodaySessionCard({
    required this.onStart,
    required this.completionPercent,
    required this.durationMinutes,
    required this.sessionTitle,
    required this.estimatedCalories,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0F172A),
            Color(0xFF020617),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seance du jour',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  sessionTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 18,
                      color: Colors.white60,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$durationMinutes min',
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
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onStart,
                  child: const Text('Commencer maintenant'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            height: 80,
            width: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colorScheme.primary,
                width: 4,
              ),
            ),
            child: Center(
              child: Text(
                '$completionPercent%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final minutes = appState.totalMinutesThisWeek;
    final calories = appState.totalCaloriesThisWeek;
    final sessionsDone = appState.completedSessionsThisWeek;
    final targetSessions = appState.weeklyTargetSessions;
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    final timeLabel = hours > 0
        ? '${hours}h${remainingMinutes.toString().padLeft(2, '0')}'
        : '$remainingMinutes min';
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Temps cette semaine',
            value: timeLabel,
            icon: Icons.schedule,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'Calories brulees',
            value: '$calories kcal',
            icon: Icons.local_fire_department_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'Seances',
            value: '$sessionsDone/$targetSessions',
            icon: Icons.check_circle_outline,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final WorkoutPlanDay day;
  final VoidCallback onTap;

  const _WorkoutCard({
    required this.day,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = day.title ?? 'Seance';
    final durationLabel =
        day.durationMinutes != null ? '${day.durationMinutes} min' : 'Libre';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              Color(0xFF0B1120),
              Color(0xFF111827),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.primary.withOpacity(0.15),
                  ),
                  child: Icon(
                    Icons.fitness_center,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white.withOpacity(0.06),
                  ),
                  child: Text(
                    'Intermediaire',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Colors.white60,
                ),
                const SizedBox(width: 4),
                Text(
                  durationLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
