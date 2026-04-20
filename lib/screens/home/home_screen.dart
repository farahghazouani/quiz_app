import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../presenter/my_quizzes_screen.dart';
import '../presenter/create_quiz_screen.dart';
import '../participant/join_session_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth  = context.watch<AuthService>();
    final name  = auth.userData?['name'] ?? 'Utilisateur';
    final games = auth.userData?['gamesPlayed'] ?? 0;
    final score = auth.userData?['totalScore'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 28),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF48CAE4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.quiz_rounded,
                              color: Colors.white, size: 22)),
                          const SizedBox(width: 10),
                          const Text('QuizLive', style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 20)),
                        ]),
                        IconButton(
                          icon: const Icon(Icons.logout_rounded,
                            color: Colors.white70),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Déconnexion'),
                                content: const Text(
                                  'Veux-tu te déconnecter ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                      Navigator.pop(context, false),
                                    child: const Text('Annuler')),
                                  TextButton(
                                    onPressed: () =>
                                      Navigator.pop(context, true),
                                    child: const Text('Oui',
                                      style: TextStyle(
                                        color: Colors.red))),
                                ]));
                            if (ok == true && context.mounted) {
                              context.read<AuthService>().signOut();
                            }
                          }),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('Bonjour, $name ! 👋',
                      style: const TextStyle(color: Colors.white,
                        fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Que veux-tu faire aujourd\'hui ?',
                      style: TextStyle(
                        color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 18),
                    // Stats
                    Row(children: [
                      _HStat(value: '$games', label: 'Parties'),
                      Container(width: 1, height: 28,
                        color: Colors.white30,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 14)),
                      _HStat(value: '$score', label: 'Points'),
                    ]),
                  ],
                ),
              ),

              // ── Actions ──────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Actions',
                      style: TextStyle(fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark)),
                    const SizedBox(height: 14),

                    _ActionTile(
                      icon: Icons.add_circle_outline_rounded,
                      title: 'Créer un Quiz',
                      subtitle:
                        'Rédige tes questions et lance en direct',
                      color: AppColors.primary,
                      onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                          builder: (_) => const CreateQuizScreen())),
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.collections_bookmark_rounded,
                      title: 'Mes Quiz',
                      subtitle:
                        'Voir, modifier et lancer tes quiz',
                      color: const Color(0xFF8B5CF6),
                      onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                          builder: (_) => const MyQuizzesScreen())),
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.login_rounded,
                      title: 'Rejoindre une Session',
                      subtitle: 'Entre un code à 6 chiffres',
                      color: AppColors.secondary,
                      onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                          builder: (_) => const JoinSessionScreen())),
                    ),

                    const SizedBox(height: 28),
                    const Text('Comment ça marche ?',
                      style: TextStyle(fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark)),
                    const SizedBox(height: 14),
                    _howItWorks(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _howItWorks() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 10)]),
      child: const Column(children: [
        _Step(n: '1', color: AppColors.primary,
          text: 'Crée un quiz avec tes questions'),
        SizedBox(height: 10),
        _Step(n: '2', color: AppColors.secondary,
          text: 'Lance → reçois un QR code + code 6 chiffres'),
        SizedBox(height: 10),
        _Step(n: '3', color: Color(0xFF8B5CF6),
          text: 'Les joueurs scannent ou entrent le code'),
        SizedBox(height: 10),
        _Step(n: '4', color: AppColors.accent,
          text: 'Joue en temps réel → classement final'),
      ]),
    );
  }
}

class _HStat extends StatelessWidget {
  final String value, label;
  const _HStat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: const TextStyle(
        color: Colors.white, fontWeight: FontWeight.w800,
        fontSize: 18)),
      Text(label, style: const TextStyle(
        color: Colors.white70, fontSize: 11)),
    ]);
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.title,
    required this.subtitle, required this.color,
    required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8, offset: const Offset(0, 3))]),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: color, size: 24)),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14, color: AppColors.textDark)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 12)),
              ])),
            Icon(Icons.chevron_right_rounded, color: color),
          ]),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String n, text;
  final Color color;
  const _Step({required this.n, required this.text,
    required this.color});
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 26, height: 26,
      decoration: BoxDecoration(
        color: color, borderRadius: BorderRadius.circular(8)),
      child: Center(child: Text(n, style: const TextStyle(
        color: Colors.white, fontWeight: FontWeight.w800,
        fontSize: 12)))),
    const SizedBox(width: 10),
    Expanded(child: Text(text, style: const TextStyle(
      color: AppColors.textDark, fontSize: 13))),
  ]);
}
