class QuestionModel {
  final String id, text, type;
  final List<String> options;
  final int correctIndex, timeSeconds, points;

  QuestionModel({
    required this.id, required this.text,
    this.type = 'mcq',
    required this.options, required this.correctIndex,
    this.timeSeconds = 30, this.points = 100,
  });

  factory QuestionModel.fromMap(Map<String, dynamic> m) => QuestionModel(
    id: m['id'] ?? '', text: m['text'] ?? '',
    type: m['type'] ?? 'mcq',
    options: List<String>.from(m['options'] ?? []),
    correctIndex: m['correctIndex'] ?? 0,
    timeSeconds: m['timeSeconds'] ?? 30,
    points: m['points'] ?? 100,
  );

  Map<String, dynamic> toMap() => {
    'id': id, 'text': text, 'type': type,
    'options': options, 'correctIndex': correctIndex,
    'timeSeconds': timeSeconds, 'points': points,
  };
}

class QuizModel {
  final String id, title, description, creatorId;
  final List<QuestionModel> questions;
  final DateTime? createdAt;

  QuizModel({
    required this.id, required this.title,
    this.description = '', required this.creatorId,
    required this.questions, this.createdAt,
  });

  factory QuizModel.fromMap(Map<String, dynamic> m) => QuizModel(
    id: m['id'] ?? '', title: m['title'] ?? '',
    description: m['description'] ?? '',
    creatorId: m['creatorId'] ?? '',
    questions: (m['questions'] as List? ?? [])
      .map((q) => QuestionModel.fromMap(q)).toList(),
  );

  Map<String, dynamic> toMap() => {
    'id': id, 'title': title, 'description': description,
    'creatorId': creatorId,
    'questions': questions.map((q) => q.toMap()).toList(),
  };
}
