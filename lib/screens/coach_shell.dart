import 'package:flutter/material.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:fitai_coach/screens/auth_screen.dart';
import 'package:provider/provider.dart';

class CoachShell extends StatefulWidget {
  const CoachShell({super.key});

  static const String routeName = '/coach';

  @override
  State<CoachShell> createState() => _CoachShellState();
}

class _CoachShellState extends State<CoachShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tabs = <Widget>[
      const _CoachAthletesScreen(),
      const _CoachProfileScreen(),
    ];

    final titles = <String>['Athletes', 'Profil coach'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        backgroundColor: Colors.transparent,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: theme.colorScheme.primary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.group_outlined),
            label: 'Athletes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _CoachAthletesScreen extends StatefulWidget {
  const _CoachAthletesScreen();

  @override
  State<_CoachAthletesScreen> createState() => _CoachAthletesScreenState();
}

class _CoachAthletesScreenState extends State<_CoachAthletesScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    final token = context.read<AppState>().authToken;
    if (token == null) {
      _future = Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
    } else {
      _future = apiClient.getCoachAthletes(token: token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              snapshot.error.toString(),
              style: const TextStyle(color: Colors.redAccent),
            ),
          );
        }
        final athletes = snapshot.data ?? <Map<String, dynamic>>[];
        if (athletes.isEmpty) {
          return const Center(
            child: Text('Aucun athlete trouve pour le moment.'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemBuilder: (context, index) {
            final a = athletes[index];
            final id = a['id'] as int? ?? 0;
            final email = (a['email'] ?? '').toString();
            final totalSessions = (a['total_sessions'] as num?)?.toInt() ?? 0;
            final totalMinutes = (a['total_minutes'] as num?)?.toInt() ?? 0;
            final totalCalories = (a['total_calories'] as num?)?.toInt() ?? 0;
            final lastSession = (a['last_session_at'] ?? '')?.toString();

            return ListTile(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<Widget>(
                    builder: (_) => CoachAthleteDetailScreen(
                      athleteId: id,
                      athleteEmail: email,
                    ),
                  ),
                );
              },
              title: Text(email),
              subtitle: Text(
                'Seances: $totalSessions · ${totalMinutes}min · ${totalCalories}kcal',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                ),
              ),
              trailing: lastSession != null && lastSession.isNotEmpty
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Derniere seance',
                          style: TextStyle(fontSize: 11, color: Colors.white54),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lastSession,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    )
                  : null,
            );
          },
          separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
          itemCount: athletes.length,
        );
      },
    );
  }
}

class CoachAthleteDetailScreen extends StatefulWidget {
  final int athleteId;
  final String athleteEmail;

  const CoachAthleteDetailScreen({super.key, required this.athleteId, required this.athleteEmail});

  @override
  State<CoachAthleteDetailScreen> createState() => _CoachAthleteDetailScreenState();
}

class _CoachAthleteDetailScreenState extends State<CoachAthleteDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    final token = context.read<AppState>().authToken;
    if (token == null) {
      _future = Future<Map<String, dynamic>>.error('Token manquant');
    } else {
      _future = _loadAll(token);
    }
  }

  Future<Map<String, dynamic>> _loadAll(String token) async {
    final profile = await apiClient.getCoachAthleteProfile(
      token: token,
      athleteId: widget.athleteId,
    );
    final stats = await apiClient.getCoachAthleteStats(
      token: token,
      athleteId: widget.athleteId,
    );
    final sessions = await apiClient.getCoachAthleteSessions(
      token: token,
      athleteId: widget.athleteId,
    );
    return <String, dynamic>{
      'profile': profile,
      'stats': stats,
      'sessions': sessions,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Athlete ${widget.athleteEmail}'),
        backgroundColor: Colors.transparent,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                snapshot.error.toString(),
                style: const TextStyle(color: Colors.redAccent),
              ),
            );
          }
          final data = snapshot.data ?? <String, dynamic>{};
          final profile = data['profile'] as Map<String, dynamic>? ?? <String, dynamic>{};
          final stats = data['stats'] as Map<String, dynamic>? ?? <String, dynamic>{};
          final sessions = (data['sessions'] as List<dynamic>? ?? <dynamic>[])
              .cast<Map<String, dynamic>>();

          final firstName = (profile['first_name'] ?? '').toString();
          final level = (profile['level'] ?? '').toString();
          final mainGoal = (profile['main_goal'] ?? '').toString();

          final totalSessions = (stats['total_sessions'] as num?)?.toInt() ?? 0;
          final totalMinutes = (stats['total_minutes'] as num?)?.toInt() ?? 0;
          final totalCalories = (stats['total_calories'] as num?)?.toInt() ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstName.isNotEmpty ? firstName : widget.athleteEmail,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$level • $mainGoal',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _CoachStatCard(
                        label: 'Seances',
                        value: '$totalSessions',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _CoachStatCard(
                        label: 'Minutes',
                        value: '$totalMinutes',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _CoachStatCard(
                        label: 'Calories',
                        value: '$totalCalories',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Dernieres seances',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    final title = (s['custom_title'] ?? 'Seance').toString();
                    final duration = (s['duration_minutes'] as num?)?.toInt() ?? 0;
                    final calories = (s['calories'] as num?)?.toInt() ?? 0;
                    final performedAt = (s['performed_at'] ?? '').toString();
                    return ListTile(
                      title: Text(title),
                      subtitle: Text(
                        '${duration}min · ${calories}kcal',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      trailing: Text(
                        performedAt,
                        style: theme.textTheme.labelSmall,
                      ),
                    );
                  },
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
                  itemCount: sessions.length,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CoachStatCard extends StatelessWidget {
  final String label;
  final String value;

  const _CoachStatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white10),
      ),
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
          ),
        ],
      ),
    );
  }
}

class _CoachProfileScreen extends StatelessWidget {
  const _CoachProfileScreen();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final role = appState.userRole;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_outline, size: 64),
          const SizedBox(height: 12),
          Text(
            role == 'admin' ? 'Compte administrateur' : 'Compte coach',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              final appState = context.read<AppState>();
              appState.clearAuthToken();
              Navigator.of(context).pushNamedAndRemoveUntil(
                AuthScreen.routeName,
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout),
            label: const Text('Se deconnecter'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }
}
