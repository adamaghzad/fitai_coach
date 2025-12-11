import 'package:flutter/material.dart';
import 'package:fitai_coach/screens/profile_setup_screen.dart';
import 'package:fitai_coach/screens/auth_screen.dart';
import 'package:fitai_coach/state/app_state.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<AppState>().profile;
    final firstName = profile.firstName;
    final avatarInitial = firstName.isNotEmpty
        ? firstName.substring(0, 1).toUpperCase()
        : 'F';
    final subtitleText =
        '${profile.level} • Objectif: ${profile.mainGoal.toLowerCase()}';
    final frequencyText =
        '${profile.sessionsPerWeek} seances / sem • ${profile.sessionDurationMinutes} min';
    final equipmentText = profile.equipment.isEmpty
        ? 'Aucun materiel specifique'
        : profile.equipment.join(', ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: SingleChildScrollView(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF22C55E),
                        Color(0xFF3B82F6),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      avatarInitial,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitleText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            _ProfileCard(
              title: 'Infos personnelles',
              subtitle: 'Age, taille, poids, sexe',
              icon: Icons.person_outline,
            ),
            _ProfileCard(
              title: 'Objectifs',
              subtitle: profile.mainGoal,
              icon: Icons.flag_outlined,
            ),
            _ProfileCard(
              title: 'Frequence et duree',
              subtitle: frequencyText,
              icon: Icons.schedule_outlined,
            ),
            _ProfileCard(
              title: 'Materiel disponible',
              subtitle: equipmentText,
              icon: Icons.fitness_center_outlined,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context)
                      .pushNamed(ProfileSetupScreen.routeName);
                },
                icon: const Icon(Icons.auto_fix_high_outlined),
                label: const Text('Recalibrer mon programme avec lIA'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {},
                child: const Text('Parametres et confidentialite'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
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
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _ProfileCard({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.03),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.primary.withOpacity(0.15),
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: Colors.white54,
          ),
        ],
      ),
    );
  }
}
