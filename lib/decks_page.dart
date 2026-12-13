import 'package:material_ui/material_ui.dart';

import 'question.dart';
import 'question_form.dart';
import 'question_store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Asks for a deck name. Returns the trimmed name, or null if cancelled.
Future<String?> askDeckName(BuildContext context, {String? initial}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _DeckNameDialog(initial: initial),
    );

class _DeckNameDialog extends StatefulWidget {
  const _DeckNameDialog({this.initial});
  final String? initial;

  @override
  State<_DeckNameDialog> createState() => _DeckNameDialogState();
}

class _DeckNameDialogState extends State<_DeckNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.initial == null;
    return AlertDialog(
      backgroundColor: Night.surface,
      title: Text(
        creating ? 'New deck' : 'Rename deck',
        style: const TextStyle(
          fontFamily: Night.display,
          fontVariations: Night.bold,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Deck name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(creating ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}

/// The Create tab: the player's own decks.
class DecksPage extends StatelessWidget {
  const DecksPage({super.key, required this.store, required this.onPlay});

  final QuestionStore store;
  final void Function(Deck) onPlay;

  Future<void> _newDeck(BuildContext context) async {
    final name = await askDeckName(context);
    if (name == null || !context.mounted) return;
    final deck = await store.createDeck(name);
    if (context.mounted) _open(context, deck);
  }

  void _open(BuildContext context, Deck deck) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DeckEditor(store: store, deck: deck, onPlay: onPlay),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const PageHeader(eyebrow: 'WRITE YOUR OWN', title: 'My decks'),
          const SizedBox(height: 12),
          const Text(
            'Make a deck for anything you want to study, fill it with '
            'questions, and play it from the Play tab. Decks are saved on '
            'this device.',
            style: TextStyle(color: Night.muted, height: 1.5, fontSize: 15),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _newDeck(context),
            style: bigButton,
            icon: const Icon(Icons.add_rounded),
            label: const Text('New deck'),
          ),
          const SizedBox(height: 24),
          Text(
            'YOUR DECKS · ${store.mine.length}',
            style: Night.eyebrow(Night.muted),
          ),
          const SizedBox(height: 10),
          if (store.mine.isEmpty)
            const Text('No decks yet.', style: TextStyle(color: Night.muted)),
          for (final d in store.mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Night.surface.withValues(alpha: 0.92),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Night.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: const Icon(
                    Icons.edit_note_rounded,
                    color: Night.accent,
                  ),
                  title: Text(
                    d.name,
                    style: const TextStyle(fontVariations: Night.semibold),
                  ),
                  subtitle: Text(
                    '${d.questions.length} '
                    '${d.questions.length == 1 ? 'question' : 'questions'}',
                    style: const TextStyle(color: Night.muted),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Night.muted,
                  ),
                  onTap: () => _open(context, d),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One of the player's decks: add, edit and delete its questions.
class DeckEditor extends StatelessWidget {
  const DeckEditor({
    super.key,
    required this.store,
    required this.deck,
    required this.onPlay,
  });

  final QuestionStore store;
  final Deck deck;
  final void Function(Deck) onPlay;

  Future<void> _add(BuildContext context) async {
    final q = await showQuestionForm(context);
    if (q != null) await store.addQuestion(deck, q);
  }

  Future<void> _edit(BuildContext context, int i) async {
    final q = await showQuestionForm(context, initial: deck.questions[i]);
    if (q != null) await store.updateQuestion(deck, i, q);
  }

  Future<void> _deleteQuestion(BuildContext context, int i) async {
    final removed = deck.questions[i];
    await store.deleteQuestion(deck, i);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Question deleted.'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Night.accent,
            onPressed: () => store.addQuestion(deck, removed, at: i),
          ),
        ),
      );
  }

  Future<void> _rename(BuildContext context) async {
    final name = await askDeckName(context, initial: deck.name);
    if (name != null) await store.renameDeck(deck, name);
  }

  Future<void> _deleteDeck(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    final at = await store.deleteDeck(deck);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted “${deck.name}”.'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Night.accent,
            onPressed: () => store.restoreDeck(deck, at),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Night.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: Starfield()),
          SafeArea(
            child: Centered(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                      child: Row(
                        children: [
                          const BackButton(color: Night.muted),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Rename deck',
                            onPressed: () => _rename(context),
                            icon: const Icon(
                              Icons.drive_file_rename_outline,
                              color: Night.muted,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete deck',
                            onPressed: () => _deleteDeck(context),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Night.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          PageHeader(eyebrow: 'YOUR DECK', title: deck.name),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _add(context),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    side: const BorderSide(color: Night.line),
                                    foregroundColor: Night.text,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add question'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: deck.questions.isEmpty
                                      ? null
                                      : () {
                                          Navigator.pop(context);
                                          onPlay(deck);
                                        },
                                  style: bigButton,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Play'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'QUESTIONS · ${deck.questions.length}',
                            style: Night.eyebrow(Night.muted),
                          ),
                          const SizedBox(height: 10),
                          if (deck.questions.isEmpty)
                            const Text(
                              'No questions yet. Add your first one above.',
                              style: TextStyle(color: Night.muted),
                            ),
                          for (var i = 0; i < deck.questions.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _QuestionCard(
                                question: deck.questions[i],
                                onEdit: () => _edit(context, i),
                                onDelete: () => _deleteQuestion(context, i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.onEdit,
    required this.onDelete,
  });

  final Question question;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) => Material(
    color: Night.surface.withValues(alpha: 0.92),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Night.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    question.prompt,
                    style: const TextStyle(
                      fontVariations: Night.semibold,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    question.correctAnswer,
                    style: const TextStyle(color: Night.good),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete question',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Night.muted,
              ),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    ),
  );
}
