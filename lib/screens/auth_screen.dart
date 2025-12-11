import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/coach_shell.dart';
import 'package:fitai_coach/screens/admin_shell.dart';
import 'package:fitai_coach/screens/main_shell.dart';
import 'package:fitai_coach/services/api_client.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  static const String routeName = '/auth';

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _isLoading = false;
  String? _errorMessage;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _errorMessage = null;
    });
  }

  Future<void> _continue() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Email et mot de passe sont requis.';
      });
      return;
    }

    if (!_isLogin && password != confirmPassword) {
      setState(() {
        _errorMessage = 'Les mots de passe ne correspondent pas.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final AuthResult auth = _isLogin
          ? await apiClient.login(email: email, password: password)
          : await apiClient.register(email: email, password: password);

      final token = auth.token;
      final role = auth.role;

      final appState = context.read<AppState>();
      appState.setAuthToken(token);
      appState.setUserRole(role);

      try {
        final profileData = await apiClient.getProfile(token: token);
        final equipment = profileData['equipment'] as List<dynamic>? ??
            const <dynamic>[];
        appState.updateProfile(
          firstName: (profileData['first_name'] ?? 'Athlete').toString(),
          level: (profileData['level'] ?? 'Intermediaire').toString(),
          mainGoal: (profileData['main_goal'] ?? 'Remise en forme').toString(),
          sessionsPerWeek:
              (profileData['sessions_per_week'] as num?)?.toInt() ?? 3,
          sessionDurationMinutes:
              (profileData['session_duration_minutes'] as num?)?.toInt() ??
                  30,
          equipment: equipment.map((e) => e.toString()).toList(),
        );

        // Charger le programme hebdo depuis le backend
        if (_isLogin) {
          // Utilisateur existant : on tente de charger son programme.
          try {
            final program = await apiClient.getProgramWeek(token: token);
            final days = program.map((day) {
              final exercisesJson = day['exercises'] as List<dynamic>? ??
                  const <dynamic>[];
              return WorkoutPlanDay(
                weekday: (day['weekday'] as num).toInt(),
                dayLabel: (day['day_label'] ?? '').toString(),
                isRest: day['is_rest'] == true || day['is_rest'] == 1,
                title: day['title'] as String?,
                durationMinutes:
                    (day['duration_minutes'] as num?)?.toInt(),
                intensity: day['intensity'] as String?,
                estimatedCalories:
                    (day['estimated_calories'] as num?)?.toInt(),
                exercises: exercisesJson
                    .map((e) => ExerciseDefinition(
                          name: (e['name'] ?? '').toString(),
                          sets: (e['sets'] ?? '').toString(),
                          focus: (e['focus'] ?? '').toString(),
                          videoUrl: (e['video_url'] ?? '').toString().isEmpty
                              ? null
                              : (e['video_url'] ?? '').toString(),
                        ))
                    .toList(),
              );
            }).toList();

            appState.setWeeklyPlan(days);
          } catch (_) {
            // Erreur de chargement: aucun programme local.
            appState.setWeeklyPlan(const <WorkoutPlanDay>[]);
          }
        } else {
          // Nouvel utilisateur: pas de programme par defaut.
          appState.setWeeklyPlan(const <WorkoutPlanDay>[]);
        }
      } catch (_) {
        // Si le profil ne peut pas etre charge, on continue quand meme
        appState.setWeeklyPlan(const <WorkoutPlanDay>[]);
      }

      if (!mounted) return;
      if (role == 'coach') {
        Navigator.of(context).pushReplacementNamed(CoachShell.routeName);
      } else if (role == 'admin') {
        Navigator.of(context).pushReplacementNamed(AdminShell.routeName);
      } else {
        // Athlete: always go directly to the main app shell.
        // ProfileSetupScreen can be opened later from the Profil tab
        // ("Recalibrer mon programme avec l'IA").
        Navigator.of(context).pushReplacementNamed(MainShell.routeName);
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = _isLogin ? 'Connexion' : 'Creer un compte';

    return Scaffold(
      appBar: AppBar(
        title: const Text('FitAI'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            if (!_isLogin) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  prefixIcon: Icon(Icons.lock_person_outlined),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_errorMessage != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isLoading ? null : _continue,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _isLogin ? 'Se connecter' : 'Creer mon compte',
                      ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _toggleMode,
              child: Text(
                _isLogin
                    ? 'Pas de compte ? Inscris-toi'
                    : 'Deja un compte ? Connecte-toi',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
