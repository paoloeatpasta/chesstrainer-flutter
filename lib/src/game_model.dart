import 'dart:async';

import 'package:flutter/foundation.dart';

import 'board.dart';
import 'engine.dart';
import 'i18n.dart';
import 'openings.dart';
import 'piece_images.dart';
import 'sounds.dart';

class PieceUI {
  final int id;
  final int sq;
  final int piece;
  const PieceUI({required this.id, required this.sq, required this.piece});
}

class GameModel extends ChangeNotifier {
  Board board = Board.initial();
  List<Move> moves = [];
  int selectedElo = 1500;
  String selectedOpeningId = "free";
  int playerColor = kWhite;
  int freePlayColor = kWhite; // colore scelto per la partita libera
  String message = "";
  String? gameOver;
  bool thinking = false;
  (int, int)? lastMove;
  String moveHistoryText = "";
  /// Storico posizioni: history[0] = iniziale, history[ultima] = live
  List<Board> history = [Board.initial()];
  /// 0 = live; >0 = quante mosse indietro stai rivedendo
  int reviewOffset = 0;
  /// Pezzi con ID stabile, per animare gli spostamenti
  List<PieceUI> pieceViews = [];
  Map<int, int> _pieceIds = {};
  int _nextPieceId = 1;
  /// true = scacchiera girata (si gioca col Nero, nero in basso)
  bool boardFlipped = false;
  /// Valutazione del motore (centesimi di pedone, positivo = Bianco meglio).
  /// null = motore non pronto: la barra usa il vantaggio materiale come ripiego.
  int? evalCp;

  static const eloOptions = [700, 800, 900, 1000, 1100, 1200, 1300, 1320, 1400, 1500, 1600, 1700, 1800, 1900, 2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700, 2800, 3000, 3190];

  final Engine engine = createEngineImpl();
  final List<Timer> _timers = [];
  List<String> _moveSANs = [];
  List<String> _lineMoves = [];
  int _lineIndex = 0;

  GameModel() {
    message = L10n.instance.t("hint");
    unawaited(_loadPieces());
    unawaited(_startEngine());
    L10n.instance.addListener(_onLanguageChanged);
  }

  Future<void> _loadPieces() async {
    await PieceImages.ensureLoaded();
    notifyListeners();
  }

  Future<void> _startEngine() async {
    try {
      await engine.start();
    } catch (_) {
      // il motore resta non disponibile: la UI continua a funzionare
    }
  }

  void _onLanguageChanged() {
    if (message.isEmpty || gameOver != null) {
      message = gameOver ?? L10n.instance.t("hint");
    } else {
      _newGameMessage();
    }
    notifyListeners();
  }

  void _newGameMessage() {
    final l10n = L10n.instance;
    message = opening.id == "free"
        ? l10n.f("freeGame", [colorName(playerColor)])
        : l10n.f("training", [l10n.openingName(opening.id, italian: opening.name), colorName(playerColor)]);
  }

  OpeningLine get opening => Openings.byId(selectedOpeningId);

  /// Board attualmente mostrato (live oppure in revisione).
  Board get displayedBoard {
    final idx = (history.length - 1 - reviewOffset).clamp(0, history.length - 1);
    return history[idx];
  }

  bool get isReviewing => reviewOffset > 0;

  /// Animazione di riavvolgimento: pezzi ora in `to` che partono da `from`.
  List<({int from, int to})> reviewAnim = [];
  int _animSeq = 0;
  int get animSeq => _animSeq;

  ({int from, int to})? animFromFor(int sq) {
    for (final e in reviewAnim) {
      if (e.to == sq) return e;
    }
    return null;
  }

  /// Mosse da animare per `m` (re e torre in caso di arrocco).
  List<({int from, int to})> _animFor(Move m, int moverType, {required bool rewind}) {
    final res = <({int from, int to})>[
      rewind ? (from: m.to, to: m.from) : (from: m.from, to: m.to),
    ];
    if (moverType == 6 && (m.to - m.from).abs() == 2) {
      final kf = m.from;
      if (m.to > kf) {
        res.add(rewind ? (from: kf + 1, to: kf + 3) : (from: kf + 3, to: kf + 1));
      } else {
        res.add(rewind ? (from: kf - 1, to: kf - 4) : (from: kf - 4, to: kf - 1));
      }
    }
    return res;
  }

  String get reviewInfo {
    if (reviewOffset == 0) return "";
    final shown = history.length - reviewOffset;
    final word = shown == 1 ? L10n.instance.t("moveOne") : L10n.instance.t("moveMany");
    return L10n.instance.f("review", [shown, word, history.length - 1]);
  }

  void goBack() {
    final maxOff = history.length - 1;
    if (reviewOffset >= maxOff) return;
    final idx = history.length - 1 - reviewOffset;
    if (idx >= 1 && idx - 1 < moves.length) {
      final m = moves[idx - 1];
      reviewAnim = _animFor(m, typeOf(history[idx].sq[m.to]), rewind: true);
      _animSeq++;
    }
    reviewOffset = reviewOffset + 1;
    notifyListeners();
  }

  void goForward() {
    if (reviewOffset <= 0) return;
    final idx = history.length - 1 - reviewOffset;
    if (idx < moves.length) {
      final m = moves[idx];
      reviewAnim = _animFor(m, typeOf(history[idx].sq[m.from]), rewind: false);
      _animSeq++;
    }
    reviewOffset = reviewOffset - 1;
    notifyListeners();
  }

  void goLive() {
    reviewOffset = 0;
    reviewAnim = [];
    _animSeq++;
    notifyListeners();
  }

  /// Pezzi NERI catturati dal Bianco, per valore decrescente.
  List<int> get capturedByWhite => _capturedPieces(of: kBlack);
  /// Pezzi BIANCHI catturati dal Nero, per valore decrescente.
  List<int> get capturedByBlack => _capturedPieces(of: kWhite);

  static const Map<int, int> pieceValue = {1: 1, 2: 3, 3: 3, 4: 5, 5: 9};

  /// Punteggio materiale: positivo = Bianco in vantaggio, negativo = Nero in vantaggio.
  int get materialScore {
    final whiteLost = capturedByBlack.fold(0, (a, p) => a + (pieceValue[typeOf(p)] ?? 0));
    final blackLost = capturedByWhite.fold(0, (a, p) => a + (pieceValue[typeOf(p)] ?? 0));
    return blackLost - whiteLost;
  }

  String get materialText {
    final s = materialScore;
    if (s > 0) return L10n.instance.f("matWhite", [s]);
    if (s < 0) return L10n.instance.f("matBlack", [-s]);
    return L10n.instance.t("even");
  }

  String colorName(int c) => L10n.instance.t(c == kWhite ? "white" : "black");

  List<int> _capturedPieces({required int of}) {
    const initialCount = {1: 8, 2: 2, 3: 2, 4: 2, 5: 1};
    final result = <int>[];
    for (final t in [5, 4, 3, 2, 1]) {
      var now = 0;
      for (var i = 0; i < 64; i++) {
        if (board.sq[i] == makePiece(t, of)) now++;
      }
      final missing = (initialCount[t] ?? 1) - now;
      for (var k = 0; k < (missing > 0 ? missing : 0); k++) {
        result.add(makePiece(t, of));
      }
    }
    return result;
  }

  /// Annulla l'ultima coppia di mosse (la tua e la risposta del motore).
  void undo() {
    if (moves.isEmpty || thinking) return;
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    thinking = false;
    // rimuovi le ply finche' non torna il tuo turno, poi anche la tua mossa
    final popped = <Move>[];
    while (history.length > 1 && moves.isNotEmpty && history.last.turn != playerColor) {
      history.removeLast();
      popped.add(moves.removeLast());
      _moveSANs.removeLast();
    }
    if (history.length > 1 && moves.isNotEmpty) {
      history.removeLast();
      popped.add(moves.removeLast());
      _moveSANs.removeLast();
    }
    board = history.last.clone();
    reviewOffset = 0;
    gameOver = null;
    if (opening.id != "free") {
      _lineIndex = _lineIndex < moves.length ? _lineIndex : moves.length;
    }
    lastMove = null;
    // riavvolgimento animato: ogni pezzo torna alla casa di partenza
    reviewAnim = [
      for (final m in popped)
        ..._animFor(m, typeOf(board.sq[m.from]), rewind: true),
    ];
    _animSeq++;
    initPieces();
    _refreshHistory();
    notifyListeners();
    _runEval();
  }

  /// Riepilogo di fine partita.
  int get movesPlayed => moves.length;

  /// Ultima mossa ancora dentro la linea di apertura (0 = partita libera).
  int get theoryPly {
    if (opening.id == "free") return -1;
    var n = 0;
    for (var i = 0; i < moves.length && i < opening.moves.length; i++) {
      if (moves[i].uci == opening.moves[i]) {
        n = i + 1;
      } else {
        break;
      }
    }
    return n;
  }

  void stopEngine() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    engine.quit();
  }

  // MARK: - Tracciamento pezzi con ID stabile (per le animazioni)

  void initPieces() {
    _pieceIds = {};
    _nextPieceId = 1;
    pieceViews = [];
    for (var sq = 0; sq < 64; sq++) {
      if (board.sq[sq] != 0) {
        _pieceIds[sq] = _nextPieceId;
        pieceViews.add(PieceUI(id: _nextPieceId, sq: sq, piece: board.sq[sq]));
        _nextPieceId++;
      }
    }
    notifyListeners();
  }

  void _rebuildPieces() {
    final list = <PieceUI>[];
    final ids = <int, int>{};
    for (var sq = 0; sq < 64; sq++) {
      if (board.sq[sq] == 0) continue;
      final id = _pieceIds[sq] ?? _nextPieceId;
      if (_pieceIds[sq] == null) _nextPieceId++;
      ids[sq] = id;
      list.add(PieceUI(id: id, sq: sq, piece: board.sq[sq]));
    }
    _pieceIds = ids;
    pieceViews = list;
  }

  /// Applica una mossa preservando l'ID del pezzo che si muove (cosi' la UI anima lo spostamento).
  bool applyMoveAnimated(Move m) {
    if (!board.legalMoves().contains(m)) return false;
    final from = m.from, to = m.to;
    final movingId = _pieceIds[from];
    final movingPiece = board.sq[from];
    // cattura en passant
    int? capturedSq = board.sq[to] != 0 ? to : null;
    if (capturedSq == null && typeOf(movingPiece) == 1 && to == board.ep && from % 8 != to % 8) {
      capturedSq = to + (board.turn == kWhite ? -8 : 8);
    }
    // arrocco: sposta anche la torre
    int? rookFrom, rookTo;
    if (typeOf(movingPiece) == 6 && (to - from).abs() == 2) {
      switch (to) {
        case 6:  rookFrom = 7;  rookTo = 5;
        case 2:  rookFrom = 0;  rookTo = 3;
        case 62: rookFrom = 63; rookTo = 61;
        case 58: rookFrom = 56; rookTo = 59;
      }
    }
    board.apply(m);
    // cattura: rimuovi l'ID del pezzo catturato
    if (capturedSq != null && capturedSq != to) _pieceIds[capturedSq] = -1;
    // assegna l'ID stabile all'attaccante
    if (movingId != null) _pieceIds[to] = movingId;
    _pieceIds[from] = -1;
    if (rookFrom != null && rookTo != null && _pieceIds[rookFrom] != null) {
      _pieceIds[rookTo] = _pieceIds[rookFrom]!;
      _pieceIds[rookFrom] = -1;
    }
    _pieceIds.removeWhere((_, v) => v == -1);
    _rebuildPieces();
    return true;
  }

  void _pushHistory() {
    history.add(board.clone());
  }

  void newGame() {
    board = Board.initial();
    moves = [];
    _moveSANs = [];
    evalCp = null;
    history = [board.clone()];
    reviewOffset = 0;
    reviewAnim = [];
    _animSeq++;
    initPieces();
    lastMove = null;
    gameOver = null;
    thinking = false;
    _lineMoves = opening.moves;
    _lineIndex = 0;
    playerColor = opening.id == "free" ? freePlayColor : opening.playerSide;
    boardFlipped = (playerColor == kBlack);
    _newGameMessage();
    _refreshHistory();
    notifyListeners();
    if (playerColor == kBlack && _lineIndex < _lineMoves.length) {
      _playLineMove(_lineMoves[_lineIndex]);
      _lineIndex++;
    }
    if (board.turn != playerColor) {
      thinking = true;
      notifyListeners();
      _engineTurn();
    } else {
      _runEval();
    }
  }

  /// Chiede al motore la valutazione della posizione corrente e aggiorna
  /// la barra del vantaggio. Eseguita solo quando il motore e' inattivo.
  Future<void> _runEval() async {
    if (thinking || gameOver != null) return;
    final fen = board.fen();
    final cp = await engine.evalScore(fen: fen, depth: 10);
    if (cp != null) {
      evalCp = cp;
      notifyListeners();
    }
  }

  void _playLineMove(String uci) {
    final mv = Move.fromUci(uci);
    if (mv == null) return;
    final san = board.san(mv);
    if (!applyMoveAnimated(mv)) return;
    _pushHistory();
    moves.add(mv);
    _moveSANs.add(san);
    lastMove = (mv.from, mv.to);
    _refreshHistory();
    notifyListeners();
  }

  void userMove(Move m) {
    if (gameOver != null || thinking || board.turn != playerColor || isReviewing) return;
    final san = board.san(m);
    final wasCapture = board.sq[m.to] != 0 || (typeOf(board.sq[m.from]) == 1 && m.to == board.ep);
    reviewAnim = [];
    _animSeq++;
    if (!applyMoveAnimated(m)) return;
    Sounds.instance.playMove(capture: wasCapture);
    _pushHistory();
    moves.add(m);
    _moveSANs.add(san);
    lastMove = (m.from, m.to);
    _refreshHistory();
    _evaluateEnd();
    notifyListeners();
    if (gameOver != null) return;
    if (opening.id != "free") {
      while (_lineIndex < _lineMoves.length) {
        final expectedColor = _lineIndex % 2 == 0 ? kWhite : kBlack;
        if (expectedColor == playerColor) {
          _lineIndex++;
        } else {
          break;
        }
      }
    }
    thinking = true;
    notifyListeners();
    // 1 secondo di pausa dopo la mossa dell'utente, poi il motore risponde
    _timers.add(Timer(const Duration(seconds: 1), _engineTurn));
  }

  Future<void> _engineTurn() async {
    final fen = board.fen();
    final elo = selectedElo;
    final movetime = (1400 - (elo - 1320) * 2).clamp(150, 100000);
    engine.setElo(elo);
    engine.setStrength(elo: elo);
    String? uci;
    if (opening.id != "free" && _lineIndex < _lineMoves.length) {
      final expectedColor = _lineIndex % 2 == 0 ? kWhite : kBlack;
      if (expectedColor != playerColor && board.turn == expectedColor) {
        uci = _lineMoves[_lineIndex];
        _lineIndex++;
      }
    }
    uci ??= await engine.bestMove(fen: fen, movetimeMs: movetime);
    if (uci == null) {
      message = L10n.instance.t("engineNoReply");
      thinking = false;
      notifyListeners();
      return;
    }
    final mv = Move.fromUci(uci);
    if (mv == null) {
      thinking = false;
      notifyListeners();
      return;
    }
    final san = board.san(mv);
    final wasCapture = board.sq[mv.to] != 0;
    reviewAnim = [];
    _animSeq++;
    if (!applyMoveAnimated(mv)) {
      thinking = false;
      notifyListeners();
      return;
    }
    Sounds.instance.playMove(capture: wasCapture);
    _pushHistory();
    moves.add(mv);
    _moveSANs.add(san);
    lastMove = (mv.from, mv.to);
    _refreshHistory();
    _evaluateEnd();
    notifyListeners();
    // 1 secondo di pausa dopo la mossa del motore prima di riabilitare i clic,
    // poi aggiorna la barra del vantaggio con la valutazione del motore
    _timers.add(Timer(const Duration(seconds: 1), () {
      thinking = false;
      notifyListeners();
      _runEval();
    }));
  }

  void _evaluateEnd() {
    final l10n = L10n.instance;
    final r = board.result();
    switch (r) {
      case Checkmate(:final winner):
        gameOver = winner == playerColor ? l10n.t("mateWin") : l10n.t("mateLose");
        evalCp = winner == kWhite ? 10000 : -10000;
      case Stalemate():
        gameOver = l10n.t("stalemate");
      case FiftyMoveDraw():
        gameOver = l10n.t("fifty");
      default:
        break;
    }
    if (gameOver != null) message = gameOver!;
  }

  void _refreshHistory() {
    var text = "";
    for (var i = 0; i < _moveSANs.length; i += 2) {
      final n = i ~/ 2 + 1;
      final w = _moveSANs[i];
      final b = i + 1 < _moveSANs.length ? _moveSANs[i + 1] : "";
      text += "$n. $w  $b\n";
    }
    moveHistoryText = text;
  }
}
