import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/main_shell.dart';
import 'package:fitai_coach/screens/session_detail_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class WorkoutSummaryScreen extends StatelessWidget {
  const WorkoutSummaryScreen({super.key});

  static const String routeName = '/workout-summary';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final session = appState.lastSession;

    final title = session?.title ?? 'Seance terminee';
    final durationMinutes = session?.durationMinutes ?? 32;
    final calories = session?.calories ?? 245;
    final postureScore = session?.postureScore ?? 84;
    final reps = session?.reps ?? 124;

    final durationLabel = '$durationMinutes min';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resume de seance'),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              session != null
                  ? 'Bravo, tu viens de terminer ta seance du jour.'
                  : 'Aucune donnee precise pour cette seance, voici un exemple de resume.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: 'Temps total',
                    value: durationLabel,
                    icon: Icons.timer_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryStatCard(
                    label: 'Calories brulees',
                    value: '$calories kcal',
                    icon: Icons.local_fire_department_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: 'Score de posture',
                    value: '$postureScore/100',
                    icon: Icons.accessibility_new,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryStatCard(
                    label: 'Reps valides',
                    value: '$reps',
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Comment tu as ressenti la seance ?',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(5, (index) {
                return Icon(
                  Icons.star_rounded,
                  size: 32,
                  color: index < 4
                      ? const Color(0xFFFACC15)
                      : Colors.white24,
                );
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Laisse un commentaire (facultatif)',
              ),
            ),
            const Spacer(),
            SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          MainShell.routeName,
                          (route) => false,
                        );
                      },
                      child: const Text('Retour a laccueil'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        final nextDay = context.read<AppState>().nextPlannedDay;
                        if (nextDay == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Aucun prochain entrainement planifie.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).pushNamed(
                          SessionDetailScreen.routeName,
                          arguments: nextDay,
                        );
                      },
                      child: const Text('Prevoir la prochaine seance'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.primary.withOpacity(0.16),
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
