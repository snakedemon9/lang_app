import 'package:flutter/material.dart';
import '../services/tts_service.dart';

/// A single phonetic entry
class PhoneticItem {
  final String symbol;       // IPA symbol, e.g. /iː/
  final String pronZh;       // 中文谐音
  final String example;      // Example word(s)
  final String exampleZh;    // Example word Chinese meaning
  final String type;         // 分类: 'vowel', 'consonant', 'diphthong', 'tone', etc.

  const PhoneticItem({
    required this.symbol,
    required this.pronZh,
    required this.example,
    required this.exampleZh,
    required this.type,
  });
}

// ─── English Phonetics Data (48 phonemes) ───

const List<PhoneticItem> englishVowels = [
  PhoneticItem(symbol: '/iː/', pronZh: '衣—', example: 'see, eat, she', exampleZh: '看见、吃、她', type: 'vowel'),
  PhoneticItem(symbol: '/ɪ/', pronZh: '衣（短）', example: 'sit, bit, fish', exampleZh: '坐、一点、鱼', type: 'vowel'),
  PhoneticItem(symbol: '/e/', pronZh: '诶', example: 'bed, head, red', exampleZh: '床、头、红', type: 'vowel'),
  PhoneticItem(symbol: '/æ/', pronZh: '哎（大口）', example: 'cat, bad, man', exampleZh: '猫、坏、男人', type: 'vowel'),
  PhoneticItem(symbol: '/ɑː/', pronZh: '啊—', example: 'car, far, heart', exampleZh: '车、远、心', type: 'vowel'),
  PhoneticItem(symbol: '/ɒ/', pronZh: '奥（短）', example: 'hot, dog, box', exampleZh: '热、狗、盒子', type: 'vowel'),
  PhoneticItem(symbol: '/ɔː/', pronZh: '奥—', example: 'saw, call, door', exampleZh: '看见、打电话、门', type: 'vowel'),
  PhoneticItem(symbol: '/ʊ/', pronZh: '乌（短）', example: 'put, good, book', exampleZh: '放、好、书', type: 'vowel'),
  PhoneticItem(symbol: '/uː/', pronZh: '乌—', example: 'food, blue, moon', exampleZh: '食物、蓝、月亮', type: 'vowel'),
  PhoneticItem(symbol: '/ʌ/', pronZh: '阿（短）', example: 'cup, love, sun', exampleZh: '杯子、爱、太阳', type: 'vowel'),
  PhoneticItem(symbol: '/ɜː/', pronZh: '额—', example: 'bird, work, learn', exampleZh: '鸟、工作、学', type: 'vowel'),
  PhoneticItem(symbol: '/ə/', pronZh: '额（轻）', example: 'about, sofa, teacher', exampleZh: '关于、沙发、老师', type: 'vowel'),
];

const List<PhoneticItem> englishDiphthongs = [
  PhoneticItem(symbol: '/eɪ/', pronZh: '诶衣', example: 'day, name, say', exampleZh: '天、名字、说', type: 'diphthong'),
  PhoneticItem(symbol: '/aɪ/', pronZh: '爱', example: 'my, fly, time', exampleZh: '我的、飞、时间', type: 'diphthong'),
  PhoneticItem(symbol: '/ɔɪ/', pronZh: '奥衣', example: 'boy, oil, enjoy', exampleZh: '男孩、油、享受', type: 'diphthong'),
  PhoneticItem(symbol: '/aʊ/', pronZh: '奥（滑动）', example: 'now, cow, house', exampleZh: '现在、牛、房子', type: 'diphthong'),
  PhoneticItem(symbol: '/əʊ/', pronZh: '欧', example: 'go, no, home', exampleZh: '去、不、家', type: 'diphthong'),
  PhoneticItem(symbol: '/ɪə/', pronZh: '衣额', example: 'ear, here, near', exampleZh: '耳朵、这里、近', type: 'diphthong'),
  PhoneticItem(symbol: '/eə/', pronZh: '诶额', example: 'air, care, hair', exampleZh: '空气、关心、头发', type: 'diphthong'),
  PhoneticItem(symbol: '/ʊə/', pronZh: '乌额', example: 'tour, poor, sure', exampleZh: '旅行、穷、确定', type: 'diphthong'),
];

const List<PhoneticItem> englishConsonants = [
  PhoneticItem(symbol: '/p/', pronZh: '坡（轻）', example: 'pen, stop, map', exampleZh: '笔、停、地图', type: 'consonant'),
  PhoneticItem(symbol: '/b/', pronZh: '波', example: 'bag, job, cab', exampleZh: '包、工作、出租车', type: 'consonant'),
  PhoneticItem(symbol: '/t/', pronZh: '特（轻）', example: 'tea, cat, water', exampleZh: '茶、猫、水', type: 'consonant'),
  PhoneticItem(symbol: '/d/', pronZh: '得', example: 'day, bed, door', exampleZh: '天、床、门', type: 'consonant'),
  PhoneticItem(symbol: '/k/', pronZh: '克（轻）', example: 'key, book, school', exampleZh: '钥匙、书、学校', type: 'consonant'),
  PhoneticItem(symbol: '/g/', pronZh: '格', example: 'go, bag, girl', exampleZh: '去、包、女孩', type: 'consonant'),
  PhoneticItem(symbol: '/f/', pronZh: '夫', example: 'fan, phone, leaf', exampleZh: '风扇、电话、叶子', type: 'consonant'),
  PhoneticItem(symbol: '/v/', pronZh: '乌（咬唇）', example: 'van, love, very', exampleZh: '货车、爱、非常', type: 'consonant'),
  PhoneticItem(symbol: '/θ/', pronZh: '丝（咬舌）', example: 'think, bath, math', exampleZh: '想、洗澡、数学', type: 'consonant'),
  PhoneticItem(symbol: '/ð/', pronZh: '泽（咬舌）', example: 'this, the, mother', exampleZh: '这个、这、妈妈', type: 'consonant'),
  PhoneticItem(symbol: '/s/', pronZh: '丝', example: 'see, class, bus', exampleZh: '看见、课、公交', type: 'consonant'),
  PhoneticItem(symbol: '/z/', pronZh: '滋', example: 'zoo, has, busy', exampleZh: '动物园、有、忙', type: 'consonant'),
  PhoneticItem(symbol: '/ʃ/', pronZh: '诗', example: 'she, fish, sugar', exampleZh: '她、鱼、糖', type: 'consonant'),
  PhoneticItem(symbol: '/ʒ/', pronZh: '日（法语感）', example: 'vision, pleasure, measure', exampleZh: '视觉、 pleasure、测量', type: 'consonant'),
  PhoneticItem(symbol: '/h/', pronZh: '喝', example: 'hat, hot, house', exampleZh: '帽子、热、房子', type: 'consonant'),
  PhoneticItem(symbol: '/tʃ/', pronZh: '吃', example: 'chair, watch, cheese', exampleZh: '椅子、手表、奶酪', type: 'consonant'),
  PhoneticItem(symbol: '/dʒ/', pronZh: '杰', example: 'judge, job, orange', exampleZh: ' judge、工作、橙子', type: 'consonant'),
  PhoneticItem(symbol: '/m/', pronZh: '姆', example: 'man, name, time', exampleZh: '男人、名字、时间', type: 'consonant'),
  PhoneticItem(symbol: '/n/', pronZh: '恩', example: 'no, sun, rain', exampleZh: '不、太阳、雨', type: 'consonant'),
  PhoneticItem(symbol: '/ŋ/', pronZh: '嗯（鼻音）', example: 'sing, ring, long', exampleZh: '唱、戒指、长', type: 'consonant'),
  PhoneticItem(symbol: '/l/', pronZh: '尔', example: 'leg, ball, love', exampleZh: '腿、球、爱', type: 'consonant'),
  PhoneticItem(symbol: '/r/', pronZh: '若', example: 'red, run, right', exampleZh: '红、跑、对', type: 'consonant'),
  PhoneticItem(symbol: '/j/', pronZh: '耶', example: 'yes, you, year', exampleZh: '是、你、年', type: 'consonant'),
  PhoneticItem(symbol: '/w/', pronZh: '乌（双唇）', example: 'we, win, water', exampleZh: '我们、赢、水', type: 'consonant'),
];

// ─── Thai Phonetics Data ───

const List<PhoneticItem> thaiConsonants = [
  // Mid class
  PhoneticItem(symbol: 'ก / g', pronZh: '哥（轻）', example: 'ไก่ (gài) 鸡', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'จ / j', pronZh: '记', example: 'จาน (jaan) 盘子', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'ฎ/ฏ / dt', pronZh: '德（硬）', example: 'ปฏิบัติ (pà-tì-bàt) 执行', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'ด / d', pronZh: '德', example: 'ดี (dii) 好', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'ต / dt', pronZh: '德（硬）', example: 'ตา (dtaa) 眼睛', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'บ / b', pronZh: '波', example: 'บาน (baan) 开', exampleZh: '中辅音', type: 'thai_mid'),
  PhoneticItem(symbol: 'ป / bp', pronZh: '不（紧唇）', example: 'ปลา (bplaa) 鱼', exampleZh: '中辅音', type: 'thai_mid'),
  // High class
  PhoneticItem(symbol: 'ข / k', pronZh: '克（高）', example: 'ไข่ (kài) 蛋', exampleZh: '高辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ฃ/ค / kh', pronZh: '科', example: 'คน (khon) 人', exampleZh: '高/低辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ฉ / ch', pronZh: '吃（高）', example: 'ฉัน (chǎn) 我（女）', exampleZh: '高辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ถ/ฐ / th', pronZh: '特（高）', example: 'ถึง (thǔeng) 到达', exampleZh: '高辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ผ / ph', pronZh: '坡（高）', example: 'ผม (phǒm) 我（男）', exampleZh: '高辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ฝ / f', pronZh: '夫（高）', example: 'ฝน (fǒn) 雨', exampleZh: '高辅音', type: 'thai_high'),
  PhoneticItem(symbol: 'ส/ศ/ษ/ห / s-h', pronZh: '丝/喝', example: 'สวัสดี (sà-wàt-dii) 你好', exampleZh: '高辅音', type: 'thai_high'),
  // Low class
  PhoneticItem(symbol: 'ง / ng', pronZh: '嗯（鼻音）', example: 'งาน (ngaan) 工作', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'น / n', pronZh: '恩', example: 'น้ำ (nám) 水', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ม / m', pronZh: '姆', example: 'มา (maa) 来', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ย / y', pronZh: '耶', example: 'ยา (yaa) 药', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ร / r', pronZh: '勒（弹舌）', example: 'ราคา (raa-khaa) 价格', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ล / l', pronZh: '尔', example: 'ลง (long) 下', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ว / w', pronZh: '乌', example: 'ไว้ (wâi) 放', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ภ/พ / ph', pronZh: '坡', example: 'พี่ (phîi) 哥哥/姐姐', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ธ/ท / th', pronZh: '特', example: 'ทาน (thaan) 吃（敬语）', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ช/ฌ / ch', pronZh: '吃', example: 'ชา (chaa) 茶', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ซ / s', pronZh: '丝', example: 'แสง (sǎeng) 光', exampleZh: '低辅音', type: 'thai_low'),
  PhoneticItem(symbol: 'ฮ/ฮ / h', pronZh: '喝', example: 'หิว (hǐw) 饿', exampleZh: '低辅音', type: 'thai_low'),
];

const List<PhoneticItem> thaiVowels = [
  PhoneticItem(symbol: '–า / aa', pronZh: '啊—', example: 'มา (maa) 来', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ิ / i', pronZh: '衣（短）', example: 'มิก (mík) ?', exampleZh: '短元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ี / ii', pronZh: '衣—', example: 'ดี (dii) 好', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ุ / u', pronZh: '乌（短）', example: 'ดุ (dù) 训斥', exampleZh: '短元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ู / uu', pronZh: '乌—', example: 'ดู (duu) 看', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: 'เ– / ee', pronZh: '诶—', example: 'เตะ (tè) 踢', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: 'แ– / ɛɛ', pronZh: '哎—', example: 'แม่ (mɛ̂ɛ) 妈妈', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: 'โ– / oo', pronZh: '欧—', example: 'โต (dtoo) 大', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–อ / ɔɔ', pronZh: '奥—', example: 'ออก (ɔ̀ɔk) 出', exampleZh: '长元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ัว / ua', pronZh: '乌啊', example: 'นั่ง (nâng) 坐', exampleZh: '复合元音', type: 'thai_vowel'),
  PhoneticItem(symbol: 'เ–ีย / ia', pronZh: '衣啊', example: 'เสีย (sǐa) 坏', exampleZh: '复合元音', type: 'thai_vowel'),
  PhoneticItem(symbol: 'เ–ือ / üa', pronZh: '迂啊', example: 'เมือง (mɯ̄æng) 城市', exampleZh: '复合元音', type: 'thai_vowel'),
  PhoneticItem(symbol: '–ัวะ / ua（短）', pronZh: '乌啊（短）', example: 'หัว (hǔa) 头', exampleZh: '短复合', type: 'thai_vowel'),
  PhoneticItem(symbol: 'ใ– / ai', pronZh: '爱', example: 'ใหม่ (mài) 新', exampleZh: '特殊', type: 'thai_vowel'),
  PhoneticItem(symbol: 'ไ– / ai', pronZh: '爱', example: 'ไก่ (gài) 鸡', exampleZh: '特殊', type: 'thai_vowel'),
  PhoneticItem(symbol: 'เ–า / ao', pronZh: '奥（滑动）', example: 'เขา (kǎo) 他/她', exampleZh: '复合元音', type: 'thai_vowel'),
];

const List<PhoneticItem> thaiTones = [
  PhoneticItem(symbol: 'อ่า / ˆ', pronZh: '降调（à）', example: 'ม่า (mà) "吗？"（低沉）', exampleZh: '第三声调', type: 'tone'),
  PhoneticItem(symbol: 'อา / ¯', pronZh: '平调（ā）', example: 'มา (maa) 来（平稳）', exampleZh: '第一声调', type: 'tone'),
  PhoneticItem(symbol: 'อ๊ / ˊ', pronZh: '升调（á）', example: 'ม้า (má) 马（上扬）', exampleZh: '第五声调', type: 'tone'),
  PhoneticItem(symbol: 'อี่ / ˇ', pronZh: '低升调（ǎ）', example: 'หมี่ (mǐ) 面条（先降后升）', exampleZh: '第二声调', type: 'tone'),
  PhoneticItem(symbol: 'อี / ˋ', pronZh: '高降调（â）', example: 'หมี (mâ) 熊（急剧下降）', exampleZh: '第三声降调', type: 'tone'),
];

// ─── Screen ───

class PhoneticsScreen extends StatefulWidget {
  const PhoneticsScreen({super.key});

  @override
  State<PhoneticsScreen> createState() => _PhoneticsScreenState();
}

class _PhoneticsScreenState extends State<PhoneticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TtsService _tts = TtsService.instance;
  int? _playingIndex;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tts.stop();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _speakExample(String text, int index) async {
    setState(() => _playingIndex = index);
    // Extract the English part before parentheses
    final cleanText = text.split('(').first.trim();
    if (cleanText.isNotEmpty) {
      await _tts.speakEnglish(cleanText);
    }
    if (mounted) setState(() => _playingIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('音标学习'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.language), text: '英语音标'),
            Tab(icon: Icon(Icons.temple_buddhist), text: '泰语音标'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildEnglishTab(theme),
          _buildThaiTab(theme),
        ],
      ),
    );
  }

  // ─── English Tab ───

  Widget _buildEnglishTab(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildSectionHeader(theme, '元音（12个）', Colors.blue, '单母音'),
        ...englishVowels.asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key, isEnglish: true)),

        const SizedBox(height: 12),
        _buildSectionHeader(theme, '双元音（8个）', Colors.indigo, '滑动母音'),
        ...englishDiphthongs.asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 100, isEnglish: true)),

        const SizedBox(height: 12),
        _buildSectionHeader(theme, '辅音（24个）', Colors.teal, '子音'),
        ...englishConsonants.asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 200, isEnglish: true)),

        const SizedBox(height: 24),
        // Summary card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber.shade300, size: 32),
                const SizedBox(height: 8),
                Text('英语共48个音标', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  '20个元音 + 24个辅音 + 4个特殊\n点击 🔊 可听英语示例发音',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Thai Tab ───

  Widget _buildThaiTab(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildSectionHeader(theme, '辅音字母', Colors.orange, '44个字母分3类'),
        const SizedBox(height: 4),
        _buildSubHeader(theme, '中辅音（9个）', Colors.orange.shade300),
        ...thaiConsonants.where((p) => p.type == 'thai_mid').toList().asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 300, isEnglish: false)),

        _buildSubHeader(theme, '高辅音（11个）', Colors.orange.shade400),
        ...thaiConsonants.where((p) => p.type == 'thai_high').toList().asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 310, isEnglish: false)),

        _buildSubHeader(theme, '低辅音（24个）', Colors.orange.shade500),
        ...thaiConsonants.where((p) => p.type == 'thai_low').toList().asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 320, isEnglish: false)),

        const SizedBox(height: 12),
        _buildSectionHeader(theme, '元音', Colors.deepOrange, '32个元音形式'),
        ...thaiVowels.asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 400, isEnglish: false)),

        const SizedBox(height: 12),
        _buildSectionHeader(theme, '声调（5个）', Colors.red, '泰语是声调语言'),
        ...thaiTones.asMap().entries.map((e) =>
          _buildPhoneticCard(theme, e.value, e.key + 500, isEnglish: false)),

        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.tips_and_updates, color: Colors.orange.shade300, size: 32),
                const SizedBox(height: 8),
                Text('泰语发音要点', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  '• 44个辅音字母分高/中/低三类\n'
                  '• 不同类+声调符号 = 不同声调\n'
                  '• 长短元音有区别意义\n'
                  '• 句末礼貌词：男生说 ครับ(khrap)，女生说 ค่ะ(kha)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Components ───

  Widget _buildSectionHeader(ThemeData theme, String title, Color color, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                subtitle,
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

  Widget _buildSubHeader(ThemeData theme, String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4, left: 12),
      child: Text(
        title,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPhoneticCard(ThemeData theme, PhoneticItem item, int index, {required bool isEnglish}) {
    final isPlaying = _playingIndex == index;
    final cardColor = isEnglish ? Colors.blue : Colors.orange;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isEnglish ? () => _speakExample(item.example, index) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              // Symbol
              Container(
                width: 72,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.symbol,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cardColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 12),
              // Pronunciation + examples
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Chinese approximation
                    Row(
                      children: [
                        Icon(Icons.record_voice_over, size: 14, color: cardColor.withValues(alpha: 0.7)),
                        const SizedBox(width: 4),
                        Text(
                          item.pronZh,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: cardColor.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    // Example
                    Text(
                      item.example,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.exampleZh.isNotEmpty)
                      Text(
                        item.exampleZh,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              // Play button (English only)
              if (isEnglish)
                IconButton(
                  icon: Icon(
                    isPlaying ? Icons.volume_up : Icons.play_arrow,
                    color: isPlaying ? cardColor : cardColor.withValues(alpha: 0.5),
                    size: 22,
                  ),
                  onPressed: isPlaying ? null : () => _speakExample(item.example, index),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
