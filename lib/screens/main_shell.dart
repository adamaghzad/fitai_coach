import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/dashboard_screen.dart';
import 'package:fitai_coach/screens/history_screen.dart';
import 'package:fitai_coach/screens/live_coach_screen.dart';
import 'package:fitai_coach/screens/profile_screen.dart';
import 'package:fitai_coach/screens/program_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static const String routeName = '/main';

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = const [
      DashboardScreen(),
      ProgramScreen(),
      HistoryScreen(),
      ProfileScreen(),
    ];
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _startTodaySession() {
    final appState = context.read<AppState>();
    final todayPlan = appState.todayPlan;

    if (todayPlan != null) {
      Navigator.of(context).pushNamed(
        LiveCoachScreen.routeName,
        arguments: todayPlan,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("Aucun programme pour aujourd'hui. Va dans l'onglet Programme."),
        ),
      );
      _onTabSelected(1);
    }
  }

  String get _title {
    switch (_currentIndex) {
      case 0:
        return 'Accueil';
      case 1:
        return 'Programme';
      case 2:
        return 'Historique';
      case 3:
        return 'Profil';
      default:
        return 'FitAI';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        backgroundColor: Colors.transparent,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startTodaySession,
        label: const Text('Commencer'),
        icon: const Icon(Icons.play_arrow_rounded),
        backgroundColor: theme.colorScheme.primary,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: const Color(0xFF020617),
        shape: const CircularNotchedRectangle(),
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BottomTabItem(
                icon: Icons.home_outlined,
                label: 'Accueil',
                selected: _currentIndex == 0,
                onTap: () => _onTabSelected(0),
              ),
              _BottomTabItem(
                icon: Icons.view_agenda_outlined,
                label: 'Programme',
                selected: _currentIndex == 1,
                onTap: () => _onTabSelected(1),
              ),
              const SizedBox(width: 40),
              _BottomTabItem(
                icon: Icons.history_outlined,
                label: 'Historique',
                selected: _currentIndex == 2,
                onTap: () => _onTabSelected(2),
              ),
              _BottomTabItem(
                icon: Icons.person_outline,
                label: 'Profil',
                selected: _currentIndex == 3,
                onTap: () => _onTabSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? theme.colorScheme.primary : Colors.white60;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
