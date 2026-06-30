# 🗣️ Language Learning App

Flutter 语言学习 App — 支持22个场景 + 16个 Claire 单元 + 泰语入门，随机播放模式，英语自然发音，蓝牙控制。

## 📱 功能

- **22 场景** 日常英语 (sentences.json / sentences-full.json)
- **16 Claire 单元** 高频英文句 (claire_sentences.json, 453句)
- **泰语入门** (thai_basics 系列JSON)
- **播放模式**: 顺序 / 随机 (shuffle)
- **TTS**: 英语自然发音
- **蓝牙控制**: MediaSession 支持耳机按键
- **收藏 & 自定义句子**

## 📂 项目结构

```
lib/
├── main.dart
├── models/
│   └── sentence.dart
├── screens/
│   ├── home_screen.dart
│   ├── scene_list_screen.dart
│   ├── scene_detail_screen.dart
│   ├── player_screen.dart
│   ├── favorites_screen.dart
│   ├── phonetics_screen.dart
│   ├── add_sentence_screen.dart
│   └── test_screen.dart
├── services/
│   ├── sentence_service.dart
│   ├── speech_service.dart
│   ├── tts_service.dart
│   ├── progress_service.dart
│   └── media_session_service.dart
└── widgets/

assets/
├── sentences.json
├── sentences-full.json
├── claire_sentences.json
├── thai_basics_v2.json
├── thai_basics_add.json
├── thai_basics_add2.json
├── thai_reorg.json
└── expansion_add.json
```

## 🔧 技术栈

- **Flutter** 3.44.0
- **Dart**
- **TTS**: flutter_tts
- **音频**: just_audio / media_session
- **存储**: shared_preferences

## 📝 开发历程

| 版本 | 内容 |
|------|------|
| V0.1-V0.5 | 基础场景播放、TTS、收藏 |
| V0.6 | 泰语入门 + 扩展句子 |
| V0.7 | Claire 16单元 (453句) + 随机播放 + shuffle按钮 |

### 开发环境

- Flutter: C:\Users\snakedemon\flutter (3.44.0)
- JAVA_HOME: C:\Program Files\PDF24\jre
- Android SDK: %LOCALAPPDATA%\Android\Sdk, NDK 28.2.13676358
- 部署目标: Samsung SM S938B (Android 16)

## 📖 开发记忆

详见 `docs/` 目录，包含：
- 开发日志和版本记录
- 设计决策和架构说明
- AI 助手 (小虾) 的开发上下文

---

Built with ❤️ by Paul Lee + 小虾 🦐
