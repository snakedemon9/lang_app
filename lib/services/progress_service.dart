import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages favorites and learning progress using SharedPreferences.
class ProgressService {
  static ProgressService? _instance;
  static ProgressService get instance => _instance ??= ProgressService._();

  ProgressService._();

  static const _favoritesKey = 'lang_app_favorites';
  static const _masteredKey = 'lang_app_mastered';
  static const _hiddenKey = 'lang_app_hidden';
  static const _historyKey = 'lang_app_test_history';

  SharedPreferences? _prefs;

  /// Expose prefs for custom sentence saving
  Future<SharedPreferences> getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Set<int> _favorites = {};
  Set<int> _mastered = {};
  Set<int> _hidden = {};
  int _totalTests = 0;
  int _totalCorrect = 0;

  Set<int> get favorites => Set.unmodifiable(_favorites);
  Set<int> get mastered => Set.unmodifiable(_mastered);
  Set<int> get hidden => Set.unmodifiable(_hidden);
  int get totalTests => _totalTests;
  int get totalCorrect => _totalCorrect;
  int get totalSentences => 802; // total sentence count (updated V0.7)

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadData();
  }

  void _loadData() {
    final favStr = _prefs?.getString(_favoritesKey);
    if (favStr != null) {
      final list = json.decode(favStr) as List;
      _favorites = list.map((e) => e as int).toSet();
    }

    final masteredStr = _prefs?.getString(_masteredKey);
    if (masteredStr != null) {
      final list = json.decode(masteredStr) as List;
      _mastered = list.map((e) => e as int).toSet();
    }

    _totalTests = _prefs?.getInt('$_historyKey\_total') ?? 0;
    _totalCorrect = _prefs?.getInt('$_historyKey\_correct') ?? 0;

    // Initialize default hidden sentences (too basic / trivial)
    final hiddenInitialized = _prefs?.getBool('lang_app_hidden_initialized') ?? false;
    if (!hiddenInitialized) {
      _hidden = _getDefaultHidden();
      _prefs?.setString(_hiddenKey, json.encode(_hidden.toList()));
      _prefs?.setBool('lang_app_hidden_initialized', true);
    } else {
      final hiddenStr = _prefs?.getString(_hiddenKey);
      if (hiddenStr != null) {
        final list = json.decode(hiddenStr) as List;
        _hidden = list.map((e) => e as int).toSet();
      }
    }
  }

  /// Sentences that are too basic/trivial to practice
  Set<int> _getDefaultHidden() {
    return {
      // Greetings - too basic
      1, 2, 3, 4, 5, // Hello, Good morning/afternoon/evening/night
      19, // Thank you
      25, // See you later
      // Numbers/Time - just words
      78, 89, 90, 91, // One two three, Morning, Afternoon, Evening
      // Feelings - single words
      // Phone - too basic
      177, 187, 198, // Hello(phone), Bye(phone), Thanks for calling
      // Requests - too basic
      474, // OK thanks
      // Thailand special - basic Thai greetings
      476, 477, // Sawasdee, Khob khun
    };
  }

  // Favorites
  bool isFavorite(int id) => _favorites.contains(id);

  Future<void> toggleFavorite(int id) async {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    await _prefs?.setString(_favoritesKey, json.encode(_favorites.toList()));
  }

  // Mastered
  bool isMastered(int id) => _mastered.contains(id);

  Future<void> toggleMastered(int id) async {
    if (_mastered.contains(id)) {
      _mastered.remove(id);
    } else {
      _mastered.add(id);
    }
    await _prefs?.setString(_masteredKey, json.encode(_mastered.toList()));
  }

  Future<void> markMastered(int id) async {
    if (!_mastered.contains(id)) {
      _mastered.add(id);
      await _prefs?.setString(_masteredKey, json.encode(_mastered.toList()));
    }
  }

  // Test history
  Future<void> recordTest(bool correct) async {
    _totalTests++;
    if (correct) _totalCorrect++;
    await _prefs?.setInt('$_historyKey\_total', _totalTests);
    await _prefs?.setInt('$_historyKey\_correct', _totalCorrect);
  }

  // Hidden (skip) sentences
  bool isHidden(int id) => _hidden.contains(id);

  Future<void> toggleHidden(int id) async {
    if (_hidden.contains(id)) {
      _hidden.remove(id);
    } else {
      _hidden.add(id);
    }
    await _prefs?.setString(_hiddenKey, json.encode(_hidden.toList()));
  }

  Future<void> hideSentence(int id) async {
    if (!_hidden.contains(id)) {
      _hidden.add(id);
      await _prefs?.setString(_hiddenKey, json.encode(_hidden.toList()));
    }
  }

  double get accuracy => _totalTests > 0 ? _totalCorrect / _totalTests : 0;
  double get masteryRate => totalSentences > 0 ? _mastered.length / totalSentences : 0;
}
