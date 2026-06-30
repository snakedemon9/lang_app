import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sentence.dart';

class SentenceService {
  List<Sentence>? _allSentences;

  /// Clear cache so next loadSentences will reload from assets + custom
  void clearCache() {
    _allSentences = null;
  }

  /// Load sentences from assets + custom sentences from SharedPreferences
  Future<List<Sentence>> loadSentences() async {
    if (_allSentences != null) return _allSentences!;

    // Load built-in sentences
    final String jsonStr = await rootBundle.loadString('assets/sentences-full.json');
    final List<dynamic> jsonList = json.decode(jsonStr) as List<dynamic>;
    final builtIn = jsonList
        .map((e) => Sentence.fromJson(e as Map<String, dynamic>))
        .toList();

    // Load custom sentences
    final prefs = await SharedPreferences.getInstance();
    final customStr = prefs.getString('lang_app_custom_sentences');
    List<Sentence> custom = [];
    if (customStr != null) {
      final customList = json.decode(customStr) as List<dynamic>;
      custom = customList
          .map((e) => Sentence.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    _allSentences = [...builtIn, ...custom];
    return _allSentences!;
  }

  /// Get all sentences (must call loadSentences first)
  List<Sentence> get allSentences {
    if (_allSentences == null) {
      throw StateError('Sentences not loaded. Call loadSentences() first.');
    }
    return _allSentences!;
  }

  /// Get distinct scenes as a list of (scene, sceneZh) pairs
  List<({String key, String zh, int count})> getScenes() {
    if (_allSentences == null) return [];

    final Map<String, ({String zh, int count})> map = {};
    for (final s in _allSentences!) {
      final existing = map[s.scene];
      if (existing != null) {
        map[s.scene] = (zh: existing.zh, count: existing.count + 1);
      } else {
        map[s.scene] = (zh: s.sceneZh, count: 1);
      }
    }

    return map.entries
        .map((e) => (key: e.key, zh: e.value.zh, count: e.value.count))
        .toList();
  }

  /// Get sentences for a specific scene
  List<Sentence> getByScene(String scene) {
    if (_allSentences == null) return [];
    return _allSentences!.where((s) => s.scene == scene).toList();
  }

  /// Get sentences filtered by max difficulty
  List<Sentence> filterByDifficulty(List<Sentence> sentences, int maxDifficulty) {
    return sentences.where((s) => s.difficulty <= maxDifficulty).toList();
  }

  /// Shuffle sentences (returns a new list)
  List<Sentence> shuffle(List<Sentence> sentences) {
    final list = List<Sentence>.from(sentences);
    list.shuffle();
    return list;
  }
}
