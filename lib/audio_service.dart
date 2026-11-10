import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService._();
  static final instance = AudioService._();

  final AudioPlayer _player = AudioPlayer();

  // Add verified bundled clips here as they are recorded. An absent mapping is
  // intentionally reported as unavailable instead of playing unrelated audio.
  static const Map<String, String> _clips = {};

  bool hasClip(String itemId, String language) =>
      _clips.containsKey('$language:$itemId');

  Future<bool> playPronunciation(String itemId, String language,
      {required bool soundEnabled}) async {
    if (!soundEnabled) return false;
    final path = _clips['$language:$itemId'];
    if (path == null) return false;
    await _player.stop();
    await _player.play(AssetSource(path.replaceFirst('assets/', '')));
    return true;
  }

  Future<void> dispose() => _player.dispose();
}
