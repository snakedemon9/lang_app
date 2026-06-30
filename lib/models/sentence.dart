class Sentence {
  final int id;
  final String scene;
  final String sceneZh;
  final int difficulty;
  final String zh;
  final String en;
  final String th;
  final String pron;  // Thai pronunciation (romanized, e.g. "sa-wat-dee")
  final String pronZh;  // Chinese transliteration (e.g. "萨瓦迪")
  final String note;

  const Sentence({
    required this.id,
    required this.scene,
    required this.sceneZh,
    required this.difficulty,
    required this.zh,
    required this.en,
    required this.th,
    this.pron = '',
    this.pronZh = '',
    required this.note,
  });

  factory Sentence.fromJson(Map<String, dynamic> json) {
    return Sentence(
      id: json['id'] as int,
      scene: json['scene'] as String,
      sceneZh: json['scene_zh'] as String,
      difficulty: json['difficulty'] as int,
      zh: json['zh'] as String,
      en: json['en'] as String,
      th: json['th'] as String? ?? '',
      pron: json['pron'] as String? ?? '',
      pronZh: json['pron_zh'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scene': scene,
      'scene_zh': sceneZh,
      'difficulty': difficulty,
      'zh': zh,
      'en': en,
      'th': th,
      'pron': pron,
      'pron_zh': pronZh,
      'note': note,
    };
  }

  @override
  String toString() => 'Sentence(id: $id, zh: $zh, en: $en)';
}
