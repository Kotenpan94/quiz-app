import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'question.dart';

/// Last and best score for one deck.
class DeckScore {
  const DeckScore({this.last, this.lastTotal, this.best, this.bestTotal});
  final int? last, lastTotal, best, bestTotal;

  factory DeckScore.fromJson(Map<String, dynamic> j) => DeckScore(
    last: j['last'] as int?,
    lastTotal: j['lastTotal'] as int?,
    best: j['best'] as int?,
    bestTotal: j['bestTotal'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'last': last,
    'lastTotal': lastTotal,
    'best': best,
    'bestTotal': bestTotal,
  };
}

/// Loads the built-in decks and keeps the player's own decks, scores and
/// settings on the device.
///
/// The original app wrote to a file with `dart:io`, which does not exist on
/// the web, and deleted that file every time the Create tab loaded.
/// SharedPreferences works on the web (localStorage) and on phones.
class QuestionStore extends ChangeNotifier {
  static const _decksKey = 'decks';
  static const _scoresKey = 'scores';
  static const _mutedKey = 'muted';
  static const _timerKey = 'timer';
  static const _selectedKey = 'selectedDeck';
  // Saved by the first versions of the remake, before decks existed.
  static const _legacyCustomKey = 'customQuestions';

  static const mathDeckId = 'math';

  SharedPreferences? _prefs;
  List<Deck> _builtIn = [];
  List<Deck> _mine = [];
  Map<String, DeckScore> _scores = {};
  bool loaded = false;

  List<Deck> get builtIn => List.unmodifiable(_builtIn);
  List<Deck> get mine => List.unmodifiable(_mine);
  List<Deck> get decks => [..._builtIn, ..._mine];

  Deck? deck(String id) => decks.where((d) => d.id == id).firstOrNull;

  /// The deck picked on the Play screen.
  Deck get selected =>
      deck(_prefs?.getString(_selectedKey) ?? '') ?? decks.first;

  bool get muted => _prefs?.getBool(_mutedKey) ?? false;
  bool get timer => _prefs?.getBool(_timerKey) ?? false;
  DeckScore score(String deckId) => _scores[deckId] ?? const DeckScore();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final bundled = await rootBundle.loadString('assets/json/decks.json');
    _builtIn = [
      ...(jsonDecode(bundled) as List).map(
        (d) => Deck.fromJson(d as Map<String, dynamic>, builtIn: true),
      ),
      Deck(
        id: mathDeckId,
        name: 'Math Sprint',
        description:
            'Ten fresh problems every round, getting harder as you go.',
        builtIn: true,
        math: true,
      ),
    ];

    final saved = _prefs!.getString(_decksKey);
    _mine = saved == null
        ? []
        : (jsonDecode(saved) as List)
              .map((d) => Deck.fromJson(d as Map<String, dynamic>))
              .toList();

    // Move questions saved before decks existed into a deck of their own.
    final legacy = _prefs!.getString(_legacyCustomKey);
    if (legacy != null) {
      final questions = (jsonDecode(legacy) as List)
          .map((q) => Question.fromJson(q as Map<String, dynamic>))
          .toList();
      if (questions.isNotEmpty) {
        _mine.add(
          Deck(id: _newId(), name: 'My questions', questions: questions),
        );
      }
      await _prefs!.remove(_legacyCustomKey);
      await _saveDecks();
    }

    final scores = _prefs!.getString(_scoresKey);
    _scores = scores == null
        ? {}
        : (jsonDecode(scores) as Map<String, dynamic>).map(
            (k, v) =>
                MapEntry(k, DeckScore.fromJson(v as Map<String, dynamic>)),
          );

    loaded = true;
    notifyListeners();
  }

  String _newId() => 'deck-${DateTime.now().microsecondsSinceEpoch}';

  Future<void> _saveDecks() async => _prefs?.setString(
    _decksKey,
    jsonEncode(_mine.map((d) => d.toJson()).toList()),
  );

  Future<void> _changed() async {
    notifyListeners();
    await _saveDecks();
  }

  // ------------------------------------------------------------ settings

  Future<void> select(String deckId) async {
    await _prefs?.setString(_selectedKey, deckId);
    notifyListeners();
  }

  Future<void> setMuted(bool value) async {
    await _prefs?.setBool(_mutedKey, value);
    notifyListeners();
  }

  Future<void> setTimer(bool value) async {
    await _prefs?.setBool(_timerKey, value);
    notifyListeners();
  }

  // --------------------------------------------------------------- decks

  Future<Deck> createDeck(String name) async {
    final d = Deck(id: _newId(), name: name);
    _mine.add(d);
    await _changed();
    return d;
  }

  Future<void> renameDeck(Deck d, String name) async {
    d.name = name;
    await _changed();
  }

  /// Removes a deck and returns where it was, so it can be put back.
  Future<int> deleteDeck(Deck d) async {
    final at = _mine.indexOf(d);
    _mine.removeAt(at);
    await _changed();
    return at;
  }

  Future<void> restoreDeck(Deck d, int at) async {
    _mine.insert(at.clamp(0, _mine.length), d);
    await _changed();
  }

  // ----------------------------------------------------------- questions

  Future<void> addQuestion(Deck d, Question q, {int? at}) async {
    at == null ? d.questions.add(q) : d.questions.insert(at, q);
    await _changed();
  }

  Future<void> updateQuestion(Deck d, int index, Question q) async {
    d.questions[index] = q;
    await _changed();
  }

  Future<void> deleteQuestion(Deck d, int index) async {
    d.questions.removeAt(index);
    await _changed();
  }

  // -------------------------------------------------------------- scores

  /// Saves this round as the deck's last score. Returns true if it is a new
  /// best, compared by percentage since a deck's size can change.
  Future<bool> recordScore(String deckId, int score, int total) async {
    final old = this.score(deckId);
    final isBest =
        total > 0 &&
        (old.best == null ||
            old.bestTotal == null ||
            score / total > old.best! / old.bestTotal!);
    _scores[deckId] = DeckScore(
      last: score,
      lastTotal: total,
      best: isBest ? score : old.best,
      bestTotal: isBest ? total : old.bestTotal,
    );
    await _prefs?.setString(
      _scoresKey,
      jsonEncode(_scores.map((k, v) => MapEntry(k, v.toJson()))),
    );
    notifyListeners();
    return isBest;
  }
}
