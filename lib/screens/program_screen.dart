import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/session_detail_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class ProgramScreen extends StatelessWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final plan = appState.weeklyPlan;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Programme actuel',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Plan personnalise sur 4 semaines, ajuste automatiquement par FitAI.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.auto_mode_rounded),
              label: const Text('Ajuster automatiquement'),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: plan.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 40,
                          color: Colors.white54,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Aucun programme attribue pour le moment',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ton coach ou admin doit encore te creer un programme.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemBuilder: (context, index) {
                      final day = plan[index];
                      final status = appState.statusForDay(day);
                      return _DaySessionTile(
                        day: day,
                        status: status,
                        onTap: day.isRest
                            ? null
                            : () {
                                Navigator.of(context).pushNamed(
                                  SessionDetailScreen.routeName,
                                  arguments: day,
                                );
                              },
                      );
                    },
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemCount: plan.length,
                  ),
          ),
        ],
      ),
    );
  }
}

class _DaySessionTile extends StatelessWidget {
  final WorkoutPlanDay day;
  final String status;
  final VoidCallback? onTap;

  const _DaySessionTile({
    required this.day,
    required this.status,
    this.onTap,
  });

  Color _statusColor(String status) {
    switch (status) {
      case 'Termine':
        return const Color(0xFF22C55E);
      case 'Repos':
        return Colors.blueGrey;
      default:
        return const Color(0xFFFACC15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRest = day.isRest;
    final sessionTitle = !isRest
        ? '${day.title ?? 'Seance'} - ${day.durationMinutes ?? 30} min'
        : 'Jour de repos';
    final hasVideo = day.exercises.any(
      (e) => e.videoUrl != null && e.videoUrl!.isNotEmpty,
    );

    return InkWell(
      onTap: isRest ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withOpacity(0.03),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  day.dayLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sessionTitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                if (!isRest && hasVideo) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.play_circle_outline,
                        size: 16,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Videos dispo',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: _statusColor(status).withOpacity(0.16),
              ),
              child: Text(
                status,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: _statusColor(status),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
