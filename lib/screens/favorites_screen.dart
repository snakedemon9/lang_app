import 'package:flutter/material.dart';
import '../models/sentence.dart';
import '../services/sentence_service.dart';
import '../services/progress_service.dart';
import '../services/tts_service.dart';
import 'scene_detail_screen.dart';
import 'phonetics_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> with AutomaticKeepAliveClientMixin {
  final SentenceService _sentenceService = SentenceService();
  final ProgressService _progress = ProgressService.instance;
  final TtsService _tts = TtsService.instance;

  int? _playingId;
  bool _loading = true;
  List<Sentence> _allSentences = [];

  int _favFilter = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _sentenceService.loadSentences();
    if (mounted) {
      setState(() {
        _allSentences = _sentenceService.allSentences;
        _loading = false;
      });
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<Sentence> _getFilteredFavorites() {
    final favIds = _progress.favorites;
    var favs = _allSentences.where((s) => favIds.contains(s.id)).toList();

    if (_favFilter == 1) {
      favs = favs.where((s) => s.scene.startsWith('thai_')).toList();
    } else if (_favFilter == 2) {
      favs = favs.where((s) => !s.scene.startsWith('thai_')).toList();
    }
    return favs;
  }

  List<Sentence> get _customSentences {
    return _allSentences.where((s) => s.id > 100000).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('我的'), centerTitle: true),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final favIds = _progress.favorites;
    final masteredIds = _progress.mastered;
    final hiddenIds = _progress.hidden;

    final allFavSentences = _allSentences.where((s) => favIds.contains(s.id)).toList();
    final thaiFavCount = allFavSentences.where((s) => s.scene.startsWith('thai_')).length;
    final engFavCount = allFavSentences.length - thaiFavCount;

    final filteredFavs = _getFilteredFavorites();
    final masteredSentences = _allSentences.where((s) => masteredIds.contains(s.id)).toList();
    final hiddenSentences = _allSentences.where((s) => hiddenIds.contains(s.id)).toList();

    final progress = ProgressService.instance;
    final accuracy = progress.totalTests > 0
        ? '${(progress.accuracy * 100).toStringAsFixed(0)}%'
        : '--';

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats row - compact, fixed height, no GridView
          Row(
            children: [
              Expanded(child: _buildStatCard(theme, Icons.translate, '总句数', '${_allSentences.length}', theme.colorScheme.primary,
                onTap: () => _navigateToDetail('全部句子', _allSentences))),
              const SizedBox(width: 8),
              Expanded(child: _buildStatCard(theme, Icons.check_circle, '已掌握', '${masteredIds.length}', Colors.green,
                onTap: masteredSentences.isNotEmpty ? () => _navigateToDetail('已掌握', masteredSentences) : null)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildStatCard(theme, Icons.star, '已收藏', '${favIds.length}', Colors.amber,
                onTap: allFavSentences.isNotEmpty ? () => _navigateToDetail('全部收藏', allFavSentences) : null)),
              const SizedBox(width: 8),
              Expanded(child: _buildStatCard(theme, Icons.trending_up, '正确率', accuracy, Colors.orange)),
            ],
          ),

          const SizedBox(height: 12),

          // Phonetics learning entry
          Card(
            child: ListTile(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PhoneticsScreen()),
                );
              },
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade400, Colors.orange.shade400],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.record_voice_over, color: Colors.white, size: 22),
              ),
              title: Text('音标学习', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              subtitle: Text('英语48音标 + 泰语音标', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            ),
          ),

          const SizedBox(height: 12),

          // Favorites section
          _buildFavoritesSection(theme, filteredFavs, allFavSentences.length, thaiFavCount, engFavCount),

          const SizedBox(height: 12),

          // Custom sentences
          _buildCustomSentencesSection(theme),

          const SizedBox(height: 12),

          // Mastered section
          _buildSection(
            theme,
            title: '已掌握 (${masteredSentences.length})',
            icon: Icons.check_circle,
            color: Colors.green,
            children: masteredSentences.isEmpty
                ? [Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('测试正确后会自动标记为已掌握',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  )]
                : masteredSentences.map((s) => _buildSentenceTile(theme, s)).toList(),
          ),

          if (hiddenSentences.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildCollapsedHiddenSection(theme, hiddenSentences),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(ThemeData theme, IconData icon, String label, String value, Color color, {VoidCallback? onTap}) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: color)),
                  Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToDetail(String title, List<Sentence> sentences) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SceneDetailScreen(
          sceneKey: title,
          sceneName: title,
          sentences: sentences,
        ),
      ),
    );
  }

  Widget _buildFavoritesSection(ThemeData theme, List<Sentence> filteredFavs, int totalCount, int thaiCount, int engCount) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Text('收藏 ($totalCount)', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(label: Text('全部 ($totalCount)'), selected: _favFilter == 0, onSelected: (_) => setState(() => _favFilter = 0)),
                  const SizedBox(width: 6),
                  FilterChip(label: Text('🇹🇭 泰语 ($thaiCount)'), selected: _favFilter == 1, selectedColor: Colors.orange.withValues(alpha: 0.2), onSelected: (_) => setState(() => _favFilter = 1)),
                  const SizedBox(width: 6),
                  FilterChip(label: Text('🇬🇧 英语 ($engCount)'), selected: _favFilter == 2, selectedColor: Colors.blue.withValues(alpha: 0.2), onSelected: (_) => setState(() => _favFilter = 2)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Divider(height: 1),
          if (filteredFavs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text('还没有收藏句子\n在场景详情页点击 ♡ 收藏',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...filteredFavs.map((s) => _buildSentenceTile(theme, s)),
        ],
      ),
    );
  }

  Widget _buildCollapsedHiddenSection(ThemeData theme, List<Sentence> hiddenSentences) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      initiallyExpanded: false,
      title: Row(
        children: [
          Icon(Icons.visibility_off, color: theme.colorScheme.onSurfaceVariant, size: 18),
          const SizedBox(width: 8),
          Text('已隐藏 (${hiddenSentences.length})',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      children: hiddenSentences.map((s) => _buildHiddenSentenceTile(theme, s)).toList(),
    );
  }

  Widget _buildSection(ThemeData theme, {required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildHiddenSentenceTile(ThemeData theme, Sentence s) {
    return ListTile(
      dense: true,
      leading: IconButton(
        icon: Icon(Icons.visibility_off, color: theme.colorScheme.onSurfaceVariant, size: 20),
        tooltip: '恢复显示',
        onPressed: () async { await _progress.toggleHidden(s.id); setState(() {}); },
      ),
      title: Text(s.zh, style: theme.textTheme.bodyMedium),
      subtitle: Text(s.en, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      trailing: IconButton(
        icon: Icon(Icons.restore, color: theme.colorScheme.primary, size: 20),
        tooltip: '恢复',
        onPressed: () async { await _progress.toggleHidden(s.id); setState(() {}); },
      ),
    );
  }

  Widget _buildSentenceTile(ThemeData theme, Sentence s) {
    final isPlaying = _playingId == s.id;
    final isMastered = _progress.isMastered(s.id);
    final isThaiScene = s.scene.startsWith('thai_');

    return ListTile(
      dense: true,
      leading: IconButton(
        icon: Icon(isPlaying ? Icons.volume_up : Icons.play_circle_outline,
          color: isPlaying ? theme.colorScheme.primary : null, size: 28),
        onPressed: isPlaying ? null : () async {
          setState(() => _playingId = s.id);
          if (isThaiScene && s.th.isNotEmpty) {
            await _tts.speakThai(s.th);
          } else {
            await _tts.speakEnglish(s.en);
          }
          if (mounted) setState(() => _playingId = null);
        },
      ),
      title: Text(s.zh, style: theme.textTheme.bodyMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.en, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          if (s.th.isNotEmpty)
            Text(s.th, style: const TextStyle(color: Color(0xFFE65100), fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (s.pron.isNotEmpty)
            Text('[ ${s.pron} ]',
              style: TextStyle(color: Colors.orange.shade400, fontSize: 10, fontStyle: FontStyle.italic),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isMastered) const Icon(Icons.check_circle, color: Colors.green, size: 18),
          IconButton(
            icon: Icon(Icons.star, color: Colors.amber, size: 20),
            onPressed: () async { await _progress.toggleFavorite(s.id); setState(() {}); },
          ),
        ],
      ),
    );
  }

  Widget _buildCustomSentencesSection(ThemeData theme) {
    final customs = _customSentences;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.edit_note, color: Colors.purple, size: 20),
                const SizedBox(width: 8),
                Text('我的句子 (${customs.length})', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                if (customs.isNotEmpty)
                  TextButton(onPressed: () => _navigateToDetail('我的句子', customs), child: const Text('查看全部')),
              ],
            ),
          ),
          const Divider(height: 1),
          if (customs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('还没有录入自定义句子',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text('点击右下角 ➕ 添加',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            )
          else
            ...customs.take(5).map((s) => _buildSentenceTile(theme, s)),
        ],
      ),
    );
  }
}
