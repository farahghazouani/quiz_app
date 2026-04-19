import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../constants/app_colors.dart';
import '../../models/quiz_model.dart';

class LiveSessionScreen extends StatelessWidget {
  final String sessionId, code;
  final QuizModel quiz;
  const LiveSessionScreen({
    super.key, required this.sessionId,
    required this.code, required this.quiz});

  void _nextQuestion(int current) {
    FirebaseFirestore.instance
      .collection('sessions').doc(sessionId)
      .update({
        'currentQuestion': current + 1,
        'status': 'playing',
        'questionStartedAt': FieldValue.serverTimestamp(),
        'answers': {},
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(quiz.title,
          style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.stop_circle_rounded, color: Colors.red),
            onPressed: () {
              FirebaseFirestore.instance
                .collection('sessions').doc(sessionId)
                .update({'status': 'ended'});
              Navigator.pop(context);
            }),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
          .collection('sessions').doc(sessionId).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(
              color: AppColors.primary));
          }
          final data = snap.data!.data() as Map<String, dynamic>;
          final participants = (data['participants'] as Map?) ?? {};
          final currentQ = data['currentQuestion'] as int;
          final answers  = (data['answers'] as Map?) ?? {};

          return Column(children: [
            // Info bar
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardDark,
                borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _InfoChip(
                    icon: Icons.people_rounded,
                    label: '${participants.length} joueurs',
                    color: AppColors.secondary),
                  GestureDetector(
                    onTap: () => _showQR(context),
                    child: Column(children: [
                      Text(code, style: const TextStyle(
                        color: Colors.white, fontSize: 28,
                        fontWeight: FontWeight.w900, letterSpacing: 4)),
                      const Text('Touche pour QR code',
                        style: TextStyle(
                          color: AppColors.textMuted, fontSize: 10)),
                    ]),
                  ),
                  _InfoChip(
                    icon: Icons.how_to_vote_rounded,
                    label: '${answers.length} réponses',
                    color: AppColors.primary),
                ],
              ),
            ),

            // Participants list
            if (participants.isNotEmpty && currentQ == -1)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: participants.length,
                  itemBuilder: (_, i) {
                    final p = participants.values.toList()[i];
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text(p['name'] ?? 'Joueur',
                        style: const TextStyle(color: Colors.white)));
                  },
                ),
              ),

            const SizedBox(height: 16),

            // Question area
            if (currentQ >= 0 && currentQ < quiz.questions.length)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardDark,
                    borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Question ${currentQ + 1} / ${quiz.questions.length}',
                        style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13)),
                      const SizedBox(height: 10),
                      Text(quiz.questions[currentQ].text,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 18,
                          fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      // Options
                      ...List.generate(
                        quiz.questions[currentQ].options.length, (i) {
                        final isCorrect =
                          i == quiz.questions[currentQ].correctIndex;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isCorrect
                              ? AppColors.success.withValues(alpha: 0.2)
                              : Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: isCorrect ? Border.all(
                              color: AppColors.success, width: 1.5) : null),
                          child: Row(children: [
                            Container(
                              width: 24, height: 24,
                              decoration: BoxDecoration(
                                color: AppColors.optionColors[
                                  i % AppColors.optionColors.length],
                                borderRadius: BorderRadius.circular(6)),
                              child: Center(child: Text(
                                ['A','B','C','D'][i],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12)))),
                            const SizedBox(width: 10),
                            Text(quiz.questions[currentQ].options[i],
                              style: TextStyle(
                                color: isCorrect
                                  ? AppColors.success : Colors.white70)),
                            if (isCorrect) ...[
                              const Spacer(),
                              const Icon(Icons.check_circle_rounded,
                                color: AppColors.success, size: 16)],
                          ]));
                      }),
                    ],
                  ),
                ),
              ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.all(20),
              child: currentQ == -1
                ? SizedBox(
                    width: double.infinity, height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _nextQuestion(-1),
                      icon: const Icon(Icons.play_arrow_rounded, size: 26),
                      label: const Text('Démarrer !',
                        style: TextStyle(fontSize: 18,
                          fontWeight: FontWeight.w700))))
                : currentQ < quiz.questions.length - 1
                  ? SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: () => _nextQuestion(currentQ),
                        child: const Text('Question suivante ?')))
                  : SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success),
                        onPressed: () {
                          FirebaseFirestore.instance
                            .collection('sessions').doc(sessionId)
                            .update({'status': 'ended'});
                          Navigator.pop(context);
                        },
                        child: const Text('Terminer & Voir résultats'))),
            ),
          ]);
        },
      ),
    );
  }

  void _showQR(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Scanner pour rejoindre',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 16),
            QrImageView(data: code, size: 220,
              version: QrVersions.auto,
              backgroundColor: Colors.white),
            const SizedBox(height: 12),
            Text(code, style: const TextStyle(
              fontSize: 32, fontWeight: FontWeight.w900,
              color: AppColors.primary, letterSpacing: 6)),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
          ]),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({required this.icon,
    required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(color: color,
        fontWeight: FontWeight.w600, fontSize: 13)),
    ]);
  }
}
