import 'dart:math';

import 'question.dart';

/// Makes a fresh round of arithmetic questions for the Math Sprint deck.
///
/// The 2023 pitch had a math quiz with a number pad; this keeps the four
/// answer tiles but brings back the idea. Questions get harder as you go.
List<Question> mathRound(Random rng, {int count = 10}) => [
  for (var i = 0; i < count; i++) _question(rng, i * 4 ~/ count),
];

Question _question(Random rng, int level) {
  int r(int lo, int hi) => lo + rng.nextInt(hi - lo + 1);
  late String prompt;
  late int answer;
  switch (level) {
    case 0: // single digits
      final a = r(2, 9), b = r(2, 9);
      if (rng.nextBool()) {
        prompt = '$a + $b';
        answer = a + b;
      } else {
        prompt = '${a + b} − $b';
        answer = a;
      }
    case 1: // two digits
      final a = r(12, 89), b = r(11, 59);
      if (rng.nextBool()) {
        prompt = '$a + $b';
        answer = a + b;
      } else {
        prompt = '${a + b} − $b';
        answer = a;
      }
    case 2: // times tables
      final a = r(3, 12), b = r(3, 12);
      prompt = '$a × $b';
      answer = a * b;
    default: // division and mixed
      final a = r(3, 12), b = r(2, 9);
      if (rng.nextBool()) {
        prompt = '${a * b} ÷ $b';
        answer = a;
      } else {
        final c = r(2, 20);
        prompt = '$a × $b + $c';
        answer = a * b + c;
      }
  }

  // Wrong answers that look like real mistakes: off by one, two or ten.
  final options = <int>{answer};
  final nudges = [1, -1, 2, -2, 10, -10, 3, -3]..shuffle(rng);
  for (final n in nudges) {
    if (options.length == 4) break;
    if (answer + n > 0) options.add(answer + n);
  }
  final answers = options.map((n) => '$n').toList();
  return Question(prompt: '$prompt = ?', answers: answers, correct: 0);
}
