/// Interfaccia comune del motore UCI.
///
/// Due implementazioni:
/// - nativa (FFI, package `stockfish`): Android, Windows, macOS, Linux
/// - web (Web Worker + Stockfish WASM): browser
import 'engine_native.dart' if (dart.library.js_interop) 'engine_web.dart' as impl;

/// Parser condiviso delle righe UCI "info ... score ...".
class UciScoreParser {
  /// Centesimi di pedone, relativa a chi muove.
  static int? parse(String line) {
    final m = RegExp(r'score cp (-?[0-9]+)').firstMatch(line);
    if (m != null) return int.parse(m.group(1)!);
    final mm = RegExp(r'score mate (-?[0-9]+)').firstMatch(line);
    if (mm != null) {
      final n = int.parse(mm.group(1)!);
      return n >= 0 ? 10000 - n : -10000 - n;
    }
    return null;
  }
}

abstract class Engine {
  Future<void> start();
  void send(String s);
  void setElo(int elo);
  void setStrength({required int elo});
  Future<String?> bestMove({required String fen, int movetimeMs = 400});

  /// Valutazione della posizione in centesimi di pedone, dal punto di vista
  /// del BIANCO. null se il motore non e' disponibile.
  Future<int?> evalScore({required String fen, int depth = 10});
  void quit();
}

/// Istanzia il backend corretto per la piattaforma corrente.
Engine createEngineImpl() => impl.createEngineImpl();
