import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_app/main.dart';
import 'package:quiz_app/math.dart';
import 'package:quiz_app/question.dart';
import 'package:quiz_app/question_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QuestionStore> _loadedStore() async {
  final store = QuestionStore();
  await store.load();
  return store;
}

/// Asset loading needs real async, which testWidgets' fake clock doesn't run.
Future<QuestionStore> _storeIn(WidgetTester tester) async =>
    (await tester.runAsync(_loadedStore))!;

Future<void> _pumpApp(WidgetTester tester, QuestionStore store) async {
  // A phone-sized screen.
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: HomePage(store: store)));
  await tester.pumpAndSettle();
}

/// The right and a wrong answer for whatever question is on screen.
(String, String) _answersOnScreen(WidgetTester tester, QuestionStore store) {
  final all = store.decks.expand((d) => d.questions);
  for (final q in all) {
    if (find.text(q.prompt).evaluate().isNotEmpty) {
      return (
        q.correctAnswer,
        q.answers.firstWhere((a) => a != q.correctAnswer),
      );
    }
  }
  throw StateError('no known question on screen');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Question round-trips through JSON and reads the old map format', () {
    const q = Question(prompt: 'P', answers: ['a', 'b', 'c'], correct: 2);
    final back = Question.fromJson(q.toJson());
    expect(back.prompt, 'P');
    expect(back.correctAnswer, 'c');

    final old = Question.fromJson({
      'question': 'Old',
      'answers': {'x': false, 'y': true},
    });
    expect(old.correctAnswer, 'y');
  });

  test('built-in decks load, and own decks survive a reload', () async {
    final store = await _loadedStore();
    expect(store.builtIn.map((d) => d.name), [
      "Gabe's Trivia",
      'About Gabe',
      'Math Sprint',
    ]);
    final deck = await store.createDeck('Spanish');
    await store.addQuestion(
      deck,
      const Question(prompt: 'Hola?', answers: ['Hello', 'Bye'], correct: 0),
    );
    await store.recordScore(deck.id, 1, 1);

    final reloaded = await _loadedStore();
    expect(reloaded.mine.single.name, 'Spanish');
    expect(reloaded.mine.single.questions.single.prompt, 'Hola?');
    expect(reloaded.score(deck.id).best, 1);

    final at = await reloaded.deleteDeck(reloaded.mine.single);
    expect((await _loadedStore()).mine, isEmpty);
    await reloaded.restoreDeck(deck, at);
    expect((await _loadedStore()).mine.single.name, 'Spanish');
  });

  test(
    'questions saved before decks existed move into "My questions"',
    () async {
      SharedPreferences.setMockInitialValues({
        'customQuestions': jsonEncode([
          {
            'question': 'Old one?',
            'answers': ['a', 'b'],
            'correct': 0,
          },
        ]),
      });
      final store = await _loadedStore();
      expect(store.mine.single.name, 'My questions');
      expect(store.mine.single.questions.single.prompt, 'Old one?');
      expect((await _loadedStore()).mine.length, 1); // migrated only once
    },
  );

  test('best score is compared by percentage', () async {
    final store = await _loadedStore();
    expect(await store.recordScore('trivia', 5, 10), isTrue);
    expect(await store.recordScore('trivia', 4, 10), isFalse);
    expect(await store.recordScore('trivia', 3, 5), isTrue);
    expect(store.score('trivia').last, 3);
  });

  test('math rounds have 10 unique-answer questions with a right answer', () {
    final round = mathRound(Random(1));
    expect(round, hasLength(10));
    for (final q in round) {
      expect(q.answers.toSet(), hasLength(4));
      final expr = q.prompt.replaceAll(' = ?', '');
      expect(_eval(expr), int.parse(q.correctAnswer), reason: expr);
    }
  });

  testWidgets('only the first answer counts, and the quiz ends on results', (
    tester,
  ) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);
    await tester.tap(find.text("Play Gabe's Trivia"));
    await tester.pumpAndSettle();
    final total = store.deck('trivia')!.questions.length;
    expect(find.text('QUESTION 1 / $total'), findsOneWidget);

    // Tap the right answer three times: still one point.
    final (right, _) = _answersOnScreen(tester, store);
    await tester.tap(find.text(right));
    await tester.tap(find.text(right), warnIfMissed: false);
    await tester.tap(find.text(right), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Correct!'), findsOneWidget);
    expect(find.bySemanticsLabel('Score 1'), findsOneWidget);

    // Miss every other question on purpose.
    for (var i = 1; i < total; i++) {
      await tester.tap(find.text('Next question'));
      await tester.pumpAndSettle();
      final (right, wrong) = _answersOnScreen(tester, store);
      await tester.tap(find.text(wrong));
      await tester.pump();
      expect(find.text('Not quite. It was $right.'), findsOneWidget);
    }
    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();
    expect(find.text("GABE'S TRIVIA"), findsOneWidget);
    expect(find.text('REVIEW · ${total - 1} MISSED'), findsOneWidget);
    expect(store.score('trivia').best, 1);
  });

  testWidgets('Next stays disabled until an answer is picked', (tester) async {
    await _pumpApp(tester, await _storeIn(tester));
    await tester.tap(find.text("Play Gabe's Trivia"));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Pick an answer'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('with the timer on, running out of time counts as a miss', (
    tester,
  ) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);
    await tester.tap(find.text('Timer'));
    await tester.pump();
    expect(store.timer, isTrue);
    await tester.tap(find.text("Play Gabe's Trivia"));
    await tester.pumpAndSettle();
    expect(find.text('20s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    expect(find.textContaining("Time's up!"), findsOneWidget);
    expect(find.text('Next question'), findsOneWidget);
    await tester.tap(find.byTooltip('Quit quiz'));
    await tester.pumpAndSettle();
  });

  testWidgets('Math Sprint plays ten generated questions', (tester) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);
    await tester.tap(find.text('Math Sprint'));
    await tester.pump();
    await tester.tap(find.text('Play Math Sprint'));
    await tester.pumpAndSettle();
    expect(find.text('QUESTION 1 / 10'), findsOneWidget);
    expect(find.textContaining('= ?'), findsOneWidget);
  });

  testWidgets('make a deck, add, edit and delete questions, then play it', (
    tester,
  ) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Colors');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR DECK'), findsOneWidget);

    // Empty form shows errors; duplicate answers are caught.
    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add question').last);
    await tester.pump();
    expect(find.text('Please enter something!'), findsNWidgets(5));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Best color?');
    await tester.enterText(fields.at(1), 'Purple');
    await tester.enterText(fields.at(2), 'Red');
    await tester.enterText(fields.at(3), 'Red');
    await tester.enterText(fields.at(4), 'Blue');
    await tester.pump();
    expect(find.text('Each answer must be different.'), findsNWidgets(2));
    await tester.enterText(fields.at(3), 'Green');
    await tester.tap(find.text('Add question').last);
    await tester.pumpAndSettle();
    final deck = store.mine.single;
    expect(deck.questions.single.correctAnswer, 'Purple');

    // Edit it.
    await tester.tap(find.text('Best color?'));
    await tester.pumpAndSettle();
    expect(find.text('EDIT QUESTION'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Favorite color?');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(deck.questions.single.prompt, 'Favorite color?');
    expect(deck.questions.single.answers, ['Purple', 'Red', 'Green', 'Blue']);

    // Delete, then undo.
    await tester.tap(find.byTooltip('Delete question'));
    await tester.pumpAndSettle();
    expect(deck.questions, isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(deck.questions.single.prompt, 'Favorite color?');

    // Play it from the editor.
    await tester.tap(find.widgetWithText(FilledButton, 'Play'));
    await tester.pumpAndSettle();
    expect(store.selected.id, deck.id);
    expect(find.text('Play Colors'), findsOneWidget);
  });
}

/// Tiny evaluator for the math deck's "a op b [+ c]" prompts.
int _eval(String expr) {
  final t = expr.split(' ');
  int apply(int a, String op, int b) => switch (op) {
    '+' => a + b,
    '−' => a - b,
    '×' => a * b,
    '÷' => a ~/ b,
    _ => throw ArgumentError(op),
  };
  var v = apply(int.parse(t[0]), t[1], int.parse(t[2]));
  if (t.length == 5) v = apply(v, t[3], int.parse(t[4]));
  return v;
}
