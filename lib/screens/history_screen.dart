import 'package:flutter/material.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                isScrollable: true,
                labelColor: theme.colorScheme.primary,
                unselectedLabelColor: Colors.white60,
                indicatorColor: theme.colorScheme.primary,
                tabs: const [
                  Tab(text: 'Historique'),
                  Tab(text: 'Statistiques'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _HistoryList(),
                _StatsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final sessions = appState.history.reversed.toList();

    if (sessions.isEmpty) {
      return Center(
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Text(
            'Aucune seance enregistree pour le moment.\nTermine une seance avec FitAI pour voir ton historique ici.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final items = sessions.map((session) {
      final dateString =
          '${session.date.year.toString().padLeft(4, '0')}-${session.date.month.toString().padLeft(2, '0')}-${session.date.day.toString().padLeft(2, '0')}';
      return _HistoryItemData(
        title: session.title,
        date: dateString,
        duration: '${session.durationMinutes} min',
        calories: session.calories,
        postureScore: session.postureScore,
      );
    }).toList();

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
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
                    item.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.date} • ${item.duration}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 16,
                        color: Colors.orangeAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${item.calories} kcal',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${item.postureScore}/100',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Posture',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemCount: items.length,
    );
  }
}

class _StatsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    final totalMinutes = appState.totalMinutesAllTime;
    final totalCalories = appState.totalCaloriesAllTime;
    final totalSessions = appState.totalSessions;

    final hours = totalMinutes ~/ 60;
    final remainingMinutes = totalMinutes % 60;
    final totalTimeLabel = hours > 0
        ? '${hours}h${remainingMinutes.toString().padLeft(2, '0')}'
        : '$remainingMinutes min';

    final weekdayCounts = appState.sessionsPerWeekdayThisWeek;
    final maxCount =
        weekdayCounts.values.fold<int>(0, (max, c) => c > max ? c : max);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vue densemble',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          _StatRow(label: 'Temps total', value: totalTimeLabel),
          const SizedBox(height: 8),
          _StatRow(label: 'Calories brulees', value: '$totalCalories kcal'),
          const SizedBox(height: 8),
          _StatRow(label: 'Seances completes', value: '$totalSessions'),
          const SizedBox(height: 24),
          Text(
            'Regularite hebdomadaire',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: 7,
              itemBuilder: (context, index) {
                const labels = [
                  'Lundi',
                  'Mardi',
                  'Mercredi',
                  'Jeudi',
                  'Vendredi',
                  'Samedi',
                  'Dimanche',
                ];
                final weekday = index + 1;
                final count = weekdayCounts[weekday] ?? 0;
                final value = maxCount > 0 ? count / maxCount : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        child: Text(
                          labels[index],
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: value,
                            backgroundColor: Colors.white12,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary,
                            ),
                            minHeight: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white70,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HistoryItemData {
  final String title;
  final String date;
  final String duration;
  final int calories;
  final int postureScore;

  const _HistoryItemData({
    required this.title,
    required this.date,
    required this.duration,
    required this.calories,
    required this.postureScore,
  });
}
