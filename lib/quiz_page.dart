import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import 'question.dart';
import 'question_store.dart';

/// A question with its answers in the order they are shown this round.
class _RoundQuestion {
  _RoundQuestion(Question q, Random rng)
      : prompt = q.prompt,
        answers = List.of(q.answers) {
    final right = q.correctAnswer;
    answers.shuffle(rng);
    correct = answers.indexOf(right);
  }

  final String prompt;
  final List<String> answers;
  late final int correct;
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.store});

  final QuestionStore store;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  final _rng = Random();
  final _correctPlayer = AudioPlayer();
  final _wrongPlayer = AudioPlayer();

  List<_RoundQuestion> _round = [];
  int _index = 0;
  int _score = 0;
  int? _chosen; // index of the answer the player picked, null until they pick
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChanged);
    _startRound();
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    _correctPlayer.dispose();
    _wrongPlayer.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    // Pick up new questions only when no round is in progress.
    if (_round.isEmpty || (_index == 0 && _chosen == null) || _finished) {
      setState(() {
        if (!_finished) _startRound();
      });
    }
  }

  void _startRound() {
    _round = widget.store.all.map((q) => _RoundQuestion(q, _rng)).toList();
    _index = 0;
    _score = 0;
    _chosen = null;
    _finished = false;
  }

  void _choose(int answer) {
    if (_chosen != null) return; // one answer per question
    final right = answer == _round[_index].correct;
    setState(() {
      _chosen = answer;
      if (right) _score++;
    });
    _playSound(right);
  }

  Future<void> _playSound(bool right) async {
    try {
      await (right ? _correctPlayer : _wrongPlayer)
          .play(AssetSource(right ? 'correctanswer.mp3' : 'wronganswer.mp3'));
    } catch (_) {
      // Sound is a nice extra; a blocked or missing player shouldn't break the quiz.
    }
  }

  void _next() {
    if (_chosen == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select an answer first.'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    if (_index == _round.length - 1) {
      widget.store.recordScore(_score, _round.length);
      setState(() => _finished = true);
    } else {
      setState(() {
        _index++;
        _chosen = null;
      });
    }
  }

  Color _answerColor(int i) {
    if (_chosen == null) return Colors.grey;
    if (i == _round[_index].correct) return Colors.green;
    if (i == _chosen) return Colors.red;
    return Colors.grey.shade700;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.store.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_round.isEmpty) {
      return const Center(child: Text('No questions yet. Add some in Create.'));
    }
    if (_finished) return _results();

    final q = _round[_index];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Question ${_index + 1} of ${_round.length}  ·  Score: $_score',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          if (_index == 0 && widget.store.lastScore != null)
            Text(
                'Last time: ${widget.store.lastScore} of ${widget.store.lastTotal}',
                textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.blue[300],
            child: Text(q.prompt,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: Colors.black)),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < q.answers.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Material(
                color: _answerColor(i),
                child: InkWell(
                  onTap: _chosen == null ? () => _choose(i) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(q.answers[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, color: Colors.black)),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _next,
            child: Text(
                _index == _round.length - 1 ? 'See results' : 'Next question'),
          ),
        ],
      ),
    );
  }

  Widget _results() {
    final store = widget.store;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Quiz complete!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('You got $_score out of ${_round.length} right.',
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text('Best score: ${store.bestScore}'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(_startRound),
              child: const Text('Play again'),
            ),
          ],
        ),
      ),
    );
  }
}
