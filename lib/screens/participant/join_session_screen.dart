import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../widgets/common/logout_button.dart';

class JoinSessionScreen extends StatefulWidget {
  const JoinSessionScreen({super.key});
  @override
  State<JoinSessionScreen> createState() => _JoinSessionScreenState();
}

class _JoinSessionScreenState extends State<JoinSessionScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() { _codeCtrl.dispose(); super.dispose(); }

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
      .limit(1).get();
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
        'name': name, 'score': 0,
        'joinedAt': FieldValue.serverTimestamp()}});
    if (mounted) Navigator.push(context,
      MaterialPageRoute(builder: (_) => PlayScreen(sessionId: sessionId)));
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthService>().userData?['name'] ?? '';
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: Navigator.canPop(context)
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textDark),
              onPressed: () => Navigator.pop(context))
          : null,
        title: const Text('Rejoindre une Session',
          style: TextStyle(fontWeight: FontWeight.w700,
            color: AppColors.textDark)),
        actions: const [LogoutButton()]),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text('Salut $name ! 🎮',
              style: const TextStyle(fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark)),
            const SizedBox(height: 8),
            const Text('Entre le code de la session',
              style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 40),
            TextField(
              controller: _codeCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center, maxLength: 6,
              style: const TextStyle(fontSize: 32,
                fontWeight: FontWeight.w900, letterSpacing: 8,
                color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: '000000',
                hintStyle: TextStyle(
                  color: Colors.grey.shade300, letterSpacing: 8),
                counterText: '',
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.primary, width: 2)))),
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
                  Expanded(child: Text(_error!,
                    style: const TextStyle(color: Colors.red))),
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
                  style: TextStyle(fontSize: 18,
                    fontWeight: FontWeight.w600)))),
          ])));
  }
}

// ═══════════════════════════════════════════════
// PLAY SCREEN — Affiche résultats immédiatement
// ═══════════════════════════════════════════════
class PlayScreen extends StatefulWidget {
  final String sessionId;
  const PlayScreen({super.key, required this.sessionId});
  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  int? _selected;
  bool _answered = false;
  int _lastQ = -1;
  int _myScore = 0;
  int _correctCount = 0;
  int _totalAnswered = 0;

  Future<void> _answer(int index, Map data) async {
    if (_answered) return;
    final questions = data['questions'] as List;
    final currentQ  = data['currentQuestion'] as int;
    final q         = questions[currentQ];
    final correct   = q['correctIndex'] as int;
    final uid       = context.read<AuthService>().currentUser!.uid;
    final pts       = index == correct ? (q['points'] as int? ?? 100) : 0;

    setState(() {
      _selected = index;
      _answered = true;
      _totalAnswered++;
      if (index == correct) {
        _correctCount++;
        _myScore += pts;
      }
    });

    await FirebaseFirestore.instance
      .collection('sessions').doc(widget.sessionId)
      .update({
        'answers.$uid': {'choice': index, 'correct': index == correct},
        'participants.$uid.score': FieldValue.increment(pts)});

    // Si c'est la dernière question → afficher résultats perso
    final isLast = currentQ == questions.length - 1;
    if (isLast && mounted) {
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => MyResultsScreen(
            sessionId: widget.sessionId,
            myScore: _myScore,
            correctCount: _correctCount,
            totalQuestions: questions.length)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text('En jeu 🎮',
          style: TextStyle(fontWeight: FontWeight.w700)),
        actions: const [LogoutButton()]),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
          .collection('sessions').doc(widget.sessionId).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(
            child: CircularProgressIndicator(color: AppColors.primary));

          final data     = snap.data!.data() as Map<String, dynamic>;
          final status   = data['status'] as String;
          final currentQ = data['currentQuestion'] as int;

          // Session terminée par le présentateur
          if (status == 'ended') {
            return _FullEndScreen(
              data: data,
              myScore: _myScore,
              correctCount: _correctCount);
          }

          // Attente
          if (status == 'waiting' || currentQ == -1) {
            return Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.hourglass_empty_rounded,
                  color: AppColors.primary, size: 60),
                const SizedBox(height: 16),
                const Text('En attente du présentateur...',
                  style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 12),
                const CircularProgressIndicator(color: AppColors.primary),
              ]));
          }

          final questions = data['questions'] as List;

          // Reset si nouvelle question
          if (currentQ != _lastQ) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {
                _lastQ    = currentQ;
                _selected = null;
                _answered = false;
              });
            });
          }

          final q       = questions[currentQ];
          final options = List<String>.from(q['options']);
          final correct = q['correctIndex'] as int;
          final isLast  = currentQ == questions.length - 1;

          return SafeArea(child: Column(children: [
            // Progress bar
            Container(
              height: 4,
              child: LinearProgressIndicator(
                value: (currentQ + 1) / questions.length,
                backgroundColor: Colors.white12,
                color: AppColors.primary)),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Score
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      const Icon(Icons.star_rounded,
                        color: AppColors.gold, size: 16),
                      const SizedBox(width: 4),
                      Text('$_myScore pts',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
                    ])),
                  // Question counter
                  Text('Q${currentQ + 1}/${questions.length}',
                    style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 14)),
                  // Timer
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(20)),
                    child: Text('${q['timeSeconds']}s ⏱',
                      style: const TextStyle(color: Colors.white))),
                ])),

            // Question
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(20)),
                child: Text(q['text'],
                  style: const TextStyle(color: Colors.white,
                    fontSize: 20, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center))),

            const SizedBox(height: 16),

            // Options
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12, mainAxisSpacing: 12,
                children: List.generate(options.length, (i) {
                  Color bg = AppColors.optionColors[i];
                  if (_answered) {
                    if (i == correct) bg = AppColors.success;
                    else if (i == _selected) bg = AppColors.error;
                    else bg = AppColors.optionColors[i]
                      .withValues(alpha: 0.3);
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
                      child: Center(child: Padding(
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
                          ])))));
                })))),

            // Feedback réponse
            if (_answered)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(14),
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
                          ? '✓ Bonne réponse ! +${q['points']} pts'
                          : '✗ Mauvaise réponse',
                        style: TextStyle(
                          color: _selected == correct
                            ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600)),
                      if (isLast && _answered) ...[
                        const SizedBox(width: 8),
                        const Text('→ Résultats...',
                          style: TextStyle(
                            color: Colors.white70, fontSize: 12)),
                      ],
                    ]))),
            const SizedBox(height: 8),
          ]));
        }));
  }
}

// ═══════════════════════════════════════════════
// RÉSULTATS PERSO — Affichés immédiatement
// ═══════════════════════════════════════════════
class MyResultsScreen extends StatelessWidget {
  final String sessionId;
  final int myScore, correctCount, totalQuestions;
  const MyResultsScreen({
    super.key,
    required this.sessionId,
    required this.myScore,
    required this.correctCount,
    required this.totalQuestions});

  @override
  Widget build(BuildContext context) {
    final pct = totalQuestions > 0
      ? (correctCount / totalQuestions * 100).round() : 0;
    final emoji = pct >= 80 ? '🏆' : pct >= 50 ? '👍' : '💪';
    final msg   = pct >= 80 ? 'Excellent !'
      : pct >= 50 ? 'Bien joué !' : 'Continue à t\'entraîner !';

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text('Mes Résultats',
          style: TextStyle(fontWeight: FontWeight.w700)),
        actions: const [LogoutButton()]),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const SizedBox(height: 20),

            // Score principal
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF48CAE4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24)),
              child: Column(children: [
                Text(emoji, style: const TextStyle(fontSize: 60)),
                const SizedBox(height: 12),
                Text(msg, style: const TextStyle(
                  color: Colors.white, fontSize: 22,
                  fontWeight: FontWeight.w800)),
                const SizedBox(height: 20),
                Text('$myScore', style: const TextStyle(
                  color: Colors.white, fontSize: 64,
                  fontWeight: FontWeight.w900)),
                const Text('points',
                  style: TextStyle(color: Colors.white70,
                    fontSize: 18)),
              ])),

            const SizedBox(height: 20),

            // Stats détaillées
            Row(children: [
              Expanded(child: _StatCard(
                icon: Icons.check_circle_rounded,
                color: AppColors.success,
                value: '$correctCount',
                label: 'Bonnes\nréponses')),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(
                icon: Icons.cancel_rounded,
                color: AppColors.error,
                value: '${totalQuestions - correctCount}',
                label: 'Mauvaises\nréponses')),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(
                icon: Icons.percent_rounded,
                color: AppColors.gold,
                value: '$pct%',
                label: 'Score\n%')),
            ]),

            const SizedBox(height: 20),

            // Classement en temps réel
            const Text('Classement en direct',
              style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 12),

            Expanded(child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                .collection('sessions').doc(sessionId).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary));
                final data = snap.data!.data() as Map<String, dynamic>;
                final participants =
                  (data['participants'] as Map?) ?? {};
                final sorted = participants.entries.toList()
                  ..sort((a, b) =>
                    (b.value['score'] as int)
                      .compareTo(a.value['score'] as int));
                final myUid = context
                  .read<AuthService>().currentUser?.uid;

                return ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (ctx, i) {
                    final entry = sorted[i];
                    final isMe  = entry.key == myUid;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isMe
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : AppColors.cardDark,
                        borderRadius: BorderRadius.circular(12),
                        border: isMe ? Border.all(
                          color: AppColors.primary, width: 2) : null),
                      child: Row(children: [
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: i == 0
                              ? AppColors.gold
                              : i == 1
                                ? Colors.grey.shade400
                                : i == 2
                                  ? const Color(0xFFCD7F32)
                                  : Colors.white12,
                            borderRadius: BorderRadius.circular(8)),
                          child: Center(child: Text('${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12)))),
                        const SizedBox(width: 12),
                        Expanded(child: Text(
                          '${entry.value['name'] ?? 'Joueur'}'
                          '${isMe ? ' (Toi)' : ''}',
                          style: TextStyle(
                            color: isMe
                              ? AppColors.primary : Colors.white,
                            fontWeight: isMe
                              ? FontWeight.w800 : FontWeight.w500))),
                        Text('${entry.value['score']} pts',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w800)),
                      ]));
                  });
              })),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.popUntil(
                  context, (r) => r.isFirst),
                icon: const Icon(Icons.home_rounded),
                label: const Text('Retour à l\'accueil',
                  style: TextStyle(fontSize: 16)))),
          ]))));
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _StatCard({required this.icon, required this.color,
    required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Column(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(
          color: color, fontSize: 22,
          fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(
          color: Colors.white70, fontSize: 11),
          textAlign: TextAlign.center),
      ]));
  }
}

class _FullEndScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final int myScore, correctCount;
  const _FullEndScreen({required this.data,
    required this.myScore, required this.correctCount});
  @override
  Widget build(BuildContext context) {
    final participants = (data['participants'] as Map?) ?? {};
    final sorted = participants.entries.toList()
      ..sort((a, b) => (b.value['score'] as int)
        .compareTo(a.value['score'] as int));
    final myUid = context.read<AuthService>().currentUser?.uid;
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text('Classement Final 🏆'),
        actions: const [LogoutButton()]),
      body: SafeArea(child: Column(children: [
        const SizedBox(height: 20),
        const Icon(Icons.emoji_events_rounded,
          color: AppColors.gold, size: 70),
        const SizedBox(height: 8),
        const Text('Quiz Terminé !',
          style: TextStyle(color: Colors.white,
            fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 20),
        Expanded(child: ListView.builder(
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
                border: isMe ? Border.all(
                  color: AppColors.primary, width: 2) : null),
              child: Row(children: [
                Text('${i + 1}.',
                  style: TextStyle(
                    color: i == 0 ? AppColors.gold : Colors.white70,
                    fontWeight: FontWeight.w800, fontSize: 18)),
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
              ]));
          })),
        Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.popUntil(
                context, (r) => r.isFirst),
              icon: const Icon(Icons.home_rounded),
              label: const Text('Retour à l\'accueil',
                style: TextStyle(fontSize: 16))))),
      ])));
  }
}
