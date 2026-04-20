import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../models/quiz_model.dart';
import 'create_quiz_screen.dart';
import 'live_session_screen.dart';

class MyQuizzesScreen extends StatelessWidget {
  const MyQuizzesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final uid  = auth.currentUser?.uid ?? '';
    final name = auth.userData?['name'] ?? 'Utilisateur';

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes Quiz',
              style: TextStyle(fontWeight: FontWeight.w800,
                fontSize: 18)),
            Text('Bonjour, $name 👋',
              style: const TextStyle(fontSize: 12,
                color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 28),
            tooltip: 'Créer un quiz',
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(
                builder: (_) => const CreateQuizScreen()))),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Se déconnecter',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                  title: const Text('Déconnexion'),
                  content: const Text(
                    'Veux-tu te déconnecter ?'),
                  actions: [
                    TextButton(
                      onPressed: () =>
                        Navigator.pop(context, false),
                      child: const Text('Annuler')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red),
                      onPressed: () =>
                        Navigator.pop(context, true),
                      child: const Text('Déconnecter')),
                  ]));
              if (ok == true && context.mounted) {
                context.read<AuthService>().signOut();
              }
            }),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
          .collection('quizzes')
          .where('creatorId', isEqualTo: uid)
          .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(
              color: AppColors.primary));
          }
          if (snap.hasError) {
            return Center(child: Text('Erreur: ${snap.error}'));
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.quiz_outlined, size: 80,
                  color: AppColors.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Text('Aucun quiz créé',
                  style: TextStyle(fontSize: 18,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                const Text('Crée ton premier quiz !',
                  style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute(
                      builder: (_) => const CreateQuizScreen())),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Créer un quiz')),
              ],
            ));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (ctx, i) {
              final data = docs[i].data() as Map<String, dynamic>;
              final quiz = QuizModel.fromMap(data);
              return _QuizCard(quiz: quiz, docId: docs[i].id);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
          MaterialPageRoute(
            builder: (_) => const CreateQuizScreen())),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Nouveau Quiz',
          style: TextStyle(color: Colors.white,
            fontWeight: FontWeight.w600))),
    );
  }
}

class _QuizCard extends StatelessWidget {
  final QuizModel quiz;
  final String docId;
  const _QuizCard({required this.quiz, required this.docId});

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer ?'),
        content: Text('"${quiz.title}" sera supprimé.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer')),
        ]));
    if (ok == true) {
      await FirebaseFirestore.instance
        .collection('quizzes').doc(docId).delete();
    }
  }

  Future<void> _launch(BuildContext context) async {
    final ts   = DateTime.now().millisecondsSinceEpoch;
    final code = (100000 + ts % 900000).toString();
    final uid  = context.read<AuthService>().currentUser!.uid;
    final ref  = await FirebaseFirestore.instance
      .collection('sessions').add({
        'quizId': docId,
        'quizTitle': quiz.title,
        'hostId': uid,
        'code': code,
        'status': 'waiting',
        'currentQuestion': -1,
        'participants': {},
        'answers': {},
        'createdAt': FieldValue.serverTimestamp(),
        'questions': quiz.questions.map((q) => q.toMap()).toList(),
      });
    if (!context.mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _LaunchDialog(
        code: code, sessionId: ref.id, quiz: quiz));
  }

  @override
  Widget build(BuildContext context) {
    final palette = [AppColors.primary, AppColors.secondary,
      const Color(0xFF8B5CF6), AppColors.accent];
    final color = palette[quiz.title.length % palette.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: color.withValues(alpha: 0.1),
          blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 6,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(quiz.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.textDark)),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.help_outline_rounded,
                            size: 13, color: AppColors.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            '${quiz.questions.length} question'
                            '${quiz.questions.length > 1 ? "s" : ""}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12)),
                        ]),
                        if (quiz.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(quiz.description,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    )),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red, size: 20),
                      onPressed: () => _delete(context)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(context,
                        MaterialPageRoute(
                          builder: (_) => CreateQuizScreen(
                            editQuiz: quiz,
                            editDocId: docId))),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(color: color),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Modifier'))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _launch(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                      icon: const Icon(Icons.play_arrow_rounded,
                        size: 20),
                      label: const Text('Lancer',
                        style: TextStyle(
                          fontWeight: FontWeight.w700)))),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LaunchDialog extends StatelessWidget {
  final String code, sessionId;
  final QuizModel quiz;
  const _LaunchDialog({required this.code,
    required this.sessionId, required this.quiz});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Session prête ! 🎉',
                    style: TextStyle(fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted),
                    onPressed: () {
                      FirebaseFirestore.instance
                        .collection('sessions').doc(sessionId)
                        .update({'status': 'ended'});
                      Navigator.pop(context);
                    }),
                ],
              ),
              Text(quiz.title,
                style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 16),
              const Text('QR Code à scanner',
                style: TextStyle(fontWeight: FontWeight.w600,
                  color: AppColors.textDark)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    width: 2),
                  borderRadius: BorderRadius.circular(16)),
                child: QrImageView(
                  data: code,
                  version: QrVersions.auto,
                  size: 160,
                  backgroundColor: Colors.white)),
              const SizedBox(height: 14),
              const Text('— ou entre le code —',
                style: TextStyle(color: AppColors.textMuted,
                  fontSize: 12)),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Code copié !'),
                      backgroundColor: AppColors.success,
                      duration: Duration(seconds: 1)));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3))),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(code, style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        letterSpacing: 6)),
                      const SizedBox(width: 10),
                      const Icon(Icons.copy_rounded,
                        color: AppColors.primary, size: 18),
                    ]))),
              const SizedBox(height: 6),
              const Text('Appuie sur le code pour copier',
                style: TextStyle(color: AppColors.textMuted,
                  fontSize: 11)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => LiveSessionScreen(
                        sessionId: sessionId,
                        code: code,
                        quiz: quiz)));
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text('Démarrer le Quiz',
                    style: TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w700)))),
            ],
          ),
        ),
      ),
    );
  }
}
