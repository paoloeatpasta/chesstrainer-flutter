import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Suoni della scacchiera (mossa/cattura) con interruttore persistente.
class Sounds extends ChangeNotifier {
  static final Sounds instance = Sounds._();

  bool enabled = true;
  final AudioPlayer _player = AudioPlayer();

  Sounds._();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool('soundEnabled') ?? true;
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('soundEnabled', value);
  }

  void toggle() => setEnabled(!enabled);

  Future<void> playMove({required bool capture}) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(
        AssetSource(capture ? 'sounds/capture.wav' : 'sounds/move.wav'),
      );
    } catch (_) {
      // audio non disponibile (es. ambienti senza plugin): silenzia
    }
  }
}
