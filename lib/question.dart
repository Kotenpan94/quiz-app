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
