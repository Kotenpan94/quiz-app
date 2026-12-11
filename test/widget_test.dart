import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_app/main.dart';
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
  await tester.pumpWidget(MaterialApp(home: HomePage(store: store)));
  await tester.pumpAndSettle();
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

  test('custom questions are saved and survive a reload', () async {
    final store = await _loadedStore();
    expect(store.builtIn, isNotEmpty);
    await store.addQuestion(
        const Question(prompt: 'Mine?', answers: ['y', 'n'], correct: 0));

    final reloaded = await _loadedStore();
    expect(reloaded.custom.single.prompt, 'Mine?');
    expect(reloaded.all.length, reloaded.builtIn.length + 1);

    await reloaded.deleteQuestion(0);
    expect((await _loadedStore()).custom, isEmpty);
  });

  testWidgets('only the first answer counts, and the quiz ends on a results screen',
      (tester) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);
    final total = store.all.length;
    expect(find.text('Question 1 of $total  ·  Score: 0'), findsOneWidget);

    // Tap the right answer three times: still one point.
    final right = store.all.first.correctAnswer;
    await tester.tap(find.text(right));
    await tester.tap(find.text(right));
    await tester.tap(find.text(right));
    await tester.pump();
    expect(find.text('Question 1 of $total  ·  Score: 1'), findsOneWidget);

    // Answer the rest with whatever is first on screen.
    for (var i = 1; i < total; i++) {
      await tester.tap(find.text('Next question'));
      await tester.pump();
      await tester.tap(find.text(store.all[i].answers.first));
      await tester.pump();
    }
    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();
    expect(find.text('Quiz complete!'), findsOneWidget);
    expect(store.lastTotal, total);
  });

  testWidgets('Next without an answer asks for one', (tester) async {
    await _pumpApp(tester, await _storeIn(tester));
    await tester.tap(find.text('Next question'));
    await tester.pump();
    expect(find.text('Please select an answer first.'), findsOneWidget);
  });

  testWidgets('Create validates, saves, and keeps the quiz tab alive',
      (tester) async {
    final store = await _storeIn(tester);
    await _pumpApp(tester, store);
    final first = store.all.first.correctAnswer;
    await tester.tap(find.text(first));
    await tester.pump();

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Please enter something!'), findsNWidgets(5));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Best color?');
    await tester.enterText(fields.at(1), 'Purple');
    await tester.enterText(fields.at(2), 'Red');
    await tester.enterText(fields.at(3), 'Red');
    await tester.enterText(fields.at(4), 'Blue');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Each answer must be different.'), findsNWidgets(2));

    await tester.enterText(fields.at(3), 'Green');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.custom.single.correctAnswer, 'Purple');
    expect(find.text('Best color?'), findsOneWidget);

    // Back on the quiz, the earlier pick is still there.
    await tester.tap(find.text('Game'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Score: 1'), findsOneWidget);
  });
}
