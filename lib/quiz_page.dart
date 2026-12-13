import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import 'about_sheet.dart';
import 'math.dart';
import 'question.dart';
import 'question_store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Seconds per question when the timer is on.
const timerSeconds = 20;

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

  /// The answer picked, -1 if time ran out, null until then.
  int? picked;

  bool get gotIt => picked == correct;
  bool get timedOut => picked == -1;
}

enum _Phase { start, playing, results }

class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.store, required this.onCreate});

  final QuestionStore store;

  /// Opens the Decks tab, for the "make your own deck" card.
  final VoidCallback onCreate;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  final _rng = Random();
  final _correctPlayer = AudioPlayer();
  final _wrongPlayer = AudioPlayer();

  _Phase _phase = _Phase.start;
  late Deck _deck;
  List<_RoundQuestion> _round = [];
  int _index = 0;
  bool _newBest = false;

  bool _timed = false;
  Timer? _ticker;
  double _timeLeft = timerSeconds.toDouble();

  QuestionStore get store => widget.store;
  _RoundQuestion get _q => _round[_index];
  int get _score => _round.where((q) => q.gotIt).length;

  @override
  void dispose() {
    _ticker?.cancel();
    _correctPlayer.dispose();
    _wrongPlayer.dispose();
    super.dispose();
  }

  void _start() {
    _deck = store.selected;
    final questions = _deck.math
        ? mathRound(_rng)
        : (List.of(_deck.questions)..shuffle(_rng));
    setState(() {
      _round = questions.map((q) => _RoundQuestion(q, _rng)).toList();
      _index = 0;
      _timed = store.timer;
      _phase = _Phase.playing;
    });
    _startClock();
  }

  void _quit() {
    _ticker?.cancel();
    setState(() => _phase = _Phase.start);
  }

  void _startClock() {
    _ticker?.cancel();
    if (!_timed) return;
    _timeLeft = timerSeconds.toDouble();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return t.cancel();
      setState(() => _timeLeft -= 0.1);
      if (_timeLeft <= 0) {
        t.cancel();
        _answer(-1);
      }
    });
  }

  void _answer(int answer) {
    if (_q.picked != null) return; // one answer per question
    _ticker?.cancel();
    setState(() => _q.picked = answer);
    _playSound(_q.gotIt);
  }

  Future<void> _playSound(bool right) async {
    if (store.muted) return;
    try {
      await (right ? _correctPlayer : _wrongPlayer).play(
        AssetSource(right ? 'correctanswer.mp3' : 'wronganswer.mp3'),
      );
    } catch (_) {
      // Sound is a nice extra; a blocked player shouldn't break the quiz.
    }
  }

  Future<void> _next() async {
    if (_index < _round.length - 1) {
      setState(() => _index++);
      _startClock();
      return;
    }
    final best = await store.recordScore(_deck.id, _score, _round.length);
    if (!mounted) return;
    setState(() {
      _newBest = best;
      _phase = _Phase.results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(
          key: ValueKey('$_phase$_index'),
          child: switch (_phase) {
            _Phase.start => _startView(),
            _Phase.playing => _questionView(),
            _Phase.results => _resultsView(),
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- start

  Widget _startView() {
    if (!store.loaded) return const Center(child: CircularProgressIndicator());
    final selected = store.selected;
    final playable = selected.math || selected.questions.isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _muteButton(),
                  IconButton(
                    tooltip: 'About this app',
                    onPressed: () => showAbout(context),
                    icon: const Icon(
                      Icons.info_outline_rounded,
                      color: Night.muted,
                    ),
                  ),
                ],
              ),
              Text(
                'TRIVIA · STUDY',
                textAlign: TextAlign.center,
                style: Night.eyebrow(),
              ),
              const SizedBox(height: 8),
              const Text(
                'Quiz Time!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Night.display,
                  fontVariations: Night.bold,
                  fontSize: 40,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Choose a deck and answer four-choice questions. Miss one and '
                'you see the right answer, so you learn as you go.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Night.muted, height: 1.5, fontSize: 15),
              ),
              const SizedBox(height: 22),
              Text('CHOOSE A DECK', style: Night.eyebrow(Night.muted)),
              const SizedBox(height: 10),
              for (final d in store.decks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DeckCard(
                    deck: d,
                    score: store.score(d.id),
                    selected: d.id == selected.id,
                    onTap: () => store.select(d.id),
                  ),
                ),
              if (store.mine.isEmpty) _NewDeckCard(onTap: widget.onCreate),
            ],
          ),
        ),
        Material(
          color: Colors.transparent,
          shape: const Border(top: BorderSide(color: Night.line)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              children: [
                SwitchListTile(
                  value: store.timer,
                  onChanged: store.setTimer,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  secondary: const Icon(
                    Icons.timer_outlined,
                    color: Night.muted,
                  ),
                  title: const Text('Timer'),
                  subtitle: const Text(
                    '$timerSeconds seconds per question',
                    style: TextStyle(color: Night.muted),
                  ),
                ),
                FilledButton.icon(
                  onPressed: playable ? _start : null,
                  style: bigButton,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    playable ? 'Play ${selected.name}' : 'This deck is empty',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _muteButton() => IconButton(
    tooltip: store.muted ? 'Turn sound on' : 'Mute',
    onPressed: () => store.setMuted(!store.muted),
    icon: Icon(
      store.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
      color: Night.muted,
    ),
  );

  // ------------------------------------------------------------- question

  Widget _questionView() {
    final q = _q;
    final answered = q.picked != null;
    final last = _index == _round.length - 1;
    final urgent = _timed && !answered && _timeLeft <= 5;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Quit quiz',
                onPressed: _quit,
                icon: const Icon(Icons.close_rounded, color: Night.muted),
              ),
              Expanded(
                child: Text(
                  'QUESTION ${_index + 1} / ${_round.length}',
                  textAlign: TextAlign.center,
                  style: Night.eyebrow(),
                ),
              ),
              _ScoreChip(score: _score),
              const SizedBox(width: 8),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (_index + (answered ? 1 : 0)) / _round.length),
              duration: const Duration(milliseconds: 300),
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: Night.line,
                color: Night.accent,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            children: [
              if (_timed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: urgent ? Night.bad : Night.sky,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: (_timeLeft / timerSeconds).clamp(0, 1),
                            minHeight: 4,
                            backgroundColor: Night.line,
                            color: urgent ? Night.bad : Night.sky,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${_timeLeft.ceil().clamp(0, timerSeconds)}s',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: Night.pixel,
                            fontSize: 12,
                            color: urgent ? Night.bad : Night.sky,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Panel(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Text(
                  q.prompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: Night.display,
                    fontVariations: Night.bold,
                    fontSize: _deck.math ? 30 : 21,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < q.answers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AnswerTile(
                    letter: String.fromCharCode(65 + i),
                    text: q.answers[i],
                    state: !answered
                        ? _TileState.idle
                        : i == q.correct
                        ? _TileState.right
                        : i == q.picked
                        ? _TileState.wrong
                        : _TileState.faded,
                    onTap: answered ? null : () => _answer(i),
                  ),
                ),
              AnimatedOpacity(
                opacity: answered ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    !answered
                        ? ' '
                        : q.gotIt
                        ? 'Correct!'
                        : q.timedOut
                        ? "Time's up! It was ${q.answers[q.correct]}."
                        : 'Not quite. It was ${q.answers[q.correct]}.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontVariations: Night.semibold,
                      color: q.gotIt ? Night.good : Night.bad,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: answered ? _next : null,
              style: bigButton,
              child: Text(
                !answered
                    ? 'Pick an answer'
                    : last
                    ? 'See results'
                    : 'Next question',
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- results

  Widget _resultsView() {
    final total = _round.length;
    final pct = total == 0 ? 0 : _score / total;
    final verdict = pct == 1
        ? 'Perfect score!'
        : pct >= 0.7
        ? 'Nicely done.'
        : pct >= 0.4
        ? 'Not bad. Study up and try again.'
        : 'Rough round. Review the answers below.';
    final missed = _round.where((q) => !q.gotIt).toList();
    final best = store.score(_deck.id);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      children: [
        Text(
          _deck.name.toUpperCase(),
          textAlign: TextAlign.center,
          style: Night.eyebrow(),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '$_score'),
              TextSpan(
                text: ' / $total',
                style: const TextStyle(color: Night.muted, fontSize: 28),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: Night.display,
            fontVariations: Night.bold,
            fontSize: 56,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          verdict,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, color: Night.text),
        ),
        const SizedBox(height: 8),
        Text(
          _newBest ? 'NEW BEST SCORE!' : 'BEST: ${best.best}/${best.bestTotal}',
          textAlign: TextAlign.center,
          style: Night.eyebrow(_newBest ? Night.accent : Night.muted),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _start,
          style: bigButton,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Play again'),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: _quit, child: const Text('Choose another deck')),
        if (missed.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'REVIEW · ${missed.length} MISSED',
            style: Night.eyebrow(Night.muted),
          ),
          const SizedBox(height: 10),
          for (final q in missed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.prompt,
                      style: const TextStyle(
                        fontVariations: Night.semibold,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ReviewLine(
                      icon: q.timedOut
                          ? Icons.timer_off_outlined
                          : Icons.close_rounded,
                      color: Night.bad,
                      text: q.timedOut
                          ? 'Ran out of time'
                          : q.answers[q.picked!],
                    ),
                    _ReviewLine(
                      icon: Icons.check_rounded,
                      color: Night.good,
                      text: q.answers[q.correct],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({
    required this.deck,
    required this.score,
    required this.selected,
    required this.onTap,
  });

  final Deck deck;
  final DeckScore score;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = deck.math
        ? '10 questions'
        : '${deck.questions.length} '
              '${deck.questions.length == 1 ? 'question' : 'questions'}';
    final icon = deck.math
        ? Icons.calculate_outlined
        : deck.id == 'about-gabe'
        ? Icons.face_outlined
        : deck.builtIn
        ? Icons.lightbulb_outline_rounded
        : Icons.edit_note_rounded;
    return Material(
      color: selected
          ? Night.accent.withValues(alpha: 0.12)
          : Night.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? Night.accent : Night.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Night.surface2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: selected ? Night.accent : Night.muted),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.name,
                      style: const TextStyle(
                        fontVariations: Night.semibold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        count,
                        if (!deck.builtIn) 'Yours',
                        if (score.best != null)
                          'Best ${score.best}/${score.bestTotal}',
                      ].join(' · '),
                      style: const TextStyle(color: Night.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? Night.accent : Night.line,
                semanticLabel: selected ? 'Selected' : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewDeckCard extends StatelessWidget {
  const _NewDeckCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Night.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.add_rounded, color: Night.sky),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Make your own deck to study from',
                style: TextStyle(color: Night.sky),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Night.accent.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: Night.accent),
        const SizedBox(width: 4),
        Text(
          '$score',
          semanticsLabel: 'Score $score',
          style: const TextStyle(fontFamily: Night.pixel, color: Night.accent),
        ),
      ],
    ),
  );
}

enum _TileState { idle, right, wrong, faded }

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter, text;
  final _TileState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (Color border, Color fill, Color ink) = switch (state) {
      _TileState.idle => (Night.line, Night.surface, Night.text),
      _TileState.right => (
        Night.good,
        Night.good.withValues(alpha: 0.14),
        Night.good,
      ),
      _TileState.wrong => (
        Night.bad,
        Night.bad.withValues(alpha: 0.14),
        Night.bad,
      ),
      _TileState.faded => (Night.line, Night.surface, Night.muted),
    };
    final icon = switch (state) {
      _TileState.right => Icons.check_circle_rounded,
      _TileState.wrong => Icons.cancel_rounded,
      _ => null,
    };
    return AnimatedOpacity(
      opacity: state == _TileState.faded ? 0.55 : 1,
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: border,
            width: state == _TileState.idle ? 1 : 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: state == _TileState.idle
                        ? Night.surface2
                        : border.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(fontFamily: Night.pixel, color: ink),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16,
                      color: state == _TileState.faded
                          ? Night.muted
                          : Night.text,
                    ),
                  ),
                ),
                if (icon != null) Icon(icon, color: ink, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewLine extends StatelessWidget {
  const _ReviewLine({
    required this.icon,
    required this.color,
    required this.text,
  });
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    ),
  );
}
