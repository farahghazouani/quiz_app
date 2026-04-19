import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';

class JoinSessionScreen extends StatefulWidget {
  const JoinSessionScreen({super.key});
  @override
  State<JoinSessionScreen> createState() => _JoinSessionScreenState();
}

class _JoinSessionScreenState extends State<JoinSessionScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _join() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Le code doit avoir 6 chiffres');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final snap = await FirebaseFirestore.instance
      .collection('sessions')
      .where('code', isEqualTo: code)
      .where('status', isEqualTo: 'waiting')
      .limit(1)
      .get();
    if (!mounted) return;
    if (snap.docs.isEmpty) {
      setState(() { _loading = false;
        _error = 'Session introuvable ou déjà terminée'; });
      return;
    }
    final sessionId = snap.docs.first.id;
    final uid  = context.read<AuthService>().currentUser!.uid;
    final name = context.read<AuthService>().userData?['name'] ?? 'Joueur';
    await FirebaseFirestore.instance
      .collection('sessions').doc(sessionId)
      .update({'participants.$uid': {
        'name': name, 'score': 0, 'joinedAt': FieldValue.serverTimestamp()
      }});
    if (mounted) {
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => PlayScreen(sessionId: sessionId)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final name = auth.userData?['name'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('QuizLive',
          style: TextStyle(fontWeight: FontWeight.w800,
            color: AppColors.textDark)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded,
              color: AppColors.textMuted),
            onPressed: () => auth.signOut()),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text('Salut $name ! 🎮',
              style: const TextStyle(fontSize: 26,
                fontWeight: FontWeight.w800, color: AppColors.textDark)),
            const SizedBox(height: 8),
            const Text('Entre le code pour rejoindre une session',
              style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 40),
            TextField(
              controller: _codeCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              style: const TextStyle(fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 8, color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: '000000',
                hintStyle: TextStyle(color: Colors.grey.shade300,
                  letterSpacing: 8),
                counterText: '',
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.primary, width: 2))),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200)),
                child: Row(children: [
                  const Icon(Icons.error_outline,
                    color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Text(_error!,
                    style: const TextStyle(color: Colors.red)),
                ])),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity, height: 56,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _join,
                icon: _loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.login_rounded),
                label: const Text('Rejoindre',
                  style: TextStyle(fontSize: 18)))),
          ],
        ),
      ),
    );
  }
}

class PlayScreen extends StatefulWidget {
  final String sessionId;
  const PlayScreen({super.key, required this.sessionId});
  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  int? _selected;
  bool _answered = false;

  void _answer(int index, Map data) async {
    if (_answered) return;
    setState(() { _selected = index; _answered = true; });
    final questions = data['questions'] as List;
    final currentQ  = data['currentQuestion'] as int;
    final q = questions[currentQ];
    final correct = q['correctIndex'] as int;
    final uid  = context.read<AuthService>().currentUser!.uid;
    final pts  = index == correct ? (q['points'] as int? ?? 100) : 0;
    await FirebaseFirestore.instance
      .collection('sessions').doc(widget.sessionId)
      .update({
        'answers.$uid': {'choice': index, 'correct': index == correct},
        'participants.$uid.score': FieldValue.increment(pts),
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
          .collection('sessions').doc(widget.sessionId).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(
              color: AppColors.primary));
          }
          final data = snap.data!.data() as Map<String, dynamic>;
          final status   = data['status'] as String;
          final currentQ = data['currentQuestion'] as int;

          if (status == 'ended') return _EndScreen(data: data);
          if (status == 'waiting' || currentQ == -1) {
            return Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.hourglass_empty_rounded,
                  color: AppColors.primary, size: 60),
                const SizedBox(height: 16),
                const Text('En attente du présentateur...',
                  style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 8),
                const CircularProgressIndicator(color: AppColors.primary),
              ],
            ));
          }

          final questions = data['questions'] as List;
          if (currentQ >= questions.length) return _EndScreen(data: data);
          final q       = questions[currentQ];
          final options = List<String>.from(q['options']);
          final correct = q['correctIndex'] as int;

          if (currentQ != (data['_lastQ'] ?? currentQ)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() { _selected = null; _answered = false; });
            });
          }

          return SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Q${currentQ + 1}/${questions.length}',
                      style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 14)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(20)),
                      child: Text('${q['timeSeconds']}s ⏱',
                        style: const TextStyle(color: Colors.white))),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardDark,
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(q['text'],
                    style: const TextStyle(color: Colors.white,
                      fontSize: 20, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    children: List.generate(options.length, (i) {
                      Color bg = AppColors.optionColors[i];
                      if (_answered) {
                        bg = i == correct
                          ? AppColors.success
                          : (i == _selected
                              ? AppColors.error
                              : AppColors.optionColors[i].withValues(alpha: 0.3));
                      }
                      return GestureDetector(
                        onTap: _answered ? null : () => _answer(i, data),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(16),
                            border: _selected == i
                              ? Border.all(color: Colors.white, width: 3)
                              : null),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(['A','B','C','D'][i],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20)),
                                  const SizedBox(height: 8),
                                  Text(options[i],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600),
                                    textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              if (_answered)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _selected == correct
                        ? AppColors.success.withValues(alpha: 0.2)
                        : AppColors.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _selected == correct
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                          color: _selected == correct
                            ? AppColors.success : AppColors.error),
                        const SizedBox(width: 8),
                        Text(
                          _selected == correct
                            ? 'Bonne réponse ! +${q['points']} pts'
                            : 'Mauvaise réponse 😢',
                          style: TextStyle(
                            color: _selected == correct
                              ? AppColors.success : AppColors.error,
                            fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ]),
          );
        },
      ),
    );
  }
}

class _EndScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const _EndScreen({required this.data});

  @override
  Widget build(BuildContext context) {
    final participants = data['participants'] as Map? ?? {};
    final sorted = participants.entries.toList()
      ..sort((a, b) =>
        (b.value['score'] as int).compareTo(a.value['score'] as int));
    final myUid = context.read<AuthService>().currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 30),
          const Icon(Icons.emoji_events_rounded,
            color: AppColors.gold, size: 80),
          const SizedBox(height: 12),
          const Text('Quiz Terminé !',
            style: TextStyle(color: Colors.white,
              fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: sorted.length,
              itemBuilder: (ctx, i) {
                final entry = sorted[i];
                final isMe  = entry.key == myUid;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isMe
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: isMe
                      ? Border.all(color: AppColors.primary, width: 2)
                      : null),
                  child: Row(children: [
                    Text('${i + 1}.',
                      style: TextStyle(
                        color: i == 0 ? AppColors.gold : Colors.white70,
                        fontWeight: FontWeight.w800,
                        fontSize: 18)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(
                      entry.value['name'] ?? 'Joueur',
                      style: TextStyle(
                        color: isMe ? AppColors.primary : Colors.white,
                        fontWeight: FontWeight.w600))),
                    Text('${entry.value['score']} pts',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w800)),
                  ]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.popUntil(
                  context, (r) => r.isFirst),
                child: const Text('Retour à l\'accueil')))),
        ]),
      ),
    );
  }
}
