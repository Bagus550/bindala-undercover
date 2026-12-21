import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SfxCue {
  cardFlip('audio/sfx/card-flip.mp3'),
  countdown('audio/sfx/countdown.mp3'),
  wrongElimination('audio/sfx/laughing.mp3'),
  shareSecretWord('audio/sfx/sus.mp3'),
  undercoverEliminated('audio/sfx/get-out.mp3'),
  mrWhiteEliminated('audio/sfx/vine-boom.mp3'),
  childrenYay('audio/sfx/children-yay.mp3'),
  fah('audio/sfx/fah.mp3'),
  subtleTick('audio/sfx/subtle-tick.mp3');

  final String assetPath;
  const SfxCue(this.assetPath);
}

class SfxService {
  SfxService._();
  static final SfxService instance = SfxService._();

  static const _prefKey = 'bindala_undercover_sfx_enabled_v1';

  final AudioPlayer _player = AudioPlayer();
  bool _enabled = true;
  bool _initialized = false;
  DateTime? _lastTickAt;

  bool get isEnabled => _enabled;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefKey) ?? true;
    } catch (_) {
      _enabled = true;
    }
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } catch (_) {}
  }

  Future<void> play(SfxCue cue) async {
    if (!_initialized) await init();
    if (!_enabled) return;

    if (cue == SfxCue.subtleTick) {
      final now = DateTime.now();
      if (_lastTickAt != null &&
          now.difference(_lastTickAt!) < const Duration(milliseconds: 700)) {
        return;
      }
      _lastTickAt = now;
    }

    try {
      await _player.stop();
      await _player.play(AssetSource(cue.assetPath), volume: 0.85);
    } catch (_) {
      // Aman: jangan sampai gagal audio memblokir alur game.
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {
      // Aman: abaikan error saat menghentikan audio.
    }
  }

  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
