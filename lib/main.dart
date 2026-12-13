import 'package:material_ui/material_ui.dart';

import 'decks_page.dart';
import 'question_store.dart';
import 'quiz_page.dart';
import 'theme.dart';
import 'widgets.dart';

void main() => runApp(const QuizApp());

class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiz Time!',
      debugShowCheckedModeBanner: false,
      theme: Night.theme(),
      home: const HomePage(),
    );
  }
}

/// Bottom navigation between Play and Create.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.store});

  /// Injected in tests; the app makes its own.
  final QuestionStore? store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final QuestionStore _store = widget.store ?? QuestionStore();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    if (!_store.loaded) _store.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: Starfield()),
          SafeArea(
            bottom: false,
            // IndexedStack keeps each tab alive, so switching tabs doesn't
            // throw away quiz progress or a half-written question.
            child: Centered(
              child: IndexedStack(
                index: _tab,
                children: [
                  QuizPage(
                    store: _store,
                    onCreate: () => setState(() => _tab = 1),
                  ),
                  DecksPage(
                    store: _store,
                    onPlay: (deck) {
                      _store.select(deck.id);
                      setState(() => _tab = 0);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => ColoredBox(
          color: Night.surface,
          child: Centered(
            fitHeight: true,
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              backgroundColor: Night.surface,
              indicatorColor: Night.accent.withValues(alpha: 0.2),
              height: 64,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.videogame_asset_outlined),
                  selectedIcon: Icon(Icons.videogame_asset_rounded),
                  label: 'Play',
                ),
                NavigationDestination(
                  icon: Badge.count(
                    count: _store.mine.length,
                    isLabelVisible: _store.mine.isNotEmpty,
                    backgroundColor: Night.accent,
                    textColor: Night.accentInk,
                    child: const Icon(Icons.edit_note_rounded),
                  ),
                  label: 'Create',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
