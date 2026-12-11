import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'question.dart';

/// Loads the built-in questions and keeps the player's own questions and
/// scores on the device.
///
/// The original app wrote to a file with `dart:io`, which does not exist on
/// the web, and deleted that file every time the Create tab loaded.
/// SharedPreferences works on the web (localStorage) and on phones.
class QuestionStore extends ChangeNotifier {
  static const _customKey = 'customQuestions';
  static const _lastScoreKey = 'lastScore';
  static const _lastTotalKey = 'lastTotal';
  static const _bestScoreKey = 'bestScore';
  static const _bestTotalKey = 'bestTotal';
  static const _mutedKey = 'muted';

  SharedPreferences? _prefs;
  List<Question> _builtIn = [];
  List<Question> _custom = [];
  bool loaded = false;

  List<Question> get builtIn => List.unmodifiable(_builtIn);
  List<Question> get custom => List.unmodifiable(_custom);
  List<Question> get all => [..._builtIn, ..._custom];

  int? get lastScore => _prefs?.getInt(_lastScoreKey);
  int? get lastTotal => _prefs?.getInt(_lastTotalKey);
  int? get bestScore => _prefs?.getInt(_bestScoreKey);
  int? get bestTotal => _prefs?.getInt(_bestTotalKey);
  bool get muted => _prefs?.getBool(_mutedKey) ?? false;

  Future<void> setMuted(bool value) async {
    await _prefs?.setBool(_mutedKey, value);
    notifyListeners();
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final bundled = await rootBundle.loadString('assets/json/questions.json');
    _builtIn = _decode(bundled);
    final saved = _prefs!.getString(_customKey);
    _custom = saved == null ? [] : _decode(saved);
    loaded = true;
    notifyListeners();
  }

  List<Question> _decode(String text) => (jsonDecode(text) as List)
      .map((q) => Question.fromJson(q as Map<String, dynamic>))
      .toList();

  Future<void> _saveCustom() async {
    await _prefs?.setString(
        _customKey, jsonEncode(_custom.map((q) => q.toJson()).toList()));
  }

  Future<void> addQuestion(Question q) async {
    _custom.add(q);
    notifyListeners();
    await _saveCustom();
  }

  Future<void> deleteQuestion(int index) async {
    _custom.removeAt(index);
    notifyListeners();
    await _saveCustom();
  }

  /// Saves this round as the last score. Returns true if it is a new best,
  /// compared by percentage since the number of questions can change.
  Future<bool> recordScore(int score, int total) async {
    await _prefs?.setInt(_lastScoreKey, score);
    await _prefs?.setInt(_lastTotalKey, total);
    final best = bestScore, bestOf = bestTotal;
    final isBest = total > 0 &&
        (best == null || bestOf == null || score / total > best / bestOf);
    if (isBest) {
      await _prefs?.setInt(_bestScoreKey, score);
      await _prefs?.setInt(_bestTotalKey, total);
    }
    notifyListeners();
    return isBest;
  }
}
