import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../models/quiz_model.dart';

class CreateQuizScreen extends StatefulWidget {
  final QuizModel? editQuiz;
  final String? editDocId;
  const CreateQuizScreen({super.key,
    this.editQuiz, this.editDocId});
  @override
  State<CreateQuizScreen> createState() =>
    _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  final List<QuestionModel> _questions = [];
  bool _saving = false;
  bool get _isEdit => widget.editQuiz != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _titleCtrl.text = widget.editQuiz!.title;
      _descCtrl.text  = widget.editQuiz!.description;
      _questions.addAll(widget.editQuiz!.questions);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute un titre !')));
      return;
    }
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoute au moins une question !')));
      return;
    }
    setState(() => _saving = true);
    final uid = context.read<AuthService>().currentUser!.uid;
    final data = {
      'title': _titleCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'creatorId': uid,
      'questions':
        _questions.map((q) => q.toMap()).toList(),
    };
    if (_isEdit) {
      await FirebaseFirestore.instance
        .collection('quizzes').doc(widget.editDocId)
        .update(data);
    } else {
      final id = const Uuid().v4();
      await FirebaseFirestore.instance
        .collection('quizzes').doc(id)
        .set({...data, 'id': id,
          'createdAt': FieldValue.serverTimestamp()});
    }
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
          ? 'Quiz modifié !' : 'Quiz sauvegardé !'),
        backgroundColor: AppColors.success));
    }
  }

  void _addQuestion() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuestionEditor(
        onSave: (q) => setState(() => _questions.add(q))));
  }

  void _editQuestion(int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuestionEditor(
        existing: _questions[index],
        onSave: (q) =>
          setState(() => _questions[index] = q)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context)),
        title: Text(_isEdit ? 'Modifier le Quiz'
          : 'Créer un Quiz',
          style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
              ? const SizedBox(width: 16, height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.save_rounded,
                  color: Colors.white),
            label: const Text('Sauver',
              style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w600))),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Ajouter question',
          style: TextStyle(color: Colors.white,
            fontWeight: FontWeight.w600))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Titre
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Titre du Quiz *',
              prefixIcon: Icon(Icons.title_rounded))),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Description (optionnel)',
              prefixIcon: Icon(Icons.description_rounded))),
          const SizedBox(height: 20),

          // Compteur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_questions.length} question'
                '${_questions.length != 1 ? "s" : ""}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark, fontSize: 15)),
              if (_questions.isNotEmpty)
                TextButton.icon(
                  onPressed: _addQuestion,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Ajouter')),
            ],
          ),
          const SizedBox(height: 10),

          if (_questions.isEmpty)
            Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey.shade200)),
              child: Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.help_outline_rounded,
                    size: 44,
                    color: AppColors.primary.withValues(
                      alpha: 0.3)),
                  const SizedBox(height: 8),
                  const Text('Aucune question',
                    style: TextStyle(
                      color: AppColors.textMuted)),
                ])))
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _questions.length,
              onReorder: (o, n) {
                setState(() {
                  if (n > o) n--;
                  final q = _questions.removeAt(o);
                  _questions.insert(n, q);
                });
              },
              itemBuilder: (_, i) {
                final q = _questions[i];
                return Container(
                  key: ValueKey(q.id),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(
                      color: Colors.black.withValues(
                        alpha: 0.05),
                      blurRadius: 6)]),
                  child: Row(children: [
                    Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8)),
                      child: Center(child: Text('${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13)))),
                    const SizedBox(width: 10),
                    Expanded(child: Column(
                      crossAxisAlignment:
                        CrossAxisAlignment.start,
                      children: [
                        Text(q.text,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                            fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                        Text(
                          '${q.options.length} options · '
                          '${q.timeSeconds}s · ${q.points}pts',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11)),
                      ])),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded,
                        color: AppColors.primary, size: 18),
                      onPressed: () => _editQuestion(i)),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red, size: 18),
                      onPressed: () => setState(
                        () => _questions.removeAt(i))),
                    const Icon(Icons.drag_handle_rounded,
                      color: AppColors.textMuted, size: 18),
                  ]));
              }),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _QuestionEditor extends StatefulWidget {
  final Function(QuestionModel) onSave;
  final QuestionModel? existing;
  const _QuestionEditor({required this.onSave, this.existing});
  @override
  State<_QuestionEditor> createState() =>
    _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  final _qCtrl = TextEditingController();
  late List<TextEditingController> _optCtrls;
  int _correct = 0;
  int _time    = 30;
  int _points  = 100;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _qCtrl.text = ex?.text ?? '';
    _optCtrls   = List.generate(4, (i) =>
      TextEditingController(
        text: ex != null && i < ex.options.length
          ? ex.options[i] : ''));
    _correct = ex?.correctIndex ?? 0;
    _time    = ex?.timeSeconds ?? 30;
    _points  = ex?.points ?? 100;
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    for (var c in _optCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24))),
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(children: [
        Container(width: 36, height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 14),
        Text(widget.existing != null
          ? 'Modifier la Question'
          : 'Nouvelle Question',
          style: const TextStyle(fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark)),
        const SizedBox(height: 14),
        Expanded(child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _qCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Question *',
                  prefixIcon: Icon(
                    Icons.help_outline_rounded))),
              const SizedBox(height: 16),
              const Text('Réponses (tape sur ✓ pour'
                ' marquer la bonne)',
                style: TextStyle(fontSize: 12,
                  color: AppColors.textMuted)),
              const SizedBox(height: 8),
              ...List.generate(4, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  GestureDetector(
                    onTap: () =>
                      setState(() => _correct = i),
                    child: AnimatedContainer(
                      duration:
                        const Duration(milliseconds: 200),
                      width: 34, height: 34,
                      decoration: BoxDecoration(
                        color: _correct == i
                          ? AppColors.optionColors[i]
                          : Colors.grey.shade100,
                        borderRadius:
                          BorderRadius.circular(10)),
                      child: Center(child: Text(
                        _correct == i ? '✓'
                          : ['A','B','C','D'][i],
                        style: TextStyle(
                          color: _correct == i
                            ? Colors.white
                            : Colors.grey.shade600,
                          fontWeight: FontWeight.w800))))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(
                    controller: _optCtrls[i],
                    decoration: InputDecoration(
                      labelText: 'Option '
                        '${['A','B','C','D'][i]}',
                      filled: true,
                      fillColor: _correct == i
                        ? AppColors.optionColors[i]
                          .withValues(alpha: 0.08)
                        : Colors.grey.shade50))),
                ]))),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment:
                    CrossAxisAlignment.start,
                  children: [
                    const Text('Temps',
                      style: TextStyle(fontSize: 12,
                        color: AppColors.textMuted)),
                    DropdownButtonFormField<int>(
                      initialValue: _time,
                      decoration: const InputDecoration(
                        contentPadding:
                          EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10)),
                      items: [10,20,30,45,60]
                        .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text('$t s')))
                        .toList(),
                      onChanged: (v) =>
                        setState(() => _time = v!)),
                  ])),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment:
                    CrossAxisAlignment.start,
                  children: [
                    const Text('Points',
                      style: TextStyle(fontSize: 12,
                        color: AppColors.textMuted)),
                    DropdownButtonFormField<int>(
                      initialValue: _points,
                      decoration: const InputDecoration(
                        contentPadding:
                          EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10)),
                      items: [50,100,200,500]
                        .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text('$p pts')))
                        .toList(),
                      onChanged: (v) =>
                        setState(() => _points = v!)),
                  ])),
              ]),
            ]))),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: () {
              if (_qCtrl.text.trim().isEmpty) return;
              widget.onSave(QuestionModel(
                id: widget.existing?.id
                  ?? const Uuid().v4(),
                text: _qCtrl.text.trim(),
                options: _optCtrls.map((c) =>
                  c.text.isEmpty ? 'Option' : c.text)
                  .toList(),
                correctIndex: _correct,
                timeSeconds: _time,
                points: _points));
              Navigator.pop(context);
            },
            child: Text(widget.existing != null
              ? 'Enregistrer les modifications'
              : 'Ajouter cette question',
              style: const TextStyle(fontSize: 15,
                fontWeight: FontWeight.w700)))),
      ]),
    );
  }
}
