import 'package:material_ui/material_ui.dart';

import 'question.dart';
import 'question_store.dart';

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
    if (!_formKey.currentState!.validate()) return;
    // The quiz shuffles answers every round, so the right one is stored first.
    await widget.store.addQuestion(Question(
      prompt: _question.text.trim(),
      answers: _answerFields.map((c) => c.text.trim()).toList(),
      correct: 0,
    ));
    _clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Question saved. It will show up in your next quiz.'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _clear() {
    _formKey.currentState?.reset();
    _question.clear();
    for (final c in _answerFields) {
      c.clear();
    }
  }

  Widget _field(TextEditingController c, String label,
          String? Function(String?) validator) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextFormField(
          controller: c,
          validator: validator,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Write a question',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                _field(_question, 'Question', _required),
                const SizedBox(height: 8),
                const Text('Answers are shuffled when you play.'),
                _field(_correct, 'Correct answer',
                    (v) => _answerValidator(_correct, v)),
                for (var i = 0; i < _wrong.length; i++)
                  _field(_wrong[i], 'Wrong answer ${i + 1}',
                      (v) => _answerValidator(_wrong[i], v)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(onPressed: _save, child: const Text('Save')),
                    const SizedBox(width: 20),
                    OutlinedButton(
                        onPressed: _clear, child: const Text('Clear')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('My questions (${store.custom.length})',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (store.custom.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Nothing here yet.'),
            ),
          for (var i = 0; i < store.custom.length; i++)
            ListTile(
              title: Text(store.custom[i].prompt),
              subtitle: Text('Answer: ${store.custom[i].correctAnswer}'),
              trailing: IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => store.deleteQuestion(i),
              ),
            ),
        ],
      ),
    );
  }
}
