import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sentence.dart';
import '../services/tts_service.dart';
import '../services/progress_service.dart';
import '../services/sentence_service.dart';

class SceneDetailScreen extends StatefulWidget {
  final String sceneKey;
  final String sceneName;
  final List<Sentence> sentences;

  const SceneDetailScreen({
    super.key,
    required this.sceneKey,
    required this.sceneName,
    required this.sentences,
  });

  @override
  State<SceneDetailScreen> createState() => _SceneDetailScreenState();
}

class _SceneDetailScreenState extends State<SceneDetailScreen> {
  final TtsService _tts = TtsService.instance;
  final ProgressService _progress = ProgressService.instance;
  final SentenceService _sentenceService = SentenceService();
  int? _playingId;
  int _playingLang = 0; // 0=en, 1=th
  int _difficultyFilter = 0;

  List<Sentence> get _filteredSentences {
    final hiddenIds = _progress.hidden;
    var list = widget.sentences.where((s) => !hiddenIds.contains(s.id)).toList();
    if (_difficultyFilter != 0) {
      list = list.where((s) => s.difficulty == _difficultyFilter).toList();
    }
    return list;
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _playSentence(Sentence sentence, {bool thai = false}) async {
    setState(() {
      _playingId = sentence.id;
      _playingLang = thai ? 1 : 0;
    });
    if (thai && sentence.th.isNotEmpty) {
      final ok = await _tts.speakThai(sentence.th);
      if (!ok && mounted) {
        // Thai not supported, show a snackbar
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('设备不支持泰语发音，请安装Google TTS泰语语音包'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } else {
      await _tts.speakEnglish(sentence.en);
    }
    if (mounted) {
      setState(() {
        _playingId = null;
        _playingLang = 0;
      });
    }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredSentences;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sceneName),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Difficulty filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('全部'),
                    selected: _difficultyFilter == 0,
                    onSelected: (_) => setState(() => _difficultyFilter = 0),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('基础'),
                    selected: _difficultyFilter == 1,
                    selectedColor: Colors.green.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _difficultyFilter = 1),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('进阶'),
                    selected: _difficultyFilter == 2,
                    selectedColor: Colors.orange.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _difficultyFilter = 2),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('挑战'),
                    selected: _difficultyFilter == 3,
                    selectedColor: Colors.red.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _difficultyFilter = 3),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${filtered.length} 句',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),

          // Sentence list
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        '没有可显示的句子\n（可能已被隐藏）',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final s = filtered[index];
                final isPlaying = _playingId == s.id;
                final isFav = _progress.isFavorite(s.id);
                final isMastered = _progress.isMastered(s.id);
                final diffColor = _difficultyColor(s.difficulty);

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  onLongPress: s.id > 100000 ? () => _editCustomSentence(context, s) : null,
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          isPlaying && _playingLang == 0 ? Icons.volume_up : Icons.play_circle_outline,
                          color: isPlaying && _playingLang == 0 ? theme.colorScheme.primary : null,
                        ),
                        onPressed: isPlaying ? null : () => _playSentence(s),
                        tooltip: '英文发音',
                      ),
                      if (s.th.isNotEmpty)
                        IconButton(
                          icon: Icon(
                            isPlaying && _playingLang == 1 ? Icons.volume_up : Icons.record_voice_over,
                            color: isPlaying && _playingLang == 1 ? Colors.orange : Colors.orange.withValues(alpha: 0.6),
                            size: 20,
                          ),
                          onPressed: isPlaying ? null : () => _playSentence(s, thai: true),
                          tooltip: '泰语发音',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: diffColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _difficultyLabel(s.difficulty),
                          style: TextStyle(
                            fontSize: 10,
                            color: diffColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.zh,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.en,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (s.th.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              s.th,
                              style: const TextStyle(
                                color: Color(0xFFE65100),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        if (s.pron.isNotEmpty || s.pronZh.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              [
                                if (s.pronZh.isNotEmpty) s.pronZh,
                                if (s.pron.isNotEmpty) '[ ${s.pron} ]',
                              ].join('  '),
                              style: TextStyle(
                                color: Colors.orange.shade400,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isMastered)
                        const Icon(Icons.check_circle, color: Colors.green, size: 16),
                      IconButton(
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.red : null,
                          size: 20,
                        ),
                        onPressed: () async {
                          await _progress.toggleFavorite(s.id);
                          setState(() {});
                        },
                      ),
                      // Hide button
                      IconButton(
                        icon: Icon(
                          Icons.visibility_off,
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                          size: 18,
                        ),
                        onPressed: () async {
                          await _progress.hideSentence(s.id);
                          setState(() {});
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('已隐藏: ${s.en}'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                        tooltip: '不再听',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static const List<MapEntry<String, String>> _sceneTags = [
    MapEntry('custom', '📝 自定义'),
    MapEntry('thai_01_greet', '🇹🇭 泰语·问候礼貌'),
    MapEntry('thai_02_words', '🇹🇭 泰语·代词与是非'),
    MapEntry('thai_03_numbers', '🇹🇭 泰语·数字金额'),
    MapEntry('thai_04_daily', '🇹🇭 泰语·日常词汇'),
    MapEntry('thai_05_verbs', '🇹🇭 泰语·常用动词'),
    MapEntry('thai_06_dining', '🇹🇭 泰语·点餐用语'),
    MapEntry('thai_07_phrases', '🇹🇭 泰语·生存实用句'),
    MapEntry('greetings', '打招呼与寒暄'),
    MapEntry('restaurant', '餐厅用餐'),
    MapEntry('shopping', '购物'),
    MapEntry('transport', '交通出行'),
    MapEntry('directions', '问路'),
    MapEntry('hotel', '酒店住宿'),
    MapEntry('daily_life', '日常生活'),
    MapEntry('feelings', '情绪表达'),
    MapEntry('entertainment', '娱乐休闲'),
    MapEntry('social', '社交闲聊'),
    MapEntry('work', '工作职场'),
    MapEntry('emergency', '紧急情况'),
    MapEntry('medical', '医疗'),
    MapEntry('thailand_special', '泰国特色'),
  ];

  Future<void> _editCustomSentence(BuildContext context, Sentence s) async {
    final zhCtl = TextEditingController(text: s.zh);
    final enCtl = TextEditingController(text: s.en);
    final thCtl = TextEditingController(text: s.th);
    final pronCtl = TextEditingController(text: s.pron);
    final noteCtl = TextEditingController(text: s.note);
    String selectedScene = s.scene;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('编辑句子'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedScene,
                  decoration: const InputDecoration(
                    labelText: '分类',
                    prefixIcon: Icon(Icons.label),
                  ),
                  items: _sceneTags.map((e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedScene = val ?? 'custom'),
                ),
                const SizedBox(height: 12),
                TextField(controller: zhCtl, decoration: const InputDecoration(labelText: '中文'), maxLines: 2),
                const SizedBox(height: 8),
                TextField(controller: enCtl, decoration: const InputDecoration(labelText: 'English'), maxLines: 2),
                const SizedBox(height: 8),
                TextField(controller: thCtl, decoration: const InputDecoration(labelText: '泰语'), maxLines: 2),
                const SizedBox(height: 8),
                TextField(controller: pronCtl, decoration: const InputDecoration(labelText: '音标')),
                const SizedBox(height: 8),
                TextField(controller: noteCtl, decoration: const InputDecoration(labelText: '备注')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                // Delete this sentence from custom list
                final prefs = await SharedPreferences.getInstance();
                final str = prefs.getString('lang_app_custom_sentences');
                if (str != null) {
                  final list = (json.decode(str) as List).cast<Map<String, dynamic>>();
                  list.removeWhere((m) => m['id'] == s.id);
                  final sceneEntry = _sceneTags.firstWhere(
                    (e) => e.key == selectedScene,
                    orElse: () => const MapEntry('custom', '📝 自定义'),
                  );
                  list.add({
                    'id': s.id,
                    'scene': selectedScene,
                    'scene_zh': sceneEntry.value.replaceAll(RegExp(r'^[^\s]+\s'), ''),
                    'difficulty': 1,
                    'zh': zhCtl.text.trim(),
                    'en': enCtl.text.trim(),
                    'th': thCtl.text.trim(),
                    'pron': pronCtl.text.trim(),
                    'note': noteCtl.text.trim(),
                    'custom': true,
                  });
                  await prefs.setString('lang_app_custom_sentences', json.encode(list));
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('保存'),
            ),
            FilledButton.icon(
              onPressed: () async {
                // Delete this sentence
                final prefs = await SharedPreferences.getInstance();
                final str = prefs.getString('lang_app_custom_sentences');
                if (str != null) {
                  final list = (json.decode(str) as List).cast<Map<String, dynamic>>();
                  list.removeWhere((m) => m['id'] == s.id);
                  await prefs.setString('lang_app_custom_sentences', json.encode(list));
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              icon: const Icon(Icons.delete, size: 18),
              label: const Text('删除'),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
            ),
          ],
        ),
      ),
    );

    zhCtl.dispose();
    enCtl.dispose();
    thCtl.dispose();
    pronCtl.dispose();
    noteCtl.dispose();

    if (saved == true) {
      _sentenceService.clearCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已更新'), duration: Duration(seconds: 1)),
        );
      }
    }
  }
}
