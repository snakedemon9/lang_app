import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/sentence.dart';
import '../services/sentence_service.dart';
import '../services/progress_service.dart';

class AddSentenceScreen extends StatefulWidget {
  const AddSentenceScreen({super.key});

  @override
  State<AddSentenceScreen> createState() => _AddSentenceScreenState();
}

class _AddSentenceScreenState extends State<AddSentenceScreen> {
  final _zhController = TextEditingController();
  final _enController = TextEditingController();
  final _thController = TextEditingController();
  final _pronController = TextEditingController();
  final _noteController = TextEditingController();

  String? _selectedScene;
  bool _isTranslating = false;
  bool _isSaving = false;
  String? _error;

  // Available scenes for tagging
  static const List<MapEntry<String, String>> _scenes = [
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

  @override
  void dispose() {
    _zhController.dispose();
    _enController.dispose();
    _thController.dispose();
    _pronController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _autoTranslate() async {
    final zh = _zhController.text.trim();
    if (zh.isEmpty) return;

    setState(() {
      _isTranslating = true;
      _error = null;
    });

    try {
      // Translate zh→en
      final enResult = await _translate(zh, 'zh-CN', 'en');
      if (enResult != null) _enController.text = enResult;

      // Translate zh→th
      final thResult = await _translate(zh, 'zh-CN', 'th');
      if (thResult != null) _thController.text = thResult;

      // Try to get Thai pronunciation from en→th transliteration
      // (Most APIs don't provide romanization, so we skip for now)
    } catch (e) {
      setState(() => _error = '翻译失败: $e');
    }

    setState(() => _isTranslating = false);
  }

  Future<String?> _translate(String text, String from, String to) async {
    // Try MyMemory first
    try {
      final url = Uri.parse(
        'https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(text)}&langpair=$from|$to',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final translated = data['responseData']?['translatedText'] as String?;
        if (translated != null && translated.isNotEmpty && translated != text) {
          return translated;
        }
      }
    } catch (_) {}

    // Fallback: try another free API
    try {
      final url = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$from&tl=$to&dt=t&q=${Uri.encodeComponent(text)}',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List && data.isNotEmpty && data[0] is List) {
          final parts = (data[0] as List).whereType<List>().map((e) => e[0]?.toString() ?? '').toList();
          final result = parts.join();
          if (result.isNotEmpty) return result;
        }
      }
    } catch (_) {}

    return null;
  }

  Future<void> _save() async {
    final zh = _zhController.text.trim();
    final en = _enController.text.trim();
    final th = _thController.text.trim();
    final pron = _pronController.text.trim();
    final note = _noteController.text.trim();
    final scene = _selectedScene ?? 'custom';

    if (zh.isEmpty) {
      setState(() => _error = '请输入中文');
      return;
    }
    if (en.isEmpty) {
      setState(() => _error = '请输入或自动翻译英文');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Save to SharedPreferences
      final customSentences = await _loadCustomSentences();

      // Find scene_zh
      final sceneEntry = _scenes.firstWhere(
        (e) => e.key == scene,
        orElse: () => const MapEntry('custom', '📝 自定义'),
      );

      final newId = DateTime.now().millisecondsSinceEpoch;
      customSentences.add({
        'id': newId,
        'scene': scene,
        'scene_zh': sceneEntry.value.replaceAll(RegExp(r'^[^\s]+\s'), ''),
        'difficulty': 1,
        'zh': zh,
        'en': en,
        'th': th,
        'pron': pron,
        'note': note,
        'custom': true,
      });

      await _saveCustomSentences(customSentences);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ 已保存！'), duration: Duration(seconds: 1)),
        );
        Navigator.pop(context, true); // return true to indicate saved
      }
    } catch (e) {
      setState(() => _error = '保存失败: $e');
    }

    setState(() => _isSaving = false);
  }

  Future<List<Map<String, dynamic>>> _loadCustomSentences() async {
    final prefs = await ProgressService.instance.getPrefs();
    final str = prefs.getString('lang_app_custom_sentences');
    if (str != null) {
      return (json.decode(str) as List).cast<Map<String, dynamic>>();
    }
    return [];
  }

  Future<void> _saveCustomSentences(List<Map<String, dynamic>> sentences) async {
    final prefs = await ProgressService.instance.getPrefs();
    await prefs.setString('lang_app_custom_sentences', json.encode(sentences));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('添加句子'),
        centerTitle: true,
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: const Icon(Icons.check, size: 20),
            label: const Text('保存'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Scene selector
            Text('选择标签', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedScene ?? 'custom',
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.label),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: _scenes.map((e) => DropdownMenuItem(
                value: e.key,
                child: Text(e.value),
              )).toList(),
              onChanged: (val) => setState(() => _selectedScene = val),
            ),
            const SizedBox(height: 16),

            // Chinese input
            Text('中文 *', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            TextField(
              controller: _zhController,
              decoration: InputDecoration(
                hintText: '输入中文句子',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixIcon: IconButton(
                  icon: _isTranslating
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.translate),
                  tooltip: '自动翻译',
                  onPressed: _isTranslating ? null : _autoTranslate,
                ),
              ),
              maxLines: 2,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),

            // English input
            Text('English *', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            TextField(
              controller: _enController,
              decoration: InputDecoration(
                hintText: 'English translation',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              maxLines: 2,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),

            // Thai input
            Text('泰语 ภาษาไทย', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            TextField(
              controller: _thController,
              decoration: InputDecoration(
                hintText: 'คำแปลภาษาไทย',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              maxLines: 2,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),

            // Pronunciation
            Text('音标 (罗马音)', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            TextField(
              controller: _pronController,
              decoration: InputDecoration(
                hintText: '如: sa-wat-dee',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),

            // Note
            Text('备注', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                hintText: '可选备注',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 16),

            // Error message
            if (_error != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
              const SizedBox(height: 16),
            ],

            // Translate button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isTranslating ? null : _autoTranslate,
                icon: _isTranslating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.translate),
                label: Text(_isTranslating ? '翻译中...' : '自动翻译英文和泰语'),
              ),
            ),
            const SizedBox(height: 8),

            // Save button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(_isSaving ? '保存中...' : '保存句子'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
