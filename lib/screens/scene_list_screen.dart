import 'package:flutter/material.dart';
import '../models/sentence.dart';
import '../services/sentence_service.dart';
import '../services/progress_service.dart';
import 'scene_detail_screen.dart';

/// Icon map for scenes
const Map<String, IconData> _sceneIcons = {
  'greetings': Icons.waving_hand,
  'restaurant': Icons.restaurant,
  'shopping': Icons.shopping_bag,
  'numbers_time': Icons.numbers,
  'transport': Icons.directions_bus,
  'directions': Icons.map,
  'hotel': Icons.hotel,
  'phone': Icons.phone,
  'emergency': Icons.emergency,
  'social': Icons.people,
  'weather': Icons.cloud,
  'medical': Icons.local_hospital,
  'daily_life': Icons.coffee,
  'work': Icons.work,
  'feelings': Icons.emoji_emotions,
  'airport': Icons.flight,
  'bank': Icons.account_balance,
  'entertainment': Icons.sports_esports,
  'requests': Icons.front_hand,
  'thailand_special': Icons.temple_buddhist,
  'thai_01_greet': Icons.waving_hand,
  'thai_02_words': Icons.text_fields,
  'thai_03_numbers': Icons.pin,
  'thai_04_daily': Icons.chat_bubble_outline,
  'thai_05_verbs': Icons.directions_run,
  'thai_06_dining': Icons.ramen_dining,
  'thai_07_phrases': Icons.record_voice_over,
  'claire_01': Icons.person_add,
  'claire_02': Icons.family_restroom,
  'claire_03': Icons.restaurant,
  'claire_04': Icons.shopping_cart,
  'claire_05': Icons.home_repair_service,
  'claire_06': Icons.flight,
  'claire_07': Icons.local_hospital,
  'claire_08': Icons.support_agent,
  'claire_09': Icons.handshake,
  'claire_10': Icons.favorite,
  'claire_11': Icons.emoji_emotions,
  'claire_12': Icons.event,
  'claire_13': Icons.work,
  'claire_14': Icons.coffee,
  'claire_15': Icons.newspaper,
  'claire_16': Icons.lightbulb,
};

class SceneListScreen extends StatefulWidget {
  const SceneListScreen({super.key});

  @override
  State<SceneListScreen> createState() => _SceneListScreenState();
}

class _SceneListScreenState extends State<SceneListScreen> {
  final SentenceService _service = SentenceService();
  List<({String key, String zh, int count})> _scenes = [];
  bool _loading = true;
  /// Category filter: 0=all, 1=thai, 2=english, 3=claire
  int _categoryFilter = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _service.loadSentences();
    if (mounted) {
      setState(() {
        _scenes = _service.getScenes();
        // Sort: thai_ scenes first (by key order), then others
        _scenes.sort((a, b) {
          final aThai = a.key.startsWith('thai_') && a.key != 'thailand_special';
          final bThai = b.key.startsWith('thai_') && b.key != 'thailand_special';
          final aClaire = a.key.startsWith('claire_');
          final bClaire = b.key.startsWith('claire_');
          // Order: thai first, then english, then claire
          if (aThai && !bThai) return -1;
          if (!aThai && bThai) return 1;
          if (aClaire && !bClaire && !aThai) return 1;
          if (!aClaire && bClaire && !bThai) return -1;
          return 0;
        });
        _loading = false;
      });
    }
  }

  List<({String key, String zh, int count})> get _filteredScenes {
    if (_categoryFilter == 0) return _scenes;
    return _scenes.where((s) {
      final isThai = s.key.startsWith('thai_') && s.key != 'thailand_special';
      final isClaire = s.key.startsWith('claire_');
      final isEnglish = !isThai && !isClaire;
      if (_categoryFilter == 1) return isThai;
      if (_categoryFilter == 2) return isEnglish;
      if (_categoryFilter == 3) return isClaire;
      return true;
    }).toList();
  }

  List<Sentence> _getFavSentences({bool thaiOnly = false, bool engOnly = false}) {
    final favIds = ProgressService.instance.favorites;
    var favs = _service.allSentences.where((s) => favIds.contains(s.id)).toList();
    if (thaiOnly) favs = favs.where((s) => s.scene.startsWith('thai_')).toList();
    if (engOnly) favs = favs.where((s) => !s.scene.startsWith('thai_')).toList();
    return favs;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('场景浏览'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _scenes.isEmpty
              ? const Center(child: Text('没有找到场景数据'))
              : Column(
                  children: [
                    // Category filter
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('全部'),
                              selected: _categoryFilter == 0,
                              onSelected: (_) => setState(() => _categoryFilter = 0),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('🇹🇭 泰语'),
                              selected: _categoryFilter == 1,
                              selectedColor: Colors.orange.withValues(alpha: 0.2),
                              onSelected: (_) => setState(() => _categoryFilter = 1),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('🇬🇧 英语'),
                              selected: _categoryFilter == 2,
                              selectedColor: Colors.blue.withValues(alpha: 0.2),
                              onSelected: (_) => setState(() => _categoryFilter = 2),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('📚 Claire'),
                              selected: _categoryFilter == 3,
                              selectedColor: Colors.green.withValues(alpha: 0.2),
                              onSelected: (_) => setState(() => _categoryFilter = 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    // Favorites quick access cards
                    _buildFavoritesRow(theme),
                    const Divider(height: 1),
                    // Grid
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _filteredScenes.length,
                        itemBuilder: (context, index) {
                          final scene = _filteredScenes[index];
                    final icon = _sceneIcons[scene.key] ?? Icons.category;
                    final color = _getColorForIndex(index);
                    final isThaiScene = scene.key.startsWith('thai_') && scene.key != 'thailand_special';

                    return Card(
                      clipBehavior: Clip.antiAlias,
                      elevation: 2,
                      shape: isThaiScene
                          ? RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.orange.withValues(alpha: 0.5), width: 1.5),
                            )
                          : null,
                      child: InkWell(
                        onTap: () {
                          final sentences = _service.getByScene(scene.key);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SceneDetailScreen(
                                sceneKey: scene.key,
                                sceneName: scene.zh,
                                sentences: sentences,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(icon, size: 28, color: color),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                scene.zh,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${scene.count} 句',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                      ),
                    ),
                  ],
                ),
    );
  }

  Color _getColorForIndex(int index) {
    const colors = [
      Colors.teal,
      Colors.deepOrange,
      Colors.indigo,
      Colors.amber,
      Colors.pink,
      Colors.cyan,
      Colors.purple,
      Colors.green,
      Colors.blue,
      Colors.red,
      Colors.lime,
      Colors.brown,
      Colors.orange,
      Colors.lightBlue,
      Colors.deepPurple,
      Colors.yellow,
      Colors.blueGrey,
      Colors.lightGreen,
      Colors.blue,
      Colors.pink,
    ];
    return colors[index % colors.length];
  }

  Widget _buildFavoritesRow(ThemeData theme) {
    final favIds = ProgressService.instance.favorites;
    final allFav = _service.allSentences.where((s) => favIds.contains(s.id)).toList();
    final thaiFav = allFav.where((s) => s.scene.startsWith('thai_')).toList();
    final engFav = allFav.where((s) => !s.scene.startsWith('thai_')).toList();

    if (allFav.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFavChip(theme, '⭐ 全部收藏', allFav.length, Colors.amber, allFav),
            const SizedBox(width: 8),
            _buildFavChip(theme, '🇹🇭 泰语收藏', thaiFav.length, Colors.orange, thaiFav),
            const SizedBox(width: 8),
            _buildFavChip(theme, '🇬🇧 英语收藏', engFav.length, Colors.blue, engFav),
          ],
        ),
      ),
    );
  }

  Widget _buildFavChip(ThemeData theme, String label, int count, Color color, List<Sentence> sentences) {
    return ActionChip(
      avatar: Icon(Icons.star, color: color, size: 16),
      label: Text('$label ($count)'),
      labelStyle: theme.textTheme.bodySmall?.copyWith(color: color),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      onPressed: () {
        if (sentences.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SceneDetailScreen(
              sceneKey: label,
              sceneName: label,
              sentences: sentences,
            ),
          ),
        );
      },
    );
  }
}
