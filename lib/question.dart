/// One multiple-choice question.
///
/// Stored as plain JSON: `{"question": "...", "answers": ["a", "b"], "correct": 0}`.
/// The original app kept answers in a `{answer: isCorrect}` map, which lost any
/// duplicate answers and could not be written back to disk, so this uses a list
/// plus the index of the right answer.
class Question {
  const Question({
    required this.prompt,
    required this.answers,
    required this.correct,
  });

  final String prompt;
  final List<String> answers;
  final int correct;

  String get correctAnswer => answers[correct];

  factory Question.fromJson(Map<String, dynamic> json) {
    final raw = json['answers'];
    // Older saves used the {answer: true/false} map shape. Accept both.
    if (raw is Map) {
      final answers = raw.keys.map((k) => k.toString()).toList();
      final correct = raw.values.toList().indexWhere((v) => v == true);
      return Question(
        prompt: json['question'] as String,
        answers: answers,
        correct: correct < 0 ? 0 : correct,
      );
    }
    return Question(
      prompt: json['question'] as String,
      answers: (raw as List).map((a) => a.toString()).toList(),
      correct: json['correct'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'question': prompt,
    'answers': answers,
    'correct': correct,
  };
}

/// A named set of questions. Built-in decks ship with the app and can't be
/// edited; the player's own decks are saved on the device.
class Deck {
  Deck({
    required this.id,
    required this.name,
    this.description = '',
    List<Question>? questions,
    this.builtIn = false,
    this.math = false,
  }) : questions = questions ?? [];

  final String id;
  String name;
  final String description;
  final List<Question> questions;
  final bool builtIn;

  /// The Math Sprint deck makes fresh questions every round (see math.dart).
  final bool math;

  bool get editable => !builtIn;

  factory Deck.fromJson(Map<String, dynamic> json, {bool builtIn = false}) =>
      Deck(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        builtIn: builtIn,
        questions: (json['questions'] as List)
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'questions': questions.map((q) => q.toJson()).toList(),
  };
}
