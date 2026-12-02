import 'dart:async';

import 'package:stockfish/stockfish.dart';

import 'engine.dart';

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

/// Wrapper UCI di Stockfish basato sul package `stockfish`, che fornisce
/// binari nativi per Android, Windows, macOS e Linux.
class NativeEngine implements Engine {
  Stockfish? _sf;
  final List<String> _lines = [];
  final List<Completer<String?>> _bestMoveWaiters = [];
  int? _lastInfoScore; // centesimi di pedone, relativa a chi muove
  bool _started = false;

  bool get isRunning => _started;

  @override
  Future<void> start() async {
    if (_started) return;
    final sf = await stockfishAsync();
    _sf = sf;
    _started = true;
    sf.stdout.listen((line) {
      if (line.startsWith('bestmove')) {
        final parts = line.split(' ');
        final String? mv = parts.length > 1 && parts[1] != '(none)' ? parts[1] : null;
        while (_bestMoveWaiters.isNotEmpty) {
          _bestMoveWaiters.removeAt(0).complete(mv);
        }
        return;
      }
      if (line.startsWith('info') && line.contains(' score ')) {
        _lastInfoScore = UciScoreParser.parse(line);
      } else if (line.contains('uciok') || line.contains('readyok')) {
        _lines.add(line);
      }
    });
    send('uci');
    await _waitForLine('uciok', const Duration(seconds: 8));
    send('setoption name Threads value 2');
    send('setoption name Hash value 128');
    send('setoption name UCI_LimitStrength value true');
    send('isready');
    await _waitForLine('readyok', const Duration(seconds: 8));
  }

  @override
  void send(String s) {
    final sf = _sf;
    if (sf == null || sf.state.value != StockfishState.ready) return;
    sf.stdin = s;
  }

  Future<void> _waitForLine(String token, Duration timeout) {
    final deadline = DateTime.now().add(timeout);
    return Future<void>(() async {
      while (DateTime.now().isBefore(deadline)) {
        final found = _lines.any((l) => l.contains(token));
        if (found) {
          _lines.clear();
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
  }

  @override
  void setElo(int elo) {
    send('setoption name UCI_Elo value $elo');
  }

  /// Imposta la forza per un Elo arbitrario (>= 700).
  /// UCI_Elo di Stockfish parte da 1320: sotto quella soglia usiamo UCI_Elo=1320
  /// + Skill Level proporzionale (0=debolissimo) + UCI_LimitStrength.
  @override
  void setStrength({required int elo}) {
    if (elo >= 1320) {
      send('setoption name UCI_Elo value $elo');
      send('setoption name Skill Level value 20');
    } else {
      send('setoption name UCI_Elo value 1320');
      final skill = (20.0 * (elo - 700) / 620.0).round().clamp(0, 20);
      send('setoption name Skill Level value $skill');
    }
    send('setoption name UCI_LimitStrength value true');
  }

  @override
  Future<String?> bestMove({required String fen, int movetimeMs = 400}) async {
    final sf = _sf;
    if (sf == null || sf.state.value != StockfishState.ready) return null;
    while (_bestMoveWaiters.isNotEmpty) {
      _bestMoveWaiters.removeAt(0).complete(null);
    }
    final waiter = Completer<String?>();
    _bestMoveWaiters.add(waiter);
    send('ucinewgame');
    send('position fen $fen');
    send('go movetime $movetimeMs');
    return waiter.future.timeout(
      Duration(milliseconds: movetimeMs + 20000),
      onTimeout: () => null,
    );
  }

  /// Valutazione in centesimi di pedone dal punto di vista del Bianco.
  @override
  Future<int?> evalScore({required String fen, int depth = 10}) async {
    final sf = _sf;
    if (sf == null || sf.state.value != StockfishState.ready) return null;
    _lastInfoScore = null;
    while (_bestMoveWaiters.isNotEmpty) {
      _bestMoveWaiters.removeAt(0).complete(null);
    }
    final waiter = Completer<String?>();
    _bestMoveWaiters.add(waiter);
    send('position fen $fen');
    send('go depth $depth');
    await waiter.future.timeout(const Duration(seconds: 12), onTimeout: () => null);
    final score = _lastInfoScore;
    if (score == null) return null;
    final whiteToMove = !fen.contains(' b ');
    return whiteToMove ? score : -score;
  }

  @override
  void quit() {
    send('quit');
    _sf?.dispose();
    _sf = null;
    _started = false;
  }
}

Engine createEngineImpl() => NativeEngine();
