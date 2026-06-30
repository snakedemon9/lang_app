import 'dart:async';
import 'package:flutter/material.dart';
import '../models/sentence.dart';
import '../services/sentence_service.dart';
import '../services/tts_service.dart';
import '../services/progress_service.dart';
import '../services/media_session_service.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with WidgetsBindingObserver {
  final SentenceService _sentenceService = SentenceService();
  final TtsService _tts = TtsService.instance;
  final MediaSessionService _mediaSession = MediaSessionService.instance;

  List<Sentence> _sentences = [];
  List<({String key, String zh, int count})> _scenes = [];
  String? _selectedScene;
  int _currentIndex = 0;
  double _speed = 1.0;
  bool _isPlaying = false;
  bool _isLooping = true;
  bool _isShuffle = true; // Default random playback
  bool _loading = true;
  /// Shuffled order of indices into the current list
  List<int> _shuffleOrder = [];
  int _shufflePos = 0;
  /// 0 = Chinese+English, 1 = Chinese+English+Thai
  int _langMode = 0;
  /// Whether to use natural English TTS (chunked, better phrasing)
  bool _naturalEnglish = true;
  /// Category filter: 0=all, 1=thai, 2=english
  int _categoryFilter = 0;

  /// Remember last played index per scene key
  final Map<String?, int> _lastPosition = {};

  StreamSubscription? _mediaButtonSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
    _initMediaSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mediaButtonSub?.cancel();
    _tts.stop();
    _mediaSession.setPlaying(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Keep media session active even when app is in background
    // so bluetooth controls continue to work
    if (state == AppLifecycleState.resumed) {
      _mediaSession.setPlaying(_isPlaying);
    }
  }

  Future<void> _initMediaSession() async {
    _mediaSession.init();
    _mediaButtonSub = _mediaSession.onMediaButton.listen((action) {
      if (!mounted) return;
      switch (action) {
        case 'play':
          if (!_isPlaying) _play();
          break;
        case 'pause':
          if (_isPlaying) _pause();
          break;
        case 'next':
          _next();
          break;
        case 'previous':
          _previous();
          break;
        case 'stop':
          _pause();
          break;
      }
    });
  }

  Future<void> _loadData() async {
    await _sentenceService.loadSentences();
    if (!mounted) return;
    setState(() {
      _scenes = _sentenceService.getScenes();
      _sentences = _sentenceService.allSentences;
      _loading = false;
      // Initialize shuffle order for all sentences
      _shuffleOrder = List.generate(_sentences.length, (i) => i);
      _shuffleOrder.shuffle();
    });
  }

  static const String _favoritesKey = '__favorites__';
  static const String _thaiFavKey = '__thai_fav__';
  static const String _engFavKey = '__eng_fav__';

  /// Get the base list (before shuffle)
  List<Sentence> get _baseList {
    final hiddenIds = ProgressService.instance.hidden;
    final favIds = ProgressService.instance.favorites;
    List<Sentence> raw;
    if (_selectedScene == null) {
      raw = _sentences;
    } else if (_selectedScene == _favoritesKey) {
      raw = _sentences.where((s) => favIds.contains(s.id)).toList();
    } else if (_selectedScene == _thaiFavKey) {
      raw = _sentences.where((s) => favIds.contains(s.id) && s.scene.startsWith('thai_')).toList();
    } else if (_selectedScene == _engFavKey) {
      raw = _sentences.where((s) => favIds.contains(s.id) && !s.scene.startsWith('thai_')).toList();
    } else {
      raw = _sentenceService.getByScene(_selectedScene!);
    }
    // Apply category filter when showing "all scenes"
    if (_selectedScene == null) {
      if (_categoryFilter == 1) {
        raw = raw.where((s) => s.scene.startsWith('thai_')).toList();
      } else if (_categoryFilter == 2) {
        raw = raw.where((s) => !s.scene.startsWith('thai_') && !s.scene.startsWith('claire_')).toList();
      } else if (_categoryFilter == 3) {
        raw = raw.where((s) => s.scene.startsWith('claire_')).toList();
      }
    }
    return raw.where((s) => !hiddenIds.contains(s.id)).toList();
  }

  /// Get current playing list (shuffled if _isShuffle)
  List<Sentence> get _currentList {
    return _baseList;
  }

  /// Get the sentence at the current playback position
  Sentence? get _currentSentence {
    final list = _currentList;
    if (list.isEmpty) return null;
    if (_isShuffle) {
      if (_shuffleOrder.isEmpty) return null;
      final idx = _shuffleOrder[_shufflePos % _shuffleOrder.length];
      if (idx >= list.length) return null;
      return list[idx];
    }
    if (_currentIndex >= list.length) return null;
    return list[_currentIndex];
  }

  /// Phase: 0=Chinese, 1=English, 2=Thai (if langMode==1 and thai available)
  int _playPhase = 0;

  bool get _includeThai => _langMode == 1;

  Future<void> _play() async {
    final sentence = _currentSentence;
    if (sentence == null) return;

    setState(() => _isPlaying = true);
    await _mediaSession.setPlaying(true);
    await _mediaSession.setMetadata(
      title: sentence.zh,
      artist: '${sentence.en.substring(0, sentence.en.length > 50 ? 50 : sentence.en.length)}...',
    );

    if (_playPhase == 0) {
      // Chinese
      await _tts.speakChinese(sentence.zh);
      if (!mounted || !_isPlaying) return;
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted || !_isPlaying) return;
      setState(() => _playPhase = 1);
      // English (use natural mode)
      if (_naturalEnglish) {
        await _tts.speakEnglishNatural(sentence.en);
      } else {
        await _tts.speakEnglish(sentence.en);
      }
      if (!mounted || !_isPlaying) return;
      // Thai if enabled and available
      if (_includeThai && sentence.th.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted || !_isPlaying) return;
        setState(() => _playPhase = 2);
        final thaiOk = await _tts.speakThai(sentence.th);
        if (!thaiOk && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('设备不支持泰语TTS，请安装Google泰语语音包'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        if (!mounted || !_isPlaying) return;
      }
    } else if (_playPhase == 1) {
      if (_naturalEnglish) {
        await _tts.speakEnglishNatural(sentence.en);
      } else {
        await _tts.speakEnglish(sentence.en);
      }
      if (!mounted || !_isPlaying) return;
      if (_includeThai && sentence.th.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted || !_isPlaying) return;
        setState(() => _playPhase = 2);
        await _tts.speakThai(sentence.th);
        if (!mounted || !_isPlaying) return;
      }
    } else {
      if (sentence.th.isNotEmpty) {
        await _tts.speakThai(sentence.th);
        if (!mounted || !_isPlaying) return;
      }
    }

    // Reset phase for next sentence
    setState(() => _playPhase = 0);

    // Auto-advance
    final list = _currentList;
    if (_isShuffle) {
      _shufflePos++;
      if (_shufflePos >= _shuffleOrder.length) {
        if (_isLooping) {
          // Re-shuffle for next round
          _shuffleOrder = List.generate(list.length, (i) => i);
          _shuffleOrder.shuffle();
          _shufflePos = 0;
        } else {
          setState(() => _isPlaying = false);
          await _mediaSession.setPlaying(false);
          return;
        }
      }
      setState(() {});
      _play();
    } else if (_currentIndex < list.length - 1) {
      setState(() {
        _currentIndex++;
        _lastPosition[_selectedScene] = _currentIndex;
      });
      _play();
    } else if (_isLooping) {
      setState(() {
        _currentIndex = 0;
        _lastPosition[_selectedScene] = _currentIndex;
      });
      _play();
    } else {
      setState(() => _isPlaying = false);
      await _mediaSession.setPlaying(false);
    }
  }

  void _pause() {
    _tts.stop();
    setState(() {
      _isPlaying = false;
      _playPhase = 0;
    });
    _mediaSession.setPlaying(false);
  }

  void _next() {
    final list = _currentList;
    if (list.isEmpty) return;
    _tts.stop();
    setState(() {
      _isPlaying = false;
      _playPhase = 0;
      if (_isShuffle) {
        _shufflePos++;
        if (_shufflePos >= _shuffleOrder.length) {
          _shufflePos = 0;
        }
      } else {
        if (_currentIndex < list.length - 1) {
          _currentIndex++;
        } else if (_isLooping) {
          _currentIndex = 0;
        }
        _lastPosition[_selectedScene] = _currentIndex;
      }
    });
    _mediaSession.setPlaying(false);
  }

  void _previous() {
    final list = _currentList;
    if (list.isEmpty) return;
    _tts.stop();
    setState(() {
      _isPlaying = false;
      _playPhase = 0;
      if (_isShuffle) {
        _shufflePos--;
        if (_shufflePos < 0) {
          _shufflePos = _shuffleOrder.length - 1;
        }
      } else {
        if (_currentIndex > 0) {
          _currentIndex--;
        } else if (_isLooping) {
          _currentIndex = list.length - 1;
        }
        _lastPosition[_selectedScene] = _currentIndex;
      }
    });
    _mediaSession.setPlaying(false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentence = _currentSentence;
    final list = _currentList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('播放模式'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Scene selector
                _buildSceneSelector(theme),

                // Category filter (only when showing "all scenes")
                if (_selectedScene == null) _buildCategoryFilter(theme),

                const SizedBox(height: 8),

                // Current sentence display
                Expanded(
                  child: sentence == null
                      ? const Center(child: Text('没有可播放的句子'))
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Column(
                            children: [
                              // Progress + Favorite/Hide (compact row)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isShuffle
                                        ? '${_shufflePos + 1} / ${list.length} 🔀'
                                        : '${_currentIndex + 1} / ${list.length}',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  GestureDetector(
                                    onTap: () async {
                                      if (sentence != null) {
                                        await ProgressService.instance.hideSentence(sentence.id);
                                        setState(() {});
                                        _next();
                                      }
                                    },
                                    child: Icon(Icons.visibility_off, size: 18, color: theme.colorScheme.onSurfaceVariant),
                                  ),
                                  const SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () async {
                                      if (sentence != null) {
                                        await ProgressService.instance.toggleFavorite(sentence.id);
                                        setState(() {});
                                      }
                                    },
                                    child: Icon(
                                      ProgressService.instance.isFavorite(sentence?.id ?? 0)
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: ProgressService.instance.isFavorite(sentence?.id ?? 0)
                                          ? Colors.red
                                          : theme.colorScheme.onSurfaceVariant,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              // Chinese text (compact)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer
                                      .withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  sentence.zh,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // English text (compact)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondaryContainer
                                      .withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  sentence.en,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: theme.colorScheme.secondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 17,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),

                              // Thai text + pronunciation (compact)
                              if ((_includeThai || sentence.scene.startsWith('thai_')) && sentence.th.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        sentence.th,
                                        style: const TextStyle(
                                          color: Color(0xFFE65100),
                                          fontWeight: FontWeight.w500,
                                          fontSize: 20,
                                          height: 1.3,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      if (sentence.pron.isNotEmpty || sentence.pronZh.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          [
                                            if (sentence.pronZh.isNotEmpty) sentence.pronZh,
                                            if (sentence.pron.isNotEmpty) '[ ${sentence.pron} ]',
                                          ].join('  '),
                                          style: TextStyle(
                                            color: Colors.orange.shade600,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                            fontStyle: FontStyle.italic,
                                            letterSpacing: 0.3,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],

                              // Note (very compact, single line)
                              if (sentence.note.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '💡 ${sentence.note}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],

                              const Spacer(),
                            ],
                          ),
                        ),
                ),

                // Language mode + Natural English toggle
                _buildLangModeControl(theme),
                _buildSpeedControl(theme),

                // Playback controls
                _buildControls(theme),

                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _buildSceneSelector(ThemeData theme) {
    final favIds = ProgressService.instance.favorites;
    final favCount = favIds.length;
    final thaiFavCount = _sentences.where((s) => favIds.contains(s.id) && s.scene.startsWith('thai_')).length;
    final engFavCount = favCount - thaiFavCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: DropdownButtonFormField<String>(
        value: _selectedScene,
        decoration: InputDecoration(
          labelText: '选择场景',
          prefixIcon: const Icon(Icons.category),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('全部场景')),
          DropdownMenuItem(
            value: _favoritesKey,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 18),
                const SizedBox(width: 6),
                Text('全部收藏 ($favCount)'),
              ],
            ),
          ),
          DropdownMenuItem(
            value: _thaiFavKey,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: Colors.orange, size: 18),
                const SizedBox(width: 6),
                Text('🇹🇭 泰语收藏 ($thaiFavCount)'),
              ],
            ),
          ),
          DropdownMenuItem(
            value: _engFavKey,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: Colors.blue, size: 18),
                const SizedBox(width: 6),
                Text('🇬🇧 英语收藏 ($engFavCount)'),
              ],
            ),
          ),
          ..._scenes.map((s) => DropdownMenuItem(
                value: s.key,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.key.startsWith('thai_'))
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.fiber_new, color: Colors.orange, size: 18),
                      ),
                    Flexible(child: Text('${s.zh} (${s.count}句)')),
                  ],
                ),
              )),
        ],
        onChanged: (value) {
          _tts.stop();
          _lastPosition[_selectedScene] = _currentIndex;
          setState(() {
            _selectedScene = value;
            _currentIndex = _lastPosition[value] ?? 0;
            final list = _currentList;
            if (_currentIndex >= list.length) _currentIndex = 0;
            _isPlaying = false;
            _playPhase = 0;
            // Initialize shuffle order for new scene
            if (_isShuffle) {
              _shuffleOrder = List.generate(list.length, (i) => i);
              _shuffleOrder.shuffle();
              _shufflePos = 0;
            }
          });
          _mediaSession.setPlaying(false);
        },
      ),
    );
  }

  Widget _buildCategoryFilter(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilterChip(
              label: const Text('全部'),
              selected: _categoryFilter == 0,
              onSelected: (_) {
                _tts.stop();
                setState(() {
                  _categoryFilter = 0;
                  _isPlaying = false;
                  _playPhase = 0;
                  _currentIndex = 0;
                  if (_isShuffle) {
                    final list = _currentList;
                    _shuffleOrder = List.generate(list.length, (i) => i);
                    _shuffleOrder.shuffle();
                    _shufflePos = 0;
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('🇹🇭 泰语'),
              selected: _categoryFilter == 1,
              selectedColor: Colors.orange.withValues(alpha: 0.2),
              onSelected: (_) {
                _tts.stop();
                setState(() {
                  _categoryFilter = 1;
                  _isPlaying = false;
                  _playPhase = 0;
                  _currentIndex = 0;
                  if (_isShuffle) {
                    final list = _currentList;
                    _shuffleOrder = List.generate(list.length, (i) => i);
                    _shuffleOrder.shuffle();
                    _shufflePos = 0;
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('🇬🇧 英语'),
              selected: _categoryFilter == 2,
              selectedColor: Colors.blue.withValues(alpha: 0.2),
              onSelected: (_) {
                _tts.stop();
                setState(() {
                  _categoryFilter = 2;
                  _isPlaying = false;
                  _playPhase = 0;
                  _currentIndex = 0;
                  if (_isShuffle) {
                    final list = _currentList;
                    _shuffleOrder = List.generate(list.length, (i) => i);
                    _shuffleOrder.shuffle();
                    _shufflePos = 0;
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('📚 Claire'),
              selected: _categoryFilter == 3,
              selectedColor: Colors.green.withValues(alpha: 0.2),
              onSelected: (_) {
                _tts.stop();
                setState(() {
                  _categoryFilter = 3;
                  _isPlaying = false;
                  _playPhase = 0;
                  _currentIndex = 0;
                  if (_isShuffle) {
                    final list = _currentList;
                    _shuffleOrder = List.generate(list.length, (i) => i);
                    _shuffleOrder.shuffle();
                    _shufflePos = 0;
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLangModeControl(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          Text('语言', style: theme.textTheme.labelSmall),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('中+英'),
            selected: _langMode == 0,
            onSelected: (_) {
              _tts.stop();
              setState(() { _langMode = 0; _isPlaying = false; _playPhase = 0; });
              _mediaSession.setPlaying(false);
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('中+英+泰'),
            selected: _langMode == 1,
            onSelected: (_) {
              _tts.stop();
              setState(() { _langMode = 1; _isPlaying = false; _playPhase = 0; });
              _mediaSession.setPlaying(false);
            },
          ),
          const Spacer(),
          // Compact natural English toggle
          GestureDetector(
            onTap: () => setState(() => _naturalEnglish = !_naturalEnglish),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: _naturalEnglish,
                  onChanged: (val) => setState(() => _naturalEnglish = val),
                  activeColor: theme.colorScheme.primary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                Text('自然', style: theme.textTheme.labelSmall?.copyWith(
                  color: _naturalEnglish ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedControl(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          Text('语速', style: theme.textTheme.labelSmall),
          const SizedBox(width: 4),
          Expanded(
            child: Slider(
              value: _speed,
              min: 0.5,
              max: 1.5,
              divisions: 10,
              label: '${_speed.toStringAsFixed(1)}x',
              onChanged: (value) async {
                setState(() => _speed = value);
                await _tts.setUserSpeed(value);
              },
            ),
          ),
          Text(
            '${_speed.toStringAsFixed(1)}x',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Shuffle toggle
          IconButton.filledTonal(
            onPressed: () {
              setState(() {
                _isShuffle = !_isShuffle;
                if (_isShuffle) {
                  final list = _currentList;
                  _shuffleOrder = List.generate(list.length, (i) => i);
                  _shuffleOrder.shuffle();
                  _shufflePos = 0;
                }
              });
            },
            icon: Icon(
              Icons.shuffle,
              color: _isShuffle ? theme.colorScheme.primary : theme.disabledColor,
            ),
            tooltip: _isShuffle ? '随机播放: 开' : '随机播放: 关',
          ),
          const SizedBox(width: 4),

          // Loop toggle
          IconButton.filledTonal(
            onPressed: () => setState(() => _isLooping = !_isLooping),
            icon: Icon(
              Icons.repeat,
              color: _isLooping ? theme.colorScheme.primary : theme.disabledColor,
            ),
            tooltip: _isLooping ? '循环播放: 开' : '循环播放: 关',
          ),
          const SizedBox(width: 4),

          // Previous
          IconButton.filledTonal(
            onPressed: _previous,
            icon: const Icon(Icons.skip_previous),
            iconSize: 28,
            tooltip: '上一句',
          ),
          const SizedBox(width: 6),

          // Play/Pause
          IconButton.filled(
            onPressed: _isPlaying ? _pause : _play,
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
            iconSize: 36,
            tooltip: _isPlaying ? '暂停' : '播放',
          ),
          const SizedBox(width: 6),

          // Next
          IconButton.filledTonal(
            onPressed: _next,
            icon: const Icon(Icons.skip_next),
            iconSize: 28,
            tooltip: '下一句',
          ),
          const SizedBox(width: 4),

          // Replay current
          IconButton.filledTonal(
            onPressed: () {
              _tts.stop();
              setState(() {
                _isPlaying = false;
                _playPhase = 0;
              });
              _mediaSession.setPlaying(false);
              Future.delayed(const Duration(milliseconds: 200), _play);
            },
            icon: const Icon(Icons.replay),
            tooltip: '重播当前',
          ),
        ],
      ),
    );
  }
}
