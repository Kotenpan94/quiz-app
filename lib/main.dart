import 'package:material_ui/material_ui.dart';

import 'create_page.dart';
import 'documentation.dart';
import 'question_store.dart';
import 'quiz_page.dart';

void main() {
  runApp(const QuizApp());
}

class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiz Time!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Comme',
        colorScheme: const ColorScheme.dark(
            primary: Colors.blue, secondary: Colors.purple),
      ),
      home: const HomePage(),
    );
  }
}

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
      appBar: AppBar(
        title: const Text('Quiz Time!', style: TextStyle(fontSize: 20)),
        backgroundColor: Colors.purple,
      ),
      // IndexedStack keeps each tab alive, so switching tabs no longer
      // throws away quiz progress or a half-written question.
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => IndexedStack(
          index: _tab,
          children: [
            QuizPage(store: _store),
            CreatePage(store: _store),
            const DocumentationPage(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.videogame_asset), label: 'Game'),
          BottomNavigationBarItem(icon: Icon(Icons.brush), label: 'Create'),
          BottomNavigationBarItem(
              icon: Icon(Icons.edit_document), label: 'Documentation'),
        ],
      ),
    );
  }
}
