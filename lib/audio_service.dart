import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class AudioManifest {
  const AudioManifest(
      {required this.version,
      required this.pronunciation,
      required this.vocabulary,
      required this.guide,
      required this.effects,
      required this.music});
  final int version;
  final Map<String, List<String>> pronunciation;
  final Map<String, Set<String>> vocabulary;
  final Map<String, String> guide, effects, music;

  static Future<AudioManifest> load() async {
    final source =
        await rootBundle.loadString('assets/data/audio_manifest.json');
    return fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  static AudioManifest fromJson(Map<String, dynamic> json) {
    Map<String, String> stringMap(String key) =>
        (json[key] as Map<String, dynamic>)
            .map((id, value) => MapEntry(id, value as String));
    final pronunciationJson = json['pronunciation'] as Map<String, dynamic>;
    final vocabularyJson = json['vocabulary'];
    final vocabulary = vocabularyJson is List<dynamic>
        ? <String, Set<String>>{
            'bangla': vocabularyJson.cast<String>().toSet(),
          }
        : (vocabularyJson as Map<String, dynamic>).map(
            (language, value) => MapEntry(
              language,
              (value as List<dynamic>).cast<String>().toSet(),
            ),
          );
    return AudioManifest(
      version: json['version'] as int,
      pronunciation: pronunciationJson.map((language, value) =>
          MapEntry(language, (value as List<dynamic>).cast<String>())),
      vocabulary: vocabulary,
      guide: stringMap('guide'),
      effects: stringMap('effects'),
      music: stringMap('music'),
    );
  }

  String? lessonPath(String language, int index) {
    final clips = pronunciation[language];
    if (clips == null || index < 0 || index >= clips.length) return null;
    return 'assets/audio/voice/$language/${clips[index]}';
  }

  Iterable<String> get allPaths sync* {
    for (final entry in pronunciation.entries) {
      for (var index = 0; index < entry.value.length; index++) {
        yield lessonPath(entry.key, index)!;
      }
    }
    yield* guide.values;
    for (final entry in vocabulary.entries) {
      for (final id in entry.value) {
        yield 'assets/audio/vocabulary/${entry.key}/$id.mp3';
      }
    }
    yield* effects.values;
    yield* music.values;
  }
}

class AudioService with WidgetsBindingObserver {
  AudioService._();
  static final instance = AudioService._();

  AudioPlayer? _musicPlayer, _voicePlayer, _effectPlayer;
  AudioManifest? _manifest;
  bool _soundEnabled = true, _musicEnabled = true;
  bool _musicStarted = false, _pausedByLifecycle = false;
  String? _lastCue;
  DateTime _lastCueAt = DateTime.fromMillisecondsSinceEpoch(0);

  AudioManifest? get manifest => _manifest;
  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;

  bool get _nativeAudioAvailable => !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  void _ensurePlayers() {
    if (!_nativeAudioAvailable || _musicPlayer != null) return;
    _musicPlayer = AudioPlayer();
    _voicePlayer = AudioPlayer();
    _effectPlayer = AudioPlayer();
    _voicePlayer!.onPlayerComplete.listen((_) => _restoreMusic());
  }

  Future<void> initialize(
      {required bool soundEnabled, required bool musicEnabled}) async {
    _soundEnabled = soundEnabled;
    _musicEnabled = musicEnabled;
    _manifest ??= await AudioManifest.load();
    WidgetsBinding.instance.addObserver(this);
    _ensurePlayers();
    if (!_nativeAudioAvailable) return;
    try {
      await _musicPlayer!.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer!.setVolume(.20);
    } catch (_) {
      // Unit-test and unsupported platforms may not register audio plugins.
    }
    await preloadEffects();
  }

  Future<void> setPreferences({bool? sound, bool? music}) async {
    if (sound != null) {
      _soundEnabled = sound;
      if (!sound && _voicePlayer != null) {
        try {
          await _voicePlayer!.stop();
        } catch (_) {
          // Native audio may be unavailable in unit tests.
        }
      }
    }
    if (music != null) {
      _musicEnabled = music;
      if (music) {
        await startMusic();
      } else {
        await stopMusic();
      }
    }
  }

  bool hasLessonClip(String language, int index) =>
      _manifest?.lessonPath(language, index) != null;

  bool hasVocabularyClip(String id, {String language = 'bangla'}) =>
      _manifest?.vocabulary[language]?.contains(id) ?? false;

  Future<bool> playPronunciation(int lessonIndex, String language,
      {bool? soundEnabled}) async {
    if (soundEnabled == false || !_soundEnabled) return false;
    final path = _manifest?.lessonPath(language, lessonIndex);
    if (path == null) return false;
    return _playVoice(path, 'lesson:$language:$lessonIndex');
  }

  /// Plays one lesson clip and resolves after its spoken introduction ends.
  /// This lets guided tracing start after the letter and example word instead
  /// of cutting the teacher voice off with the next instruction.
  Future<bool> playPronunciationAndWait(
      int lessonIndex, String language) async {
    if (!_soundEnabled) return false;
    final path = _manifest?.lessonPath(language, lessonIndex);
    if (path == null) return false;
    final started = await _playVoice(path, 'lesson:$language:$lessonIndex');
    if (!started || _voicePlayer == null) return started;
    try {
      await _voicePlayer!.onPlayerComplete.first
          .timeout(const Duration(seconds: 6));
    } on TimeoutException {
      // A malformed clip must not trap the child on the introduction screen.
    }
    return true;
  }

  Future<void> stopVoice() async {
    if (_voicePlayer == null) return;
    try {
      await _voicePlayer!.stop();
    } catch (_) {
      // Native audio may be unavailable in widget tests.
    }
    await _restoreMusic();
  }

  Future<bool> playGuide(String id) async {
    if (!_soundEnabled) return false;
    final path = _manifest?.guide[id];
    if (path == null) return false;
    return _playVoice(path, 'guide:$id');
  }

  Future<bool> playVocabulary(String id, {String language = 'bangla'}) async {
    if (!_soundEnabled ||
        !(_manifest?.vocabulary[language]?.contains(id) ?? false)) {
      return false;
    }
    return _playVoice(
      'assets/audio/vocabulary/$language/$id.mp3',
      'vocabulary:$language:$id',
    );
  }

  Future<bool> _playVoice(String path, String cue) async {
    _ensurePlayers();
    if (_voicePlayer == null || _musicPlayer == null) return false;
    final now = DateTime.now();
    if (_lastCue == cue && now.difference(_lastCueAt).inMilliseconds < 350) {
      return true;
    }
    _lastCue = cue;
    _lastCueAt = now;
    try {
      await _voicePlayer!.stop();
      if (_musicStarted) await _musicPlayer!.setVolume(.06);
      await _voicePlayer!.play(_asset(path));
      return true;
    } catch (_) {
      await _restoreMusic();
      return false;
    }
  }

  Future<bool> playEffect(String id) async {
    if (!_soundEnabled) return false;
    final path = _manifest?.effects[id];
    if (path == null) return false;
    _ensurePlayers();
    if (_effectPlayer == null) return false;
    try {
      await _effectPlayer!.stop();
      await _effectPlayer!.play(_asset(path), mode: PlayerMode.lowLatency);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> startMusic([String id = 'home']) async {
    if (!_musicEnabled || _musicStarted || _pausedByLifecycle) return;
    final path = _manifest?.music[id];
    if (path == null) return;
    _ensurePlayers();
    if (_musicPlayer == null) return;
    try {
      await _musicPlayer!.play(_asset(path));
      _musicStarted = true;
    } catch (_) {
      _musicStarted = false;
    }
  }

  Future<void> stopMusic() async {
    if (_musicPlayer == null) {
      _musicStarted = false;
      return;
    }
    try {
      await _musicPlayer!.stop();
    } catch (_) {
      // Keep settings usable on platforms without the native plugin.
    }
    _musicStarted = false;
  }

  Future<void> _restoreMusic() async {
    if (_musicStarted && _musicEnabled && _musicPlayer != null) {
      await _musicPlayer!.setVolume(.20);
    }
  }

  Future<void> preloadEffects() async {
    for (final path in _manifest?.effects.values ?? const <String>[]) {
      try {
        await rootBundle.load(path);
      } catch (_) {
        // Missing assets remain unavailable instead of breaking startup.
      }
    }
  }

  AssetSource _asset(String path) =>
      AssetSource(path.replaceFirst('assets/', ''));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _pausedByLifecycle = true;
      if (_musicStarted) _musicPlayer?.pause();
    } else if (state == AppLifecycleState.resumed) {
      final shouldResume = _pausedByLifecycle && _musicStarted && _musicEnabled;
      _pausedByLifecycle = false;
      if (shouldResume) _musicPlayer?.resume();
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await Future.wait([
      if (_musicPlayer != null) _musicPlayer!.dispose(),
      if (_voicePlayer != null) _voicePlayer!.dispose(),
      if (_effectPlayer != null) _effectPlayer!.dispose(),
    ]);
  }
}
