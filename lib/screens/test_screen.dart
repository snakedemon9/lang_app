import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/sentence.dart';
import '../services/sentence_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../services/progress_service.dart';

class TestScreen extends StatefulWidget {
  const TestScreen({super.key});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  final SentenceService _sentenceService = SentenceService();
  final SpeechService _speech = SpeechService.instance;
  final TtsService _tts = TtsService.instance;

  List<Sentence> _sentences = [];
  List<({String key, String zh, int count})> _scenes = [];
  String? _selectedScene;
  int _currentIndex = 0;
  int _correctCount = 0;
  int _totalAttempted = 0;

  static const String _favKey = '__fav__';
  static const String _thaiFavKey = '__thai_fav__';
  static const String _engFavKey = '__eng_fav__';

  bool _loading = true;
  bool _isListening = false;
  bool _hasAnswered = false;
  bool _micPermissionGranted = false;
  String _recognizedText = '';
  String? _errorMessage;
  /// Category filter: 0=all, 1=thai, 2=english
  int _categoryFilter = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _loadData() async {
    // Always clear cache to pick up new custom sentences
    _sentenceService.clearCache();
    await _sentenceService.loadSentences();
    await _speech.init();
    // Pre-check mic permission so we don't need to check on every tap
    final micStatus = await Permission.microphone.status;
    _micPermissionGranted = micStatus.isGranted;
    // Pre-warm speech recognition engine so first tap is instant
    if (_micPermissionGranted && _speech.isAvailable) {
      // no-op: just ensure the engine is ready
    }
    if (!mounted) return;
    setState(() {
      _scenes = _sentenceService.getScenes();
      _sentences = _sentenceService.allSentences;
      _loading = false;
    });
  }

  List<Sentence> get _currentList {
    final favIds = ProgressService.instance.favorites;
    if (_selectedScene == null) {
      var list = _sentences;
      if (_categoryFilter == 1) {
        list = list.where((s) => s.scene.startsWith('thai_')).toList();
      } else if (_categoryFilter == 2) {
        list = list.where((s) => !s.scene.startsWith('thai_')).toList();
      }
      return list;
    } else if (_selectedScene == _favKey) {
      return _sentences.where((s) => favIds.contains(s.id)).toList();
    } else if (_selectedScene == _thaiFavKey) {
      return _sentences.where((s) => favIds.contains(s.id) && s.scene.startsWith('thai_')).toList();
    } else if (_selectedScene == _engFavKey) {
      return _sentences.where((s) => favIds.contains(s.id) && !s.scene.startsWith('thai_')).toList();
    }
    return _sentenceService.getByScene(_selectedScene!);
  }

  Sentence? get _currentSentence {
    final list = _currentList;
    if (list.isEmpty || _currentIndex >= list.length) return null;
    return list[_currentIndex];
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      // Stop listening
      _speech.stop();
      return;
    }

    // Update UI immediately
    setState(() {
      _isListening = true;
      _recognizedText = '';
      _errorMessage = null;
    });

    try {
      if (!_micPermissionGranted) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) {
          setState(() {
            _isListening = false;
            _errorMessage = status.isPermanentlyDenied
                ? '麦克风权限被拒绝，请在系统设置中手动开启'
                : '需要麦克风权限才能使用语音测试';
          });
          if (status.isPermanentlyDenied) {
            await openAppSettings();
          }
          return;
        }
        _micPermissionGranted = true;
      }

      final result = await _speech.listen(
        localeId: 'en_US',
        listenTimeout: const Duration(seconds: 10),
        onPartialResult: (text) {
          setState(() => _recognizedText = text);
        },
      );

      if (!mounted) return;
      if (result.trim().isEmpty) {
        setState(() {
          _isListening = false;
          _hasAnswered = false;
        });
        return;
      }
      final isCorrect = _checkAnswer(result);
      setState(() {
        _isListening = false;
        _recognizedText = result;
        _hasAnswered = true;
        _totalAttempted++;
        if (isCorrect) _correctCount++;
      });
      await ProgressService.instance.recordTest(isCorrect);
      if (isCorrect) {
        await ProgressService.instance.markMastered(_currentSentence?.id ?? 0);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _errorMessage = '识别出错: $e';
      });
    }
  }

  void _stopListening() {
    _speech.stop();
    setState(() => _isListening = false);
  }

  bool _checkAnswer(String recognized) {
    final correct = _currentSentence?.en ?? '';
    return _getSimilarity(correct, recognized) >= 0.7;
  }

  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '') // remove punctuation
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Split sentence by '/' to get multiple acceptable answers
  List<String> _getAcceptableAnswers(String correct) {
    return correct.split('/').map((s) => _normalize(s)).where((s) => s.isNotEmpty).toList();
  }

  String _difficultyLabel(int d) {
    switch (d) {
      case 1: return '基础';
      case 2: return '进阶';
      case 3: return '挑战';
      default: return '基础';
    }
  }

  Color _difficultyColor(int d) {
    switch (d) {
      case 1: return Colors.green;
      case 2: return Colors.orange;
      case 3: return Colors.red;
      default: return Colors.green;
    }
  }

  double _getSimilarity(String correct, String recognized) {
    final nb = _normalize(recognized);
    if (nb.isEmpty) return 0;

    // Check against each alternative separated by '/'
    final alternatives = _getAcceptableAnswers(correct);
    double bestScore = 0;

    for (final alt in alternatives) {
      if (alt.isEmpty) continue;
      final wordsA = alt.split(' ').where((w) => w.isNotEmpty).toList();
      final wordsB = nb.split(' ').where((w) => w.isNotEmpty).toList();
      if (wordsA.isEmpty) continue;

      int matches = 0;
      for (final w in wordsA) {
        if (wordsB.contains(w)) matches++;
      }
      final score = matches / wordsA.length;
      if (score > bestScore) bestScore = score;
    }

    return bestScore;
  }

  void _nextSentence() {
    final list = _currentList;
    if (_currentIndex < list.length - 1) {
      setState(() {
        _currentIndex++;
        _hasAnswered = false;
        _recognizedText = '';
        _errorMessage = null;
      });
    } else {
      // Show result dialog
      _showResultDialog();
    }
  }

  void _reset() {
    setState(() {
      _currentIndex = 0;
      _correctCount = 0;
      _totalAttempted = 0;
      _hasAnswered = false;
      _recognizedText = '';
      _errorMessage = null;
    });
  }

  void _showResultDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('测试完成！'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '得分: $_correctCount / $_totalAttempted',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '正确率: ${_totalAttempted > 0 ? (_correctCount / _totalAttempted * 100).toStringAsFixed(0) : 0}%',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _reset();
            },
            child: const Text('重新开始'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentence = _currentSentence;
    final list = _currentList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('测试模式'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : sentence == null
              ? const Center(child: Text('没有可测试的句子'))
              : Column(
                  children: [
                    // Scene selector & score
                    _buildHeader(theme, list),

                    const SizedBox(height: 16),

                    // Main test area
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Progress
                            Text(
                              '第 ${_currentIndex + 1} / ${list.length} 题',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Chinese prompt
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '请用英语说出:',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    sentence.zh,
                                    style: theme.textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Difficulty badge
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _difficultyColor(sentence.difficulty).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _difficultyLabel(sentence.difficulty),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _difficultyColor(sentence.difficulty),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),

                            // Microphone button - tap to toggle
                            GestureDetector(
                              onTap: _toggleListening,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isListening
                                      ? Colors.red
                                      : theme.colorScheme.primary,
                                  boxShadow: [
                                    if (_isListening)
                                      BoxShadow(
                                        color: Colors.red.withValues(alpha: 0.4),
                                        blurRadius: 20,
                                        spreadRadius: 5,
                                      ),
                                  ],
                                ),
                                child: Icon(
                                  _isListening ? Icons.mic : Icons.mic_none,
                                  size: 48,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _isListening ? '点击停止' : '点击开始说话',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: _isListening
                                    ? Colors.red
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),

                            // Partial result while listening
                            if (_isListening && _recognizedText.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                _recognizedText,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],

                            // Error message
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],

                            // Result after answering
                            if (_hasAnswered) ...[
                              const SizedBox(height: 24),
                              _buildResult(theme, sentence),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Bottom action buttons
                    if (_hasAnswered)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _tts.speakEnglish(sentence.en);
                                },
                                icon: const Icon(Icons.volume_up),
                                label: const Text('听正确发音'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _nextSentence,
                                icon: const Icon(Icons.arrow_forward),
                                label: Text(
                                  _currentIndex < list.length - 1 ? '下一题' : '查看结果',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
    );
  }

  Widget _buildHeader(ThemeData theme, List<Sentence> list) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Scene selector
          DropdownButtonFormField<String>(
            value: _selectedScene,
            decoration: InputDecoration(
              labelText: '选择场景',
              prefixIcon: const Icon(Icons.category),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('全部场景')),
              ..._buildFavItems(),
              ..._scenes.map((s) => DropdownMenuItem(
                    value: s.key,
                    child: Text('${s.zh} (${s.count}句)'),
                  )),
            ],
            onChanged: (value) {
              setState(() {
                _selectedScene = value;
                _currentIndex = 0;
                _hasAnswered = false;
                _recognizedText = '';
                _totalAttempted = 0;
                _correctCount = 0;
              });
            },
          ),
          const SizedBox(height: 8),

          // Category filter (only when all scenes)
          if (_selectedScene == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('全部'),
                      selected: _categoryFilter == 0,
                      onSelected: (_) => setState(() {
                        _categoryFilter = 0;
                        _currentIndex = 0;
                        _hasAnswered = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('🇹🇭 泰语'),
                      selected: _categoryFilter == 1,
                      selectedColor: Colors.orange.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() {
                        _categoryFilter = 1;
                        _currentIndex = 0;
                        _hasAnswered = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('🇬🇧 英语'),
                      selected: _categoryFilter == 2,
                      selectedColor: Colors.blue.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() {
                        _categoryFilter = 2;
                        _currentIndex = 0;
                        _hasAnswered = false;
                      }),
                    ),
                  ],
                ),
              ),
            ),

          // Score bar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 20),
              const SizedBox(width: 4),
              Text(
                '$_correctCount',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.cancel, color: Colors.red, size: 20),
              const SizedBox(width: 4),
              Text(
                '${_totalAttempted - _correctCount}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                '得分: $_correctCount/$_totalAttempted',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<String>> _buildFavItems() {
    final favIds = ProgressService.instance.favorites;
    final allFav = _sentences.where((s) => favIds.contains(s.id)).length;
    final thaiFav = _sentences.where((s) => favIds.contains(s.id) && s.scene.startsWith('thai_')).length;
    final engFav = allFav - thaiFav;

    return [
      DropdownMenuItem(
        value: _favKey,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, color: Colors.amber, size: 16),
            const SizedBox(width: 6),
            Text('全部收藏 ($allFav)'),
          ],
        ),
      ),
      DropdownMenuItem(
        value: _thaiFavKey,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, color: Colors.orange, size: 16),
            const SizedBox(width: 6),
            Text('🇹🇭 泰语收藏 ($thaiFav)'),
          ],
        ),
      ),
      DropdownMenuItem(
        value: _engFavKey,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, color: Colors.blue, size: 16),
            const SizedBox(width: 6),
            Text('🇬🇧 英语收藏 ($engFav)'),
          ],
        ),
      ),
    ];
  }

  Widget _buildResult(ThemeData theme, Sentence sentence) {
    final isCorrect = _checkAnswer(_recognizedText);
    final similarity = _getSimilarity(sentence.en, _recognizedText);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (isCorrect ? Colors.green : Colors.orange)
            .withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isCorrect ? Colors.green : Colors.orange).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.check_circle : Icons.cancel,
                color: isCorrect ? Colors.green : Colors.orange,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                isCorrect ? '正确！🎉' : '不太对',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: isCorrect ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '匹配度: ${(similarity * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isCorrect ? Colors.green : Colors.orange,
                ),
              ),
            ],
          ),
          if (!isCorrect) ...[
            const SizedBox(height: 12),
            Text(
              '你说的是:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              _recognizedText.isEmpty ? '（未识别到内容）' : _recognizedText,
              style: theme.textTheme.bodyLarge?.copyWith(
                decoration: TextDecoration.lineThrough,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '正确答案:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              sentence.en,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
