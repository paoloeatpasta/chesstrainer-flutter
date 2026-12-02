/// Interfaccia comune del motore UCI.
///
/// Due implementazioni:
/// - nativa (FFI, package `stockfish`): Android, Windows, macOS, Linux
/// - web (Web Worker + Stockfish WASM): browser
import 'engine_native.dart' if (dart.library.js_interop) 'engine_web.dart' as impl;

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
