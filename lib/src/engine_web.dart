@JS()
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'engine.dart';
import 'engine_native.dart' show UciScoreParser;

/// Stockfish WASM in un Web Worker (file serviti da web/stockfish/).
class WebEngine implements Engine {
  web.Worker? _worker;
  final List<String> _lines = [];
  final List<Completer<String?>> _bestMoveWaiters = [];
  int? _lastInfoScore; // centesimi di pedone, relativa a chi muove
  bool _started = false;

  @override
  Future<void> start() async {
    if (_started) return;
    final w = web.Worker('stockfish/stockfish-19-lite-single.js'.toJS);
    _worker = w;
    _started = true;
    w.onmessage = ((web.MessageEvent e) {
      final data = e.data;
      if (data == null || !data.isA<JSString>()) return;
      final line = (data as JSString).toDart;
      if (line.startsWith('bestmove')) {
        final parts = line.split(' ');
        final String? mv =
            parts.length > 1 && parts[1] != '(none)' ? parts[1] : null;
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
    }).toJS;
    send('uci');
    await _waitForLine('uciok', const Duration(seconds: 15));
    send('setoption name UCI_LimitStrength value true');
    send('isready');
    await _waitForLine('readyok', const Duration(seconds: 15));
  }

  @override
  void send(String s) {
    _worker?.postMessage(s.toJS);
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
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
  }

  @override
  void setElo(int elo) {
    send('setoption name UCI_Elo value $elo');
  }

  /// Come la versione nativa: sotto Elo 1320 usa Skill Level proporzionale.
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
    if (!_started) return null;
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
    if (!_started) return null;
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
    _worker?.terminate();
    _worker = null;
    _started = false;
  }
}

Engine createEngineImpl() => WebEngine();
