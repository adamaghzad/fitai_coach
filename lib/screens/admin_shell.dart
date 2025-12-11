import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:fitai_coach/screens/auth_screen.dart';
import 'package:provider/provider.dart';

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  return 0;
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  static const String routeName = '/admin';

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  void _logout() {
    final appState = context.read<AppState>();
    appState.clearAuthToken();
    Navigator.of(context).pushNamedAndRemoveUntil(
      AuthScreen.routeName,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tabs = <Widget>[
      const _AdminDashboardScreen(),
      const _AdminUsersScreen(),
      const _AdminExercisesScreen(),
      const _AdminWorkoutsScreen(),
      const _AdminProgramsScreen(),
    ];
    final titles = <String>[
      'Dashboard',
      'Utilisateurs',
      'Exercices',
      'Workouts',
      'Programmes',
    ];

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 86,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF020617),
                  Color(0xFF0F172A),
                ],
              ),
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary,
                          theme.colorScheme.secondary,
                        ],
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.bolt,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView(
                      children: [
                        _AdminNavItem(
                          icon: Icons.dashboard_outlined,
                          label: 'Dash',
                          selected: _currentIndex == 0,
                          onTap: () => _setIndex(0),
                        ),
                        _AdminNavItem(
                          icon: Icons.people_alt_outlined,
                          label: 'Users',
                          selected: _currentIndex == 1,
                          onTap: () => _setIndex(1),
                        ),
                        _AdminNavItem(
                          icon: Icons.fitness_center_outlined,
                          label: 'Exos',
                          selected: _currentIndex == 2,
                          onTap: () => _setIndex(2),
                        ),
                        _AdminNavItem(
                          icon: Icons.view_list_outlined,
                          label: 'Work',
                          selected: _currentIndex == 3,
                          onTap: () => _setIndex(3),
                        ),
                        _AdminNavItem(
                          icon: Icons.calendar_month_outlined,
                          label: 'Prog',
                          selected: _currentIndex == 4,
                          onTap: () => _setIndex(4),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, top: 8),
                    child: IconButton(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      color: Colors.white70,
                      tooltip: 'Se deconnecter',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF020617),
                    Color(0xFF020617),
                    Color(0xFF0B1220),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                titles[_currentIndex],
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Admin · FitAI Coach',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white.withOpacity(0.04),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.greenAccent.shade400,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Online',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    Expanded(
                      child: IndexedStack(
                        index: _currentIndex,
                        children: tabs,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _setIndex(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
  }
}

String? _youtubeThumbnailUrlForExercise(String? videoUrl) {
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

class _AdminNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AdminNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected ? Colors.white.withOpacity(0.10) : Colors.transparent,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? theme.colorScheme.primary : Colors.white70,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: (theme.textTheme.bodySmall ?? const TextStyle())
                    .copyWith(
                  color: selected ? theme.colorScheme.primary : Colors.white70,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;

  const _AdminStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.03),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white60,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardScreen extends StatefulWidget {
  const _AdminDashboardScreen();

  @override
  State<_AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<_AdminDashboardScreen> {
  Future<Map<String, dynamic>>? _summaryFuture;
  Future<List<Map<String, dynamic>>>? _activityFuture;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initFutures();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      _reload();
    });
  }

  void _initFutures() {
    final token = context.read<AppState>().authToken;
    if (token == null) {
      _summaryFuture = Future<Map<String, dynamic>>.error('Token manquant');
      _activityFuture = Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
    } else {
      _summaryFuture = apiClient.adminGetStatsSummary(token: token);
      _activityFuture = apiClient.adminGetStatsActivity(token: token, days: 7);
    }
  }

  Future<void> _reload() async {
    final token = context.read<AppState>().authToken;
    if (token == null) {
      setState(() {
        _summaryFuture = Future<Map<String, dynamic>>.error('Token manquant');
        _activityFuture = Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
      });
      return;
    }
    setState(() {
      _summaryFuture = apiClient.adminGetStatsSummary(token: token);
      _activityFuture = apiClient.adminGetStatsActivity(token: token, days: 7);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vue globale',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<Map<String, dynamic>>(
              future: _summaryFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text(
                    snapshot.error.toString(),
                    style: const TextStyle(color: Colors.redAccent),
                  );
                }
                final data = snapshot.data ?? <String, dynamic>{};
                final totalUsers = _asInt(data['total_users']);
                final roles = (data['roles'] as Map<String, dynamic>? ?? <String, dynamic>{});
                final sessions = (data['sessions'] as Map<String, dynamic>? ?? <String, dynamic>{});
                final last7 = (data['last_7_days'] as Map<String, dynamic>? ?? <String, dynamic>{});

                final athletes = _asInt(roles['athlete']);
                final coaches = _asInt(roles['coach']);
                final admins = _asInt(roles['admin']);

                final totalSessions = _asInt(sessions['total_sessions']);
                final totalMinutes = _asInt(sessions['total_minutes']);
                final totalCalories = _asInt(sessions['total_calories']);

                final lastSessions = _asInt(last7['sessions']);
                final lastMinutes = _asInt(last7['minutes']);
                final lastCalories = _asInt(last7['calories']);
                final activeAthletes = _asInt(last7['active_athletes']);

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _AdminStatCard(
                            title: 'Utilisateurs',
                            value: '$totalUsers',
                            subtitle: 'Athletes $athletes · Coachs $coaches · Admins $admins',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _AdminStatCard(
                            title: 'Total seances',
                            value: '$totalSessions',
                            subtitle: '${totalMinutes}min · ${totalCalories}kcal',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _AdminStatCard(
                            title: '7 derniers jours',
                            value: '$lastSessions',
                            subtitle: '${lastMinutes}min · ${lastCalories}kcal',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _AdminStatCard(
                            title: 'Athletes actifs (7j)',
                            value: '$activeAthletes',
                            subtitle: 'ayant fait ≥1 seance',
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Activite recente',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _activityFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text(
                    snapshot.error.toString(),
                    style: const TextStyle(color: Colors.redAccent),
                  );
                }
                final items = snapshot.data ?? <Map<String, dynamic>>[];
                if (items.isEmpty) {
                  return const Text('Aucune activite recente.');
                }
                final maxSessions = items
                    .map((e) => _asInt(e['sessions']))
                    .fold<int>(0, (prev, v) => v > prev ? v : prev);

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final row = items[index];
                    final day = (row['day'] ?? '').toString();
                    final sessions = _asInt(row['sessions']);
                    final minutes = _asInt(row['minutes']);
                    final calories = _asInt(row['calories']);
                    final ratio = maxSessions > 0 ? sessions / maxSessions : 0.0;

                    return Row(
                      children: [
                        SizedBox(
                          width: 80,
                          child: Text(
                            day,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white10,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: ratio.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF22C55E),
                                        Color(0xFF3B82F6),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 120,
                          child: Text(
                            '${sessions} seances\n${minutes}min · ${calories}kcal',
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemCount: items.length,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminUsersScreen extends StatefulWidget {
  const _AdminUsersScreen();

  @override
  State<_AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<_AdminUsersScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  final TextEditingController _searchController = TextEditingController();
  String _selectedRole = 'all';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _future = _loadUsers();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        _future = _loadUsers();
      });
    });
  }

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    final token = context.read<AppState>().authToken;
    if (token == null) {
      return <Map<String, dynamic>>[];
    }
    String? roleFilter;
    if (_selectedRole == 'athlete' || _selectedRole == 'coach' || _selectedRole == 'admin') {
      roleFilter = _selectedRole;
    }
    final search = _searchController.text.trim();
    return apiClient.adminGetUsers(
      token: token,
      role: roleFilter,
      search: search.isEmpty ? null : search,
    );
  }

  Future<void> _changeRole(int userId, String role) async {
    final token = context.read<AppState>().authToken;
    if (token == null) return;
    await apiClient.adminUpdateUserRole(token: token, userId: userId, role: role);
    setState(() {
      _future = _loadUsers();
    });
  }

  Future<void> _showCreateUserDialog() async {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'athlete';

    final token = context.read<AppState>().authToken;
    if (token == null) {
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Nouvel utilisateur'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Mot de passe'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'athlete', child: Text('Athlete')),
                        DropdownMenuItem(value: 'coach', child: Text('Coach')),
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setStateDialog(() {
                          selectedRole = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Creer'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final email = emailController.text.trim();
      final password = passwordController.text;
      if (email.isEmpty || password.isEmpty) {
        return;
      }
      await apiClient.adminCreateUser(
        token: token,
        email: email,
        password: password,
        role: selectedRole,
      );
      setState(() {
        _future = _loadUsers();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'Rechercher par email',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: _selectedRole == 'all',
                  onSelected: (v) {
                    if (!v) return;
                    setState(() {
                      _selectedRole = 'all';
                      _future = _loadUsers();
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Athletes'),
                  selected: _selectedRole == 'athlete',
                  onSelected: (v) {
                    if (!v) return;
                    setState(() {
                      _selectedRole = 'athlete';
                      _future = _loadUsers();
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Coachs'),
                  selected: _selectedRole == 'coach',
                  onSelected: (v) {
                    if (!v) return;
                    setState(() {
                      _selectedRole = 'coach';
                      _future = _loadUsers();
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Admins'),
                  selected: _selectedRole == 'admin',
                  onSelected: (v) {
                    if (!v) return;
                    setState(() {
                      _selectedRole = 'admin';
                      _future = _loadUsers();
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Utilisateurs',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _showCreateUserDialog,
                        icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                        label: const Text('Nouvel utilisateur'),
                      ),
                    ),
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Utilisateurs',
                    style: theme.textTheme.titleMedium,
                  ),
                  FilledButton.icon(
                    onPressed: _showCreateUserDialog,
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Nouvel utilisateur'),
                  ),
                ],
              );
            },
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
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
                final items = snapshot.data ?? <Map<String, dynamic>>[];
                if (items.isEmpty) {
                  return const Center(child: Text('Aucun utilisateur trouve.'));
                }
                return ListView.separated(
                  itemBuilder: (context, index) {
                    final u = items[index];
                    final id = _asInt(u['id']);
                    final email = (u['email'] ?? '').toString();
                    final role = (u['role'] ?? 'athlete').toString();
                    final totalSessions = _asInt(u['total_sessions']);
                    final totalMinutes = _asInt(u['total_minutes']);
                    final totalCalories = _asInt(u['total_calories']);

                    String roleLabel;
                    switch (role) {
                      case 'coach':
                        roleLabel = 'Coach';
                        break;
                      case 'admin':
                        roleLabel = 'Admin';
                        break;
                      default:
                        roleLabel = 'Athlete';
                    }

                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          email.isNotEmpty ? email.substring(0, 1).toUpperCase() : '?',
                        ),
                      ),
                      title: Text(email),
                      subtitle: Text(
                        'Role: $roleLabel · ${totalSessions} seances · ${totalMinutes}min · ${totalCalories}kcal',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                      ),
                      trailing: DropdownButton<String>(
                        value: role,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'athlete', child: Text('Athlete')),
                          DropdownMenuItem(value: 'coach', child: Text('Coach')),
                          DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        ],
                        onChanged: (value) {
                          if (value == null || value == role) return;
                          _changeRole(id, value);
                        },
                      ),
                    );
                  },
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
                  itemCount: items.length,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminExercisesScreen extends StatefulWidget {
  const _AdminExercisesScreen();

  @override
  State<_AdminExercisesScreen> createState() => _AdminExercisesScreenState();
}

class _AdminExercisesScreenState extends State<_AdminExercisesScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  final TextEditingController _searchController = TextEditingController();
  String? _selectedFocus;

  @override
  void initState() {
    super.initState();
    _reload();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _reload();
  }

  void _reload() {
    final token = context.read<AppState>().authToken;
    if (token == null) {
      _future = Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
    } else {
      final search = _searchController.text.trim();
      _future = apiClient.adminGetExercises(
        token: token,
        search: search.isEmpty ? null : search,
        focus: _selectedFocus,
      );
    }
  }

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final setsController = TextEditingController();
    final focusController = TextEditingController();
    final equipController = TextEditingController();
    final videoController = TextEditingController();

    final token = context.read<AppState>().authToken;
    if (token == null) {
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nouvel exercice'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: setsController,
                  decoration: const InputDecoration(labelText: 'Series par defaut'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: focusController,
                  decoration: const InputDecoration(labelText: 'Focus'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: equipController,
                  decoration: const InputDecoration(labelText: 'Materiel necessaire'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: videoController,
                  decoration: const InputDecoration(
                    labelText: 'URL video (YouTube, etc.)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Creer'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await apiClient.adminCreateExercise(
        token: token,
        name: nameController.text.trim(),
        defaultSets: setsController.text.trim().isEmpty ? null : setsController.text.trim(),
        focus: focusController.text.trim().isEmpty ? null : focusController.text.trim(),
        equipmentNeeded: equipController.text.trim().isEmpty ? null : equipController.text.trim(),
        videoUrl: videoController.text.trim().isEmpty ? null : videoController.text.trim(),
      );
      setState(_reload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Rechercher un exercice (nom)...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _showCreateDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Nouvel exo'),
                      ),
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Rechercher un exercice (nom)...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _showCreateDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Nouvel exo'),
                  ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tous'),
                  selected: _selectedFocus == null,
                  onSelected: (v) {
                    setState(() {
                      _selectedFocus = null;
                      _reload();
                    });
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Haut du corps'),
                  selected: _selectedFocus == 'Haut du corps',
                  onSelected: (v) {
                    setState(() {
                      _selectedFocus = v ? 'Haut du corps' : null;
                      _reload();
                    });
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Bas du corps'),
                  selected: _selectedFocus == 'Bas du corps',
                  onSelected: (v) {
                    setState(() {
                      _selectedFocus = v ? 'Bas du corps' : null;
                      _reload();
                    });
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Core & gainage'),
                  selected: _selectedFocus == 'Core & gainage',
                  onSelected: (v) {
                    setState(() {
                      _selectedFocus = v ? 'Core & gainage' : null;
                      _reload();
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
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
              final items = snapshot.data ?? <Map<String, dynamic>>[];
              if (items.isEmpty) {
                return const Center(child: Text('Aucun exercice defini.'));
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  int crossAxisCount;
                  if (width < 600) {
                    crossAxisCount = 1;
                  } else if (width < 1000) {
                    crossAxisCount = 2;
                  } else {
                    crossAxisCount = 3;
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 3 / 4,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final e = items[index];
                      final name = (e['name'] ?? '').toString();
                      final sets = (e['default_sets'] ?? '').toString();
                      final focus = (e['focus'] ?? '').toString();
                      final equipment = (e['equipment_needed'] ?? '').toString();
                      final videoUrl = (e['video_url'] ?? '').toString();
                      final thumbUrl = _youtubeThumbnailUrlForExercise(videoUrl);

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withOpacity(0.03),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AspectRatio(
                                aspectRatio: 16 / 9,
                                child: thumbUrl != null
                                    ? Stack(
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
                                          Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Colors.black.withOpacity(0.05),
                                                  Colors.black.withOpacity(0.35),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const Align(
                                            alignment: Alignment.center,
                                            child: Icon(
                                              Icons.play_circle_outline,
                                              color: Colors.white,
                                              size: 32,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Container(
                                        color: Colors.white10,
                                        child: const Center(
                                          child: Icon(
                                            Icons.self_improvement,
                                            color: Colors.white70,
                                            size: 28,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (focus.isNotEmpty || sets.isNotEmpty || equipment.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (focus.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: Colors.white.withOpacity(0.04),
                                      ),
                                      child: Text(
                                        focus,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ),
                                  if (sets.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: Colors.white.withOpacity(0.04),
                                      ),
                                      child: Text(
                                        'Series: $sets',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.white60,
                                        ),
                                      ),
                                    ),
                                  if (equipment.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: Colors.white.withOpacity(0.04),
                                      ),
                                      child: Text(
                                        equipment,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminWorkoutsScreen extends StatefulWidget {
  const _AdminWorkoutsScreen();

  @override
  State<_AdminWorkoutsScreen> createState() => _AdminWorkoutsScreenState();
}

class _AdminWorkoutsScreenState extends State<_AdminWorkoutsScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  final TextEditingController _searchController = TextEditingController();
  String _selectedIntensity = 'all';

  final TextEditingController _newTitleController = TextEditingController();
  final TextEditingController _newDurationController = TextEditingController();
  final TextEditingController _newCaloriesController = TextEditingController();
  final TextEditingController _newGoalController = TextEditingController();
  bool _showCreatePanel = false;
  String _newIntensity = 'Moderee';
  List<Map<String, dynamic>> _allExercises = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _filteredExercises = <Map<String, dynamic>>[];
  Set<int> _selectedExerciseIds = <int>{};
  String _exerciseSearch = '';
  bool _isCreating = false;
  bool _isLoadingExercises = false;

  @override
  void initState() {
    super.initState();
    _reload();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _newTitleController.dispose();
    _newDurationController.dispose();
    _newCaloriesController.dispose();
    _newGoalController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(_reload);
  }

  void _reload() {
    final token = context.read<AppState>().authToken;
    if (token == null) {
      _future =
          Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
    } else {
      _future = apiClient.adminGetWorkouts(token: token);
    }
  }

  Future<void> _loadExercises() async {
    final token = context.read<AppState>().authToken;
    if (token == null) return;
    setState(() {
      _isLoadingExercises = true;
    });
    try {
      final list = await apiClient.adminGetExercises(token: token);
      if (!mounted) return;
      setState(() {
        _allExercises = list;
        _recomputeFilteredExercises();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _allExercises = <Map<String, dynamic>>[];
        _recomputeFilteredExercises();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoadingExercises = false;
      });
    }
  }

  void _recomputeFilteredExercises() {
    final search = _exerciseSearch.trim().toLowerCase();
    if (search.isEmpty) {
      _filteredExercises = List<Map<String, dynamic>>.from(_allExercises);
      return;
    }

    _filteredExercises = _allExercises.where((e) {
      final name = (e['name'] ?? '').toString();
      final focus = (e['focus'] ?? '').toString();
      final sets = (e['default_sets'] ?? '').toString();
      final haystack = '$name $focus $sets'.toLowerCase();
      return haystack.contains(search);
    }).toList();
  }

  void _resetCreateForm() {
    _newTitleController.clear();
    _newDurationController.clear();
    _newCaloriesController.clear();
    _newGoalController.clear();
    _newIntensity = 'Moderee';
    _selectedExerciseIds = <int>{};
    _exerciseSearch = '';
  }

  Future<void> _createWorkout() async {
    if (_isCreating) return;
    final token = context.read<AppState>().authToken;
    if (token == null) return;

    final title = _newTitleController.text.trim();
    if (title.isEmpty) {
      return;
    }

    setState(() {
      _isCreating = true;
    });

    final defaultDuration = int.tryParse(_newDurationController.text.trim());
    final estimatedCalories = int.tryParse(_newCaloriesController.text.trim());

    final List<Map<String, dynamic>> exList = <Map<String, dynamic>>[];
    var pos = 1;
    for (final id in _selectedExerciseIds) {
      exList.add(<String, dynamic>{
        'exercise_id': id,
        'position': pos,
      });
      pos++;
    }

    try {
      await apiClient.adminCreateWorkout(
        token: token,
        title: title,
        intensity: _newIntensity.isEmpty ? null : _newIntensity,
        defaultDuration: defaultDuration,
        estimatedCalories: estimatedCalories,
        goalTag: _newGoalController.text.trim().isEmpty
            ? null
            : _newGoalController.text.trim(),
        exercises: exList,
      );
      if (!mounted) return;
      setState(() {
        _resetCreateForm();
        _showCreatePanel = false;
        _reload();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isCreating = false;
      });
    }
  }

  Widget _buildCreatePanel(ThemeData theme, StateSetter localSetState) {
    final List<Map<String, dynamic>> filteredExercises = _filteredExercises;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fitness_center_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                'Nouveau workout',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_selectedExerciseIds.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: theme.colorScheme.primary.withOpacity(0.16),
                  ),
                  child: Text(
                    '${_selectedExerciseIds.length} exercices',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool isWide = constraints.maxWidth >= 900;
              final labelStyle = theme.textTheme.bodySmall?.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              );

              final Widget detailsCard = Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.02),
                  border: Border.all(color: const Color.fromARGB(26, 117, 89, 89)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Details du workout', style: labelStyle),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newTitleController,
                            decoration: const InputDecoration(
                              labelText: 'Titre du workout',
                              hintText: 'Full body brule-graisse',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _newGoalController,
                            decoration: const InputDecoration(
                              labelText: 'Tag objectif (optionnel)',
                              hintText: 'Perte de poids, Force...',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isWide)
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _newIntensity,
                              decoration: const InputDecoration(
                                labelText: 'Intensite',
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'Legere', child: Text('Legere')),
                                DropdownMenuItem(
                                    value: 'Moderee', child: Text('Moderee')),
                                DropdownMenuItem(
                                    value: 'Elevee', child: Text('Elevee')),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                localSetState(() {
                                  _newIntensity = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _newDurationController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Duree par defaut (min)',
                                hintText: 'ex: 30',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _newCaloriesController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Calories estimees',
                                hintText: 'ex: 250',
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            value: _newIntensity,
                            decoration: const InputDecoration(
                              labelText: 'Intensite',
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'Legere', child: Text('Legere')),
                              DropdownMenuItem(
                                  value: 'Moderee', child: Text('Moderee')),
                              DropdownMenuItem(
                                  value: 'Elevee', child: Text('Elevee')),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              localSetState(() {
                                _newIntensity = value;
                              });
                            },
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _newDurationController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Duree par defaut (min)',
                              hintText: 'ex: 30',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _newCaloriesController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Calories estimees',
                              hintText: 'ex: 250',
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );

              final Widget exercisesCard = Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.02),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selection des exercices', style: labelStyle),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Filtrer les exercices',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) {
                        localSetState(() {
                          _exerciseSearch = value;
                          _recomputeFilteredExercises();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    if (_isLoadingExercises)
                      const SizedBox(
                        height: 120,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: filteredExercises.isEmpty
                            ? Center(
                                child: Text(
                                  _allExercises.isEmpty
                                      ? 'Aucun exercice disponible. Creez d\'abord des exercices dans l\'onglet Exos.'
                                      : 'Aucun exercice ne correspond au filtre.',
                                ),
                              )
                            : ListView.builder(
                                itemCount: filteredExercises.length,
                                itemBuilder: (context, index) {
                                  final e = filteredExercises[index];
                                  final id = _asInt(e['id']);
                                  final name =
                                      (e['name'] ?? '').toString();
                                  final focus =
                                      (e['focus'] ?? '').toString();
                                  final sets =
                                      (e['default_sets'] ?? '').toString();

                                  final selected = _selectedExerciseIds
                                      .contains(id);

                                  return InkWell(
                                    onTap: () {
                                      localSetState(() {
                                        if (selected) {
                                          _selectedExerciseIds.remove(id);
                                        } else {
                                          _selectedExerciseIds.add(id);
                                        }
                                      });
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                          vertical: 4),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        color: selected
                                            ? theme.colorScheme.primary
                                                .withOpacity(0.18)
                                            : Colors.white
                                                .withOpacity(0.02),
                                        border: Border.all(
                                          color: selected
                                              ? theme.colorScheme.primary
                                                  .withOpacity(0.8)
                                              : Colors.white10,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  name,
                                                  style: theme.textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                    fontWeight:
                                                        FontWeight.w600,
                                                  ),
                                                ),
                                                if (focus.isNotEmpty)
                                                  Text(
                                                    focus,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color:
                                                          Colors.white70,
                                                    ),
                                                  ),
                                                if (sets.isNotEmpty)
                                                  Text(
                                                    sets,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color:
                                                          Colors.white60,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            selected
                                                ? Icons.check_circle
                                                : Icons
                                                    .radio_button_unchecked,
                                            color: selected
                                                ? theme.colorScheme.primary
                                                : Colors.white38,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: detailsCard),
                    const SizedBox(width: 16),
                    Expanded(child: exercisesCard),
                  ],
                );
              } else {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    detailsCard,
                    const SizedBox(height: 16),
                    exercisesCard,
                  ],
                );
              }
            },
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: _isCreating
                      ? null
                      : () {
                          setState(() {
                            _resetCreateForm();
                          });
                          Navigator.of(context).pop();
                        },
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isCreating
                      ? null
                      : () async {
                          await _createWorkout();
                          if (!mounted) return;
                          Navigator.of(context).pop();
                        },
                  child: _isCreating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Creer'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreateWorkoutDialog() async {
    if (_allExercises.isEmpty && !_isLoadingExercises) {
      await _loadExercises();
    }
    if (!mounted) return;
    setState(() {
      _exerciseSearch = '';
      _recomputeFilteredExercises();
    });

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          backgroundColor: dialogTheme.dialogBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1000,
                maxHeight: 700,
              ),
              child: StatefulBuilder(
                builder: (context, localSetState) {
                  return SingleChildScrollView(
                    child: _buildCreatePanel(dialogTheme, localSetState),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: title + search + create button
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 420;
                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.fitness_center_outlined, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Workouts',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _openCreateWorkoutDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Nouveau workout'),
                          ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      const Icon(Icons.fitness_center_outlined, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Workouts',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _openCreateWorkoutDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Nouveau workout'),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText:
                      'Rechercher un workout (titre, objectif, exercice)...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Filters strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.white.withOpacity(0.02),
              border: Border.all(color: Colors.white10),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Toutes intensites'),
                    selected: _selectedIntensity == 'all',
                    onSelected: (v) {
                      setState(() {
                        _selectedIntensity = 'all';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Legere'),
                    selected: _selectedIntensity == 'Legere',
                    onSelected: (v) {
                      setState(() {
                        _selectedIntensity = v ? 'Legere' : 'all';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Moderee'),
                    selected: _selectedIntensity == 'Moderee',
                    onSelected: (v) {
                      setState(() {
                        _selectedIntensity = v ? 'Moderee' : 'all';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Elevee'),
                    selected: _selectedIntensity == 'Elevee',
                    onSelected: (v) {
                      setState(() {
                        _selectedIntensity = v ? 'Elevee' : 'all';
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Workouts list
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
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
                final items = snapshot.data ?? <Map<String, dynamic>>[];
                if (items.isEmpty) {
                  return const Center(child: Text('Aucun workout defini.'));
                }

                final query = _searchController.text.trim().toLowerCase();
                final filtered = items.where((w) {
                  final title = (w['title'] ?? '').toString().toLowerCase();
                  final goalTag =
                      (w['goal_tag'] ?? '').toString().toLowerCase();
                  final intensity = (w['intensity'] ?? '').toString();
                  final exList =
                      w['exercises'] as List<dynamic>? ?? const <dynamic>[];
                  final exNames = exList
                      .map((e) =>
                          (e is Map ? (e['name'] ?? '') : '')
                              .toString()
                              .toLowerCase())
                      .join(' ');

                  final matchesIntensity =
                      _selectedIntensity == 'all' ||
                          intensity == _selectedIntensity;
                  final matchesSearch = query.isEmpty ||
                      title.contains(query) ||
                      goalTag.contains(query) ||
                      exNames.contains(query);
                  return matchesIntensity && matchesSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Aucun workout ne correspond aux filtres.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final w = filtered[index];
                    final title = (w['title'] ?? '').toString();
                    final intensity = (w['intensity'] ?? '').toString();
                    final duration =
                        (w['default_duration'] as num?)?.toInt();
                    final calories =
                        (w['estimated_calories'] as num?)?.toInt();
                    final goalTag = (w['goal_tag'] ?? '').toString();
                    final exList =
                        w['exercises'] as List<dynamic>? ?? const <dynamic>[];
                    final exerciseNames = exList
                        .map((e) =>
                            (e is Map ? (e['name'] ?? '') : '')
                                .toString())
                        .where((name) => name.isNotEmpty)
                        .toList();

                    final metaChips = <Widget>[];
                    if (intensity.isNotEmpty) {
                      metaChips.add(Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withOpacity(0.04),
                        ),
                        child: Text(
                          'Intensite: $intensity',
                          style: theme.textTheme.bodySmall,
                        ),
                      ));
                    }
                    if (duration != null) {
                      metaChips.add(Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withOpacity(0.04),
                        ),
                        child: Text(
                          'Duree: ${duration}min',
                          style: theme.textTheme.bodySmall,
                        ),
                      ));
                    }
                    if (calories != null) {
                      metaChips.add(Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withOpacity(0.04),
                        ),
                        child: Text(
                          'Calories: ${calories}kcal',
                          style: theme.textTheme.bodySmall,
                        ),
                      ));
                    }
                    if (goalTag.isNotEmpty) {
                      metaChips.add(Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withOpacity(0.04),
                        ),
                        child: Text(
                          goalTag,
                          style: theme.textTheme.bodySmall,
                        ),
                      ));
                    }

                    final previewExercises = exerciseNames.take(4).toList();

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white.withOpacity(0.02),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.18),
                                ),
                                child: const Icon(
                                  Icons.fitness_center,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    if (metaChips.isNotEmpty)
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: metaChips,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${exerciseNames.length} exos',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                          if (previewExercises.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                for (final name in previewExercises)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      color:
                                          Colors.white.withOpacity(0.03),
                                    ),
                                    child: Text(
                                      name,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                if (exerciseNames.length > previewExercises.length)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      color: Colors.white.withOpacity(0.03),
                                    ),
                                    child: Text(
                                      '+${exerciseNames.length - previewExercises.length} autres',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminProgramsScreen extends StatefulWidget {
  const _AdminProgramsScreen();

  @override
  State<_AdminProgramsScreen> createState() => _AdminProgramsScreenState();
}

class _AdminProgramsScreenState extends State<_AdminProgramsScreen> {
  final TextEditingController _userSearchController = TextEditingController();
  final List<bool> _restDays = List<bool>.filled(7, false);

  List<Map<String, dynamic>> _workouts = <Map<String, dynamic>>[];
  bool _isLoadingWorkouts = false;
  final List<int?> _selectedWorkoutIds = List<int?>.filled(7, null);

  List<Map<String, dynamic>> _users = <Map<String, dynamic>>[];
  bool _isSearchingUsers = false;
  int? _selectedUserId;
  String? _selectedUserLabel;

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadWorkouts() async {
    final token = context.read<AppState>().authToken;
    if (token == null) return;
    setState(() {
      _isLoadingWorkouts = true;
    });
    try {
      final list = await apiClient.adminGetWorkouts(token: token);
      if (!mounted) return;
      setState(() {
        _workouts = list;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _workouts = <Map<String, dynamic>>[];
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoadingWorkouts = false;
      });
    }
  }

  Future<void> _searchUsers() async {
    final token = context.read<AppState>().authToken;
    if (token == null) return;
    final query = _userSearchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _users = <Map<String, dynamic>>[];
        _selectedUserId = null;
        _selectedUserLabel = null;
      });
      return;
    }
    setState(() {
      _isSearchingUsers = true;
    });
    try {
      final list = await apiClient.adminGetUsers(
        token: token,
        role: 'athlete',
        search: query,
      );
      if (!mounted) return;
      setState(() {
        _users = list;
        if (_users.isNotEmpty) {
          final first = _users.first;
          final firstId = (first['id'] as num?)?.toInt();
          final firstEmail = (first['email'] ?? '').toString();
          if (firstId != null) {
            _selectedUserId = firstId;
            _selectedUserLabel = firstEmail.isNotEmpty
                ? firstEmail
                : 'Utilisateur';
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _users = <Map<String, dynamic>>[];
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isSearchingUsers = false;
      });
    }
  }

  Future<void> _assign() async {
    final token = context.read<AppState>().authToken;
    if (token == null) return;
    final userId = _selectedUserId;
    if (userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez selectionner un utilisateur.'),
        ),
      );
      return;
    }

    final List<Map<String, dynamic>> days = <Map<String, dynamic>>[];
    for (var i = 0; i < 7; i++) {
      final weekday = i + 1;
      final isRest = _restDays[i];
      final int? workoutId = isRest ? null : _selectedWorkoutIds[i];
      days.add(<String, dynamic>{
        'weekday': weekday,
        'is_rest': isRest,
        'workout_id': workoutId,
      });
    }

    await apiClient.adminAssignProgram(
      token: token,
      userId: userId,
      days: days,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Programme assigne')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const labels = <String>[
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Associer un programme a un athlete',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _userSearchController,
              decoration: InputDecoration(
                labelText: 'Rechercher un utilisateur (email ou nom)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _searchUsers,
                ),
              ),
              onSubmitted: (_) => _searchUsers(),
            ),
            if (_isSearchingUsers)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_users.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Resultats de recherche',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<int>(
                value: _selectedUserId,
                decoration: const InputDecoration(
                  labelText: 'Selectionner un athlete',
                ),
                items: _users.map<DropdownMenuItem<int>?>(
                  (u) {
                    final id = (u['id'] as num?)?.toInt();
                    final email = (u['email'] ?? '').toString();
                    if (id == null) return null;
                    final label = email.isNotEmpty ? email : '#$id';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(label),
                    );
                  },
                ).whereType<DropdownMenuItem<int>>().toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedUserId = value;
                    final selectedUser = _users.firstWhere(
                      (u) => (u['id'] as num?)?.toInt() == value,
                      orElse: () => <String, dynamic>{},
                    );
                    final email = (selectedUser['email'] ?? '').toString();
                    _selectedUserLabel = email.isNotEmpty
                        ? email
                        : 'Utilisateur';
                  });
                },
              ),
            ],
            if (_selectedUserId != null && _selectedUserLabel != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Athlete selectionne : $_selectedUserLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            if (_isLoadingWorkouts)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_workouts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Aucun workout defini. Creez des workouts dans l\'onglet Workouts.',
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final List<DropdownMenuItem<int>> workoutItems =
                      _workouts.map<DropdownMenuItem<int>?>(
                    (w) {
                      final id = (w['id'] as num?)?.toInt();
                      final title = (w['title'] ?? '').toString();
                      if (id == null) {
                        return null;
                      }
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(title),
                      );
                    },
                  ).whereType<DropdownMenuItem<int>>().toList();

                  return Row(
                    children: [
                      Expanded(
                        child: Text(labels[index]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<int>(
                          value: _selectedWorkoutIds[index],
                          decoration: const InputDecoration(
                            labelText: 'Workout',
                          ),
                          items: workoutItems,
                          onChanged: _restDays[index]
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedWorkoutIds[index] = value;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Checkbox(
                        value: _restDays[index],
                        onChanged: (v) {
                          setState(() {
                            final isRest = v ?? false;
                            _restDays[index] = isRest;
                            if (isRest) {
                              _selectedWorkoutIds[index] = null;
                            }
                          });
                        },
                      ),
                      const Text('Repos'),
                    ],
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemCount: 7,
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _assign,
                child: const Text('Enregistrer le programme'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
