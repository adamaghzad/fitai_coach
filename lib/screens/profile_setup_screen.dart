import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/main_shell.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  static const String routeName = '/profile-setup';

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  String _level = 'Intermediaire';
  String _goal = 'Remise en forme';
  int _sessionsPerWeek = 3;
  int _durationMinutes = 30;
  final Set<String> _equipment = <String>{'Poids du corps'};

  bool _initialized = false;

  static const List<String> _levels = <String>[
    'Debutant',
    'Intermediaire',
    'Avance',
  ];

  static const List<String> _goals = <String>[
    'Remise en forme',
    'Perte de poids',
    'Prise de muscle',
    'Performance specifique',
  ];

  static const List<String> _equipmentOptions = <String>[
    'Poids du corps',
    'Halteres',
    'Elastiques',
    'Kettlebell',
    'Tapis de sol',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final profile = context.read<AppState>().profile;
      _firstNameController.text = profile.firstName;
      _level = profile.level;
      _goal = profile.mainGoal;
      _sessionsPerWeek = profile.sessionsPerWeek;
      _durationMinutes = profile.sessionDurationMinutes;
      _equipment
        ..clear()
        ..addAll(profile.equipment);
      _initialized = true;
    }
  }

  void _toggleEquipment(String item) {
    setState(() {
      if (_equipment.contains(item)) {
        _equipment.remove(item);
      } else {
        _equipment.add(item);
      }
    });
  }

  void _saveAndContinue() {
    final firstName = _firstNameController.text.trim().isEmpty
        ? 'Athlete'
        : _firstNameController.text.trim();

    final appState = context.read<AppState>();
    appState.updateProfile(
      firstName: firstName,
      level: _level,
      mainGoal: _goal,
      sessionsPerWeek: _sessionsPerWeek,
      sessionDurationMinutes: _durationMinutes,
      equipment: _equipment.toList(),
    );

    final token = appState.authToken;
    if (token != null) {
      apiClient.updateProfile(
        token: token,
        firstName: firstName,
        level: _level,
        mainGoal: _goal,
        sessionsPerWeek: _sessionsPerWeek,
        sessionDurationMinutes: _durationMinutes,
        equipment: _equipment.toList(),
      );
    }

    Navigator.of(context).pushReplacementNamed(MainShell.routeName);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ton profil'),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personnalise ton coaching',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Nous allons adapter les seances a ton niveau, tes objectifs et ton temps disponible.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'Prenom',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Niveau actuel',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _levels.map((level) {
                        final selected = level == _level;
                        return ChoiceChip(
                          label: Text(level),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _level = level;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Objectif principal',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _goals.map((goal) {
                        final selected = goal == _goal;
                        return ChoiceChip(
                          label: Text(goal),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _goal = goal;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Frequence par semaine: $_sessionsPerWeek seances',
                      style: theme.textTheme.titleMedium,
                    ),
                    Slider(
                      value: _sessionsPerWeek.toDouble(),
                      min: 1,
                      max: 7,
                      divisions: 6,
                      label: '$_sessionsPerWeek',
                      onChanged: (value) {
                        setState(() {
                          _sessionsPerWeek = value.round();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Duree moyenne dune seance: $_durationMinutes min',
                      style: theme.textTheme.titleMedium,
                    ),
                    Slider(
                      value: _durationMinutes.toDouble(),
                      min: 15,
                      max: 90,
                      divisions: 15,
                      label: '$_durationMinutes min',
                      onChanged: (value) {
                        setState(() {
                          _durationMinutes = (value / 5).round() * 5;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Materiel disponible',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _equipmentOptions.map((item) {
                        final selected = _equipment.contains(item);
                        return FilterChip(
                          label: Text(item),
                          selected: selected,
                          onSelected: (_) => _toggleEquipment(item),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saveAndContinue,
                child: const Text('Generer mon programme'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
