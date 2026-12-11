import 'package:material_ui/material_ui.dart';

import 'question.dart';
import 'question_store.dart';
import 'theme.dart';
import 'widgets.dart';

class CreatePage extends StatefulWidget {
  const CreatePage({super.key, required this.store});

  final QuestionStore store;

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _question = TextEditingController();
  final _correct = TextEditingController();
  final _wrong = List.generate(3, (_) => TextEditingController());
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

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Please enter something!' : null;

  String? _answerValidator(TextEditingController field, String? value) {
    final empty = _required(value);
    if (empty != null) return empty;
    final text = value!.trim().toLowerCase();
    final dupes = _answerFields
        .where((c) => c != field && c.text.trim().toLowerCase() == text);
    return dupes.isEmpty ? null : 'Each answer must be different.';
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    if (!_formKey.currentState!.validate()) return;
    // The quiz shuffles answers every round, so the right one is stored first.
    await widget.store.addQuestion(Question(
      prompt: _question.text.trim(),
      answers: _answerFields.map((c) => c.text.trim()).toList(),
      correct: 0,
    ));
    _clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Question saved. It will show up in your next quiz.'),
    ));
  }

  void _clear() {
    _question.clear();
    for (final c in _answerFields) {
      c.clear();
    }
    setState(() => _tried = false);
    _formKey.currentState?.reset();
  }

  Future<void> _delete(int index) async {
    final removed = widget.store.custom[index];
    await widget.store.deleteQuestion(index);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Question deleted.'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: Night.accent,
          onPressed: () => widget.store.addQuestion(removed),
        ),
      ));
  }

  Widget _field(
    TextEditingController c,
    String label,
    String? Function(String?) validator, {
    Widget? icon,
    int maxLines = 1,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          validator: validator,
          maxLines: maxLines,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          textInputAction:
              maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
          decoration: InputDecoration(labelText: label, prefixIcon: icon),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const PageHeader(eyebrow: 'WRITE YOUR OWN', title: 'Create'),
          const SizedBox(height: 12),
          const Text(
            'Add questions to study from. They join the quiz, and the answers '
            'are shuffled every time you play.',
            style: TextStyle(color: Night.muted, height: 1.5, fontSize: 15),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Form(
              key: _formKey,
              autovalidateMode: _tried
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('QUESTION', style: Night.eyebrow(Night.muted)),
                  const SizedBox(height: 8),
                  _field(_question, 'Question', _required, maxLines: 3),
                  const SizedBox(height: 6),
                  Text('ANSWERS', style: Night.eyebrow(Night.muted)),
                  const SizedBox(height: 8),
                  _field(
                    _correct,
                    'Correct answer',
                    (v) => _answerValidator(_correct, v),
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        color: Night.good),
                  ),
                  for (var i = 0; i < _wrong.length; i++)
                    _field(
                      _wrong[i],
                      'Wrong answer ${i + 1}',
                      (v) => _answerValidator(_wrong[i], v),
                      icon: const Icon(Icons.highlight_off_rounded,
                          color: Night.bad),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _clear,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            side: const BorderSide(color: Night.line),
                            foregroundColor: Night.text,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: _save,
                          style: bigButton,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('MY QUESTIONS · ${store.custom.length}',
              style: Night.eyebrow(Night.muted)),
          const SizedBox(height: 10),
          if (store.custom.isEmpty)
            const Text('Nothing here yet. Your saved questions will show up here.',
                style: TextStyle(color: Night.muted)),
          for (var i = 0; i < store.custom.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.custom[i].prompt,
                              style: const TextStyle(
                                  fontVariations: Night.semibold,
                                  height: 1.4)),
                          const SizedBox(height: 4),
                          Text(
                            store.custom[i].correctAnswer,
                            style: const TextStyle(color: Night.good),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Night.muted),
                      onPressed: () => _delete(i),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
