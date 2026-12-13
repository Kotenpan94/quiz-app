import 'package:material_ui/material_ui.dart';

import 'question.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens a sheet to write a new question or edit one. Returns the saved
/// question, or null if the sheet was closed.
Future<Question?> showQuestionForm(BuildContext context, {Question? initial}) {
  return showModalBottomSheet<Question>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      // Keep the form above the on-screen keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _QuestionForm(initial: initial),
    ),
  );
}

class _QuestionForm extends StatefulWidget {
  const _QuestionForm({this.initial});
  final Question? initial;

  @override
  State<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<_QuestionForm> {
  final _formKey = GlobalKey<FormState>();
  late final _question = TextEditingController(text: widget.initial?.prompt);
  late final _correct = TextEditingController(
    text: widget.initial?.correctAnswer,
  );
  late final _wrong = List.generate(3, (i) {
    final q = widget.initial;
    final wrongs = q == null
        ? <String>[]
        : [
            for (var j = 0; j < q.answers.length; j++)
              if (j != q.correct) q.answers[j],
          ];
    return TextEditingController(text: i < wrongs.length ? wrongs[i] : null);
  });
  bool _tried = false; // show errors live only after the first save attempt

  List<TextEditingController> get _answerFields => [_correct, ..._wrong];

  @override
  void dispose() {
    _question.dispose();
    for (final c in _answerFields) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? 'Please enter something!'
      : null;

  String? _answerValidator(TextEditingController field, String? value) {
    final empty = _required(value);
    if (empty != null) return empty;
    final text = value!.trim().toLowerCase();
    final dupes = _answerFields.where(
      (c) => c != field && c.text.trim().toLowerCase() == text,
    );
    return dupes.isEmpty ? null : 'Each answer must be different.';
  }

  void _save() {
    setState(() => _tried = true);
    if (!_formKey.currentState!.validate()) return;
    // The quiz shuffles answers every round, so the right one is stored first.
    Navigator.pop(
      context,
      Question(
        prompt: _question.text.trim(),
        answers: _answerFields.map((c) => c.text.trim()).toList(),
        correct: 0,
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    String? Function(String?) validator, {
    Widget? icon,
    int maxLines = 1,
    bool autofocus = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: c,
      validator: validator,
      autofocus: autofocus,
      maxLines: maxLines,
      minLines: 1,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      decoration: InputDecoration(labelText: label, prefixIcon: icon),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Form(
        key: _formKey,
        autovalidateMode: _tried
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              editing ? 'EDIT QUESTION' : 'NEW QUESTION',
              style: Night.eyebrow(),
            ),
            const SizedBox(height: 14),
            _field(
              _question,
              'Question',
              _required,
              maxLines: 3,
              autofocus: !editing,
            ),
            const SizedBox(height: 4),
            Text(
              'ANSWERS · SHUFFLED WHEN YOU PLAY',
              style: Night.eyebrow(Night.muted),
            ),
            const SizedBox(height: 10),
            _field(
              _correct,
              'Correct answer',
              (v) => _answerValidator(_correct, v),
              icon: const Icon(
                Icons.check_circle_outline_rounded,
                color: Night.good,
              ),
            ),
            for (var i = 0; i < _wrong.length; i++)
              _field(
                _wrong[i],
                'Wrong answer ${i + 1}',
                (v) => _answerValidator(_wrong[i], v),
                icon: const Icon(Icons.highlight_off_rounded, color: Night.bad),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _save,
              style: bigButton,
              icon: Icon(editing ? Icons.check_rounded : Icons.add_rounded),
              label: Text(editing ? 'Save changes' : 'Add question'),
            ),
          ],
        ),
      ),
    );
  }
}
