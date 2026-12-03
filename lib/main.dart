
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'src/board.dart';
import 'src/donate.dart';
import 'src/game_model.dart';
import 'src/i18n.dart';
import 'src/openings.dart';
import 'src/extra_labels.dart';
import 'src/piece_images.dart';
import 'src/sounds.dart';
import 'src/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await L10n.instance.load();
  await AppTheme.instance.load();
  await Sounds.instance.load();
  final game = GameModel();
  game.initPieces();
  runApp(ChessTrainerApp(game: game));
}

class ChessTrainerApp extends StatelessWidget {
  final GameModel game;
  const ChessTrainerApp({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) {
        final dark = AppTheme.instance.dark;
        return MaterialApp(
          title: 'Opening Assistant',
          theme: ThemeData(
            fontFamily: 'sans-serif',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF664F38),
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            useMaterial3: true,
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            dropdownMenuTheme: const DropdownMenuThemeData(),
          ),
          home: HomePage(game: game),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  final GameModel game;
  const HomePage({super.key, required this.game});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int? selected;
  List<Move> legalTargets = [];
  String openingSearch = "";

  GameModel get game => widget.game;

  @override
  void initState() {
    super.initState();
    L10n.instance.addListener(_onLangChanged);
  }

  @override
  void dispose() {
    L10n.instance.removeListener(_onLangChanged);
    game.stopEngine();
    super.dispose();
  }

  void _onLangChanged() => setState(() {});

  /// Converte una casella della board (0..63, a1=0) in coordinate cella schermo, rispettando il flip.
  (int, int) screenCell(int sq) {
    final f = sq % 8, r = sq ~/ 8;
    final df = game.boardFlipped ? 7 - f : f;
    final dr = game.boardFlipped ? 7 - r : r;
    return (df, 7 - dr);
  }

  /// Converte una cella schermo in casella della board, rispettando il flip.
  int? boardSqFromCell(int col, int row) {
    if (col < 0 || col > 7 || row < 0 || row > 7) return null;
    final f = game.boardFlipped ? 7 - col : col;
    final r = game.boardFlipped ? row : 7 - row;
    return r * 8 + f;
  }

  void handleTap(int sq) {
    if (game.isReviewing || game.gameOver != null) {
      setState(() {
        selected = null;
        legalTargets = [];
      });
      return;
    }
    final b = game.board;
    if (selected == null) {
      final p = b.sq[sq];
      if (p != 0 && colorOf(p) == game.playerColor && b.turn == game.playerColor) {
        setState(() {
          selected = sq;
          legalTargets = b.legalMoves().where((m) => m.from == sq).toList();
        });
      }
      return;
    }
    final from = selected!;
    if (from == sq) {
      setState(() {
        selected = null;
        legalTargets = [];
      });
      return;
    }
    final candidates = legalTargets.where((m) => m.to == sq).toList();
    if (candidates.isNotEmpty) {
      final normal = candidates.where((m) => m.promo == 0).toList();
      if (normal.isNotEmpty) {
        game.userMove(normal.first);
        setState(() {
          selected = null;
          legalTargets = [];
        });
        return;
      }
      // promozione: chiedi il pezzo
      setState(() {
        selected = null;
        legalTargets = [];
      });
      _choosePromotion(candidates.first);
      return;
    }
    final p = b.sq[sq];
    if (p != 0 && colorOf(p) == game.playerColor) {
      setState(() {
        selected = sq;
        legalTargets = b.legalMoves().where((m) => m.from == sq).toList();
      });
    } else {
      setState(() {
        selected = null;
        legalTargets = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 950;
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([game, AppTheme.instance, Sounds.instance]),
        builder: (context, _) {
          if (narrow) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  boardSection(),
                  const SizedBox(height: 8),
                  // allinea i tasti di revisione al centro della scacchiera
                  // (compensa la larghezza della barra del vantaggio a sinistra)
                  Padding(
                    padding: const EdgeInsets.only(left: 68),
                    child: reviewControls(),
                  ),
                  sidePanel(),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const panelWidth = 360.0;
                // colonna revisione (~56) + gap (8) + colonna numero (30+6) +
                // barra (24) + gap pannello (24), pannello
                var size = constraints.maxWidth - panelWidth - 148;
                // padding verticale (32)
                final availH = constraints.maxHeight - 32;
                if (availH < size) size = availH;
                if (size < 240) size = 240;
                return Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    // i tasti di revisione restano centrati sulla meta' della scacchiera
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      reviewControls(axis: Axis.vertical),
                      const SizedBox(width: 8),
                      AdvantageBar(
                        evalCp: game.evalCp,
                        materialScore: game.materialScore,
                        height: size,
                      ),
                      const SizedBox(width: 8),
                      _boardBox(size),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: panelWidth,
                        child: SingleChildScrollView(child: sidePanel()),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// Scacchiera quadrata nuda (senza barra vantaggio), lato fisso.
  Widget _boardBox(double size) {
    final cell = size / 8;
    final shown = game.displayedBoard;
    final inCheckSq = !game.isReviewing && game.board.inCheck(game.board.turn)
        ? game.board.kingSq(game.board.turn)
        : null;
    final List<PieceUI> pieces = game.isReviewing
        ? [
            for (var sq = 0; sq < 64; sq++)
              if (shown.sq[sq] != 0) PieceUI(id: sq, sq: sq, piece: shown.sq[sq]),
          ]
        : game.pieceViews;
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          boxShadow: softShadow(context),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              GestureDetector(
              onTapUp: (details) {
                final pos = details.localPosition;
                final sq = boardSqFromCell(
                  (pos.dx / cell).floor(),
                  (pos.dy / cell).floor(),
                );
                if (sq != null) handleTap(sq);
              },
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  children: [
                    for (var i = 0; i < 64; i++) _square(i, cell),
                    if (!game.isReviewing && inCheckSq != null) _checkOverlay(inCheckSq, cell),
                    if (!game.isReviewing && game.lastMove != null)
                      ..._lastMoveOverlay(game.lastMove!, cell),
                    for (final pv in pieces)
                      _pieceWidget(
                        pv,
                        cell,
                        animate: !game.isReviewing,
                        rewind: game.animFromFor(pv.sq),
                      ),
                    if (!game.isReviewing && selected != null) ..._selectionOverlay(selected!, cell),
                  ],
                ),
              ),
            ),
            if (game.isReviewing)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    game.reviewInfo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  /// Layout stretto (telefono): barra + scacchiera a tutta larghezza.
  Widget boardSection({double? maxSide}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var size = constraints.maxWidth - 68;
        if (maxSide != null && maxSide < size) size = maxSide;
        if (size <= 0) return const SizedBox.shrink();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdvantageBar(evalCp: game.evalCp, materialScore: game.materialScore, height: size),
            const SizedBox(width: 8),
            Expanded(child: Center(child: _boardBox(size))),
          ],
        );
      },
    );
  }

  Widget _square(int i, double cell) {
    final f = i % 8, r = i ~/ 8;
    final (col, row) = screenCell(i);
    return Positioned(
      left: col * cell,
      top: row * cell,
      width: cell,
      height: cell,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: (f + r) % 2 == 0 ? GameColors.light : GameColors.dark,
        ),
      ),
    );
  }

  Widget _checkOverlay(int sq, double cell) {
    final (col, row) = screenCell(sq);
    return Positioned(
      left: col * cell,
      top: row * cell,
      width: cell,
      height: cell,
      child: Container(color: Colors.red.withValues(alpha: 0.55)),
    );
  }

  List<Widget> _lastMoveOverlay((int, int) lm, double cell) {
    return [lm.$1, lm.$2].map((sq) {
      final (col, row) = screenCell(sq);
      return Positioned(
        left: col * cell,
        top: row * cell,
        width: cell,
        height: cell,
        child: Container(color: Colors.yellow.withValues(alpha: 0.35)),
      );
    }).toList();
  }

  List<Widget> _selectionOverlay(int s, double cell) {
    final shown = game.displayedBoard;
    final out = <Widget>[];
    for (final m in legalTargets) {
      final (col, row) = screenCell(m.to);
      final isCapture = shown.sq[m.to] != 0 ||
          (typeOf(shown.sq[s]) == 1 && m.to == shown.ep && s % 8 != m.to % 8);
      out.add(Positioned(
        left: col * cell,
        top: row * cell,
        width: cell,
        height: cell,
        child: Center(
          child: isCapture
              ? Container(
                  width: cell * 0.9,
                  height: cell * 0.9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: Colors.green.withValues(alpha: 0.95), width: 5),
                  ),
                )
              : Container(
                  width: cell * 0.34,
                  height: cell * 0.34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green.withValues(alpha: 0.5),
                  ),
                ),
        ),
      ));
    }
    final (scol, srow) = screenCell(s);
    out.add(Positioned(
      left: scol * cell,
      top: srow * cell,
      width: cell,
      height: cell,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.yellow, width: 4),
        ),
      ),
    ));
    return out;
  }

  Future<void> _choosePromotion(Move base) async {
    final l10n = L10n.instance;
    final colorChar = game.playerColor == kWhite ? 'w' : 'b';
    final piece = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(extraLabel('promotion', l10n.lang.name)),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final t in [5, 4, 3, 2])
              IconButton(
                iconSize: 44,
                onPressed: () => Navigator.of(context).pop(t),
                icon: SvgPicture.asset(
                  'assets/pieces/$colorChar${['', '', 'N', 'B', 'R', 'Q'][t]}.svg',
                  width: 44,
                  height: 44,
                  errorBuilder: (_, __, ___) => _glyphFallback(makePiece(t, game.playerColor), 44),
                ),
              ),
          ],
        ),
      ),
    );
    if (piece != null) {
      game.userMove(Move(base.from, base.to, piece));
    }
  }

  Widget _pieceWidget(
    PieceUI pv,
    double cell, {
    required bool animate,
    ({int from, int to})? rewind,
  }) {
    final svgData = PieceImages.svg(pv.piece);
    final child = IgnorePointer(
      child: SizedBox(
        width: cell,
        height: cell,
        child: Padding(
          padding: EdgeInsets.all(cell * 0.05),
          child: svgData != null
              ? SvgPicture.string(
                  svgData,
                  width: cell * 0.9,
                  height: cell * 0.9,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => _glyphFallback(pv.piece, cell),
                )
              : _glyphFallback(pv.piece, cell),
        ),
      ),
    );
    if (rewind != null) {
      final (fc, fr) = screenCell(rewind.from);
      final (tc, tr) = screenCell(pv.sq);
      return _RewindPiece(
        key: ValueKey("rw${game.animSeq}-${rewind.from}-${rewind.to}"),
        fromCell: Offset(fc.toDouble(), fr.toDouble()),
        toCell: Offset(tc.toDouble(), tr.toDouble()),
        cell: cell,
        child: child,
      );
    }
    final (col, row) = screenCell(pv.sq);
    if (!animate) {
      return Positioned(
        key: ValueKey("rev${pv.id}"),
        left: col * cell,
        top: row * cell,
        child: child,
      );
    }
    return AnimatedPositioned(
      key: ValueKey(pv.id),
      left: col * cell,
      top: row * cell,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      child: child,
    );
  }

  Widget reviewControls({Axis axis = Axis.horizontal}) {
    final outline = Theme.of(context).colorScheme.outline;
    final boxColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    // sfondo identico anche da disattivati: resta chiaro come volume/caffe'
    final circleStyle = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(boxColor),
      side: WidgetStatePropertyAll(BorderSide(color: outline)),
      shape: const WidgetStatePropertyAll(CircleBorder()),
      minimumSize: const WidgetStatePropertyAll(Size(56, 56)),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(14)),
    );
    final gap = axis == Axis.vertical
        ? const SizedBox(height: 8)
        : const SizedBox(width: 8);
    Widget wrap(Widget child) => DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: softShadow(context)),
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Flex(
        direction: axis,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          wrap(IconButton(
            onPressed: game.moves.isEmpty || game.thinking || game.isReviewing
                ? null
                : game.undo,
            icon: const Icon(Icons.undo),
            style: circleStyle,
          )),
          gap,
          wrap(IconButton(
            onPressed: game.reviewOffset >= game.history.length - 1 ? null : game.goBack,
            icon: const Icon(Icons.chevron_left),
            style: circleStyle,
          )),
          gap,
          wrap(IconButton(
            onPressed: game.reviewOffset == 0 ? null : game.goForward,
            icon: const Icon(Icons.chevron_right),
            style: circleStyle,
          )),
          gap,
          wrap(IconButton(
            onPressed: !game.isReviewing ? null : game.goLive,
            icon: const Icon(Icons.skip_next),
            style: circleStyle,
          )),
        ],
      ),
    );
  }

  Widget sidePanel() {
    final l10n = L10n.instance;
    final filtered = filterOpenings(openingSearch);
    final currentOpeningId = filtered.any((o) => o.id == game.selectedOpeningId)
        ? game.selectedOpeningId
        : filtered.first.id;
    final outline = Theme.of(context).colorScheme.outline;
    final boxColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    // altezza comune dei 4 controlli: cerca, tendina aperture, Elo, nuova partita
    const rowHeight = 52.0;
    final selectorBox = BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      color: boxColor,
      border: Border.all(color: outline),
      boxShadow: softShadow(context),
    );
    final circleShadow = BoxDecoration(shape: BoxShape.circle, boxShadow: softShadow(context));
    final circleStyle = IconButton.styleFrom(
      shape: const CircleBorder(),
      side: BorderSide(color: outline),
      backgroundColor: boxColor,
      minimumSize: const Size(56, 56),
      padding: const EdgeInsets.all(14),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: const Text(
                    'Opening Assistant',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DecoratedBox(
                decoration: circleShadow,
                child: PopupMenuButton<AppLanguage>(
                  icon: const Icon(Icons.translate),
                  initialValue: l10n.lang,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  style: circleStyle,
                  onSelected: (l) => l10n.setLang(l),
                  itemBuilder: (_) => [
                    for (final l in AppLanguage.values)
                      PopupMenuItem(
                        value: l,
                        child: Text("${l.flag} ${l.nativeName}"),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 1. cerca apertura o difesa
          Text(l10n.t("openingDefense"), style: Theme.of(context).textTheme.titleSmall),
          // 1. cerca apertura o difesa (stesso riquadro delle tendine)
          Container(
            height: rowHeight,
            decoration: selectorBox,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: TextField(
                style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration.collapsed(
                  hintText: l10n.t("searchPh"),
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).hintColor,
                  ),
                ).copyWith(
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (q) {
                  setState(() {
                    openingSearch = q;
                    final f = filterOpenings(q);
                    if (f.isNotEmpty && game.selectedOpeningId != f.first.id) {
                      game.selectedOpeningId = f.first.id;
                    }
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 2. tendina delle aperture
          Container(
            height: rowHeight,
            decoration: selectorBox,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String>(
              value: currentOpeningId,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              menuMaxHeight: 340,
              borderRadius: BorderRadius.circular(14),
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
              items: [
                for (final o in filtered)
                  DropdownMenuItem(
                    value: o.id,
                    child: Text(
                      o.localizedLabel(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
              ],
              onChanged: (id) => setState(() => game.selectedOpeningId = id ?? game.selectedOpeningId),
            ),
          ),
          // nella partita libera si puo' scegliere il colore
          if (game.opening.id == "free") ...[
            const SizedBox(height: 8),
            Text(extraLabel('playAs', l10n.lang.name), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: _freeColorButton(kWhite)),
                const SizedBox(width: 8),
                Expanded(child: _freeColorButton(kBlack)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          // 3. scelta Elo
          Text(l10n.t("eloOpponent"), style: Theme.of(context).textTheme.titleSmall),
          Container(
            height: rowHeight,
            decoration: selectorBox,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<int>(
              value: game.selectedElo,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(14),
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
              items: [
                for (final e in GameModel.eloOptions)
                  DropdownMenuItem(value: e, child: Text("$e")),
              ],
              onChanged: (e) => setState(() => game.selectedElo = e ?? game.selectedElo),
            ),
          ),
          const SizedBox(height: 12),
          // 4. nuova partita
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: softShadow(context),
            ),
            child: SizedBox(
              height: rowHeight,
              width: double.infinity,
              child: FilledButton(
                onPressed: game.newGame,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  side: BorderSide(color: outline),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh),
                    const SizedBox(width: 8),
                    Flexible(child: Text(l10n.t("newGame"), overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(game.message, style: Theme.of(context).textTheme.bodySmall),
          if (game.gameOver != null) ...[
            const SizedBox(height: 8),
            EndGameBanner(
              text: game.gameOver!,
              won: game.gameOver == l10n.t("mateWin"),
            ),
            const SizedBox(height: 8),
            // riepilogo: mosse, apertura seguita, materiale
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border.all(color: Theme.of(context).colorScheme.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    extraLabel('summary', l10n.lang.name),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text('${extraLabel('movesPlayed', l10n.lang.name)}: ${game.movesPlayed}'),
                  Text(_theoryLine(l10n)),
                  Text(game.materialText),
                ],
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              Text(l10n.t("captured"), style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              Text(
                game.materialText,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: game.materialScore == 0 ? Theme.of(context).hintColor : null,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(l10n.t("byWhite"), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 6),
              Expanded(child: capturedRow(game.capturedByWhite)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(l10n.t("byBlack"), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 6),
              Expanded(child: capturedRow(game.capturedByBlack)),
            ],
          ),
          const Divider(height: 24),
          Text(l10n.t("moves"), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          if (MediaQuery.of(context).size.width < 950) ...[
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Text(
                  game.moveHistoryText,
                  style: const TextStyle(fontFamily: 'sans-serif'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _panelIconColumn(l10n, axis: Axis.horizontal),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: SingleChildScrollView(
                      child: Text(
                        game.moveHistoryText,
                        style: const TextStyle(fontFamily: 'sans-serif'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _panelIconColumn(l10n),
              ],
            ),
        ],
      ),
    );
  }

  /// Icone tema, caffe' e suoni: colonna accanto alle mosse sul desktop,
  /// riga orizzontale su telefono.
  Widget _panelIconColumn(L10n l10n, {Axis axis = Axis.vertical}) {
    final outline = Theme.of(context).colorScheme.outline;
    final boxColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    final circleShadow = BoxDecoration(shape: BoxShape.circle, boxShadow: softShadow(context));
    ButtonStyle circleStyle({bool highlight = false}) => IconButton.styleFrom(
      shape: const CircleBorder(),
      side: BorderSide(
        color: highlight ? Theme.of(context).colorScheme.primary : outline,
        width: highlight ? 2.5 : 1,
      ),
      backgroundColor: boxColor,
      minimumSize: const Size(56, 56),
      padding: const EdgeInsets.all(14),
    );
    Widget wrap(Widget child) => DecoratedBox(decoration: circleShadow, child: child);
    final gap = axis == Axis.vertical
        ? const SizedBox(height: 8)
        : const SizedBox(width: 8);
    final buttons = <Widget>[
      wrap(IconButton(
        onPressed: Sounds.instance.toggle,
        icon: Icon(Sounds.instance.enabled ? Icons.volume_up : Icons.volume_off),
        style: circleStyle(),
      )),
      wrap(IconButton(
        onPressed: AppTheme.instance.toggle,
        icon: Icon(AppTheme.instance.dark ? Icons.light_mode : Icons.dark_mode),
        style: circleStyle(),
      )),
      wrap(IconButton(
        onPressed: () => openDonatePage(),
        icon: const Icon(Icons.coffee),
        style: circleStyle(),
      )),
    ];
    final children = <Widget>[
      buttons[0],
      for (var i = 1; i < buttons.length; i++) ...[gap, buttons[i]],
    ];
    return Flex(
      direction: axis,
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: axis == Axis.horizontal
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: children,
    );
  }

  Widget _freeColorButton(int c) {
    final l10n = L10n.instance;
    final selected = game.freePlayColor == c;
    final outline = Theme.of(context).colorScheme.outline;
    final label = l10n.t(c == kWhite ? "white" : "black");
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: softShadow(context),
      ),
      child: SizedBox(
        height: 44,
        child: FilledButton(
          onPressed: () => setState(() {
            game.freePlayColor = c;
            game.newGame();
          }),
          style: FilledButton.styleFrom(
            shape: shape,
            backgroundColor: c == kWhite ? Colors.white : Colors.black,
            foregroundColor: c == kWhite ? Colors.black : Colors.white,
            side: BorderSide(
              color: selected ? Theme.of(context).colorScheme.primary : outline,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }

  String _theoryLine(L10n l10n) {
    final ply = game.theoryPly;
    if (ply < 0) return extraLabel('theoryLeft', l10n.lang.name);
    if (ply >= game.opening.moves.length) return extraLabel('theoryFull', l10n.lang.name);
    final move = (ply + 1) ~/ 2;
    return extraLabel('theoryUntil', l10n.lang.name).replaceFirst('%d', '$move');
  }

  Widget capturedRow(List<int> pieces) {
    final sorted = [...pieces]..sort((a, b) => typeOf(b).compareTo(typeOf(a)));
    if (sorted.isEmpty) {
      return Text(
        "—",
        style: TextStyle(color: Theme.of(context).hintColor, fontSize: 18),
      );
    }
    return Wrap(
      spacing: 0,
      children: [
        for (final p in sorted)
          Builder(
            builder: (_) {
              final svgData = PieceImages.svg(p);
              return svgData != null
                  ? SvgPicture.string(
                      svgData,
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => _glyphFallback(p, 22),
                    )
                  : _glyphFallback(p, 22);
            },
          ),
      ],
    );
  }
}

/// Ombra morbida condivisa: scacchiera, selettori e pulsanti.
List<BoxShadow> softShadow(BuildContext context) => [
      BoxShadow(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.25),
        blurRadius: 4,
        offset: const Offset(0, 1),
      ),
    ];

/// Barra verticale del vantaggio (stile chess.com): bianco in basso, nero in alto,
/// con il valore del vantaggio scritto sopra la barra. Basata sulla valutazione
/// del motore; ripiega sul materiale se il motore non risponde.
class AdvantageBar extends StatelessWidget {
  final int? evalCp; // centesimi di pedone dal punto di vista del Bianco; null = n/d
  final int materialScore; // ripiego quando il motore non ha valutato
  final double height;
  const AdvantageBar({super.key, required this.evalCp, required this.materialScore, required this.height});

  /// Frazione della barra occupata dal Bianco (probabilita' di vittoria).
  static double whiteShare(int? evalCp, int materialScore) {
    final cp = evalCp;
    if (cp == null) return (0.5 + materialScore / 20).clamp(0.05, 0.95);
    if (cp >= 10000) return 1.0;
    if (cp <= -10000) return 0.0;
    final prob = 1.0 / (1.0 + math.exp(-0.00368208 * cp));
    return prob.clamp(0.03, 0.97);
  }

  String get _label {
    final cp = evalCp;
    if (cp == null) return '';
    if (cp >= 10000) return 'M';
    if (cp <= -10000) return '-M';
    final pawns = cp / 100.0;
    return pawns > 0 ? '+${pawns.toStringAsFixed(1)}' : pawns.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final share = whiteShare(evalCp, materialScore);
    final darkMode = Theme.of(context).brightness == Brightness.dark;
    // bordo deciso: scuro sullo sfondo chiaro, chiaro sullo sfondo notturno
    final outline = darkMode
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : Theme.of(context).colorScheme.onSurface;
    final numberColor = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      height: height,
      child: Row(
        children: [
          // valore del vantaggio a sinistra della barra, in orizzontale
          SizedBox(
            width: 30,
            child: Center(
              child: Text(
                _label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: numberColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 24,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: outline, width: 2.5),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                boxShadow: softShadow(context),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Stack(
                  children: [
                    Positioned.fill(child: Container(color: const Color(0xFF1E1E1E))),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: AnimatedContainer(
                        key: const Key('advbar-white'),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        height: height * share,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner di fine partita con animazione di entrata (rimbalzo + dissolvenza).
class EndGameBanner extends StatelessWidget {
  final String text;
  final bool won;
  const EndGameBanner({super.key, required this.text, required this.won});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, v, child) {
        final clamped = v.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.scale(scale: 0.3 + 0.7 * clamped, child: child),
        );
      },
      child: Container(
        width: double.infinity,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: won ? Colors.green.withValues(alpha: 0.9) : Colors.red.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          boxShadow: softShadow(context),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

/// Pezzo che si riavvolge: nasce sulla casa di partenza e scorre indietro
/// fino a quella di arrivo (una sola volta, alla creazione).
class _RewindPiece extends StatefulWidget {
  final Offset fromCell;
  final Offset toCell;
  final double cell;
  final Widget child;
  const _RewindPiece({
    super.key,
    required this.fromCell,
    required this.toCell,
    required this.cell,
    required this.child,
  });

  @override
  State<_RewindPiece> createState() => _RewindPieceState();
}

class _RewindPieceState extends State<_RewindPiece> {
  bool _go = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _go = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _go ? widget.toCell : widget.fromCell;
    return AnimatedPositioned(
      left: c.dx * widget.cell,
      top: c.dy * widget.cell,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      child: widget.child,
    );
  }
}

/// Ripiego con i glifi Unicode se il SVG non carica (mai caselle vuote).
Widget _glyphFallback(int piece, double cell) {
  final isWhite = colorOf(piece) == kWhite;
  return Stack(
    alignment: Alignment.center,
    children: [
      Text(
        filledGlyph(piece),
        style: TextStyle(
          fontSize: cell * 0.9,
          fontWeight: FontWeight.w900,
          color: isWhite ? Colors.black : Colors.white,
        ),
      ),
      Text(
        filledGlyph(piece),
        style: TextStyle(
          fontSize: cell * 0.82,
          fontWeight: FontWeight.w900,
          color: isWhite ? Colors.white : Colors.black,
        ),
      ),
    ],
  );
}

/// Percorso del SVG del pezzo (set Cburnett, come Lichess).
String pieceAsset(int p) {
  const names = ['', 'P', 'N', 'B', 'R', 'Q', 'K'];
  final color = colorOf(p) == kWhite ? 'w' : 'b';
  return 'assets/pieces/$color${names[typeOf(p)]}.svg';
}

/// Colori della scacchiera (come la versione macOS originale).
class GameColors {
  static const light = Color.fromARGB(255, 242, 224, 198);
  static const dark = Color.fromARGB(255, 102, 79, 56);
}

/// Glifo "pieno" per entrambi i colori (bordo spesso + riempimento).
String filledGlyph(int p) {
  const filled = ["", "♟", "♞", "♝", "♜", "♛", "♚"];
  final t = typeOf(p);
  if (t < 0 || t >= filled.length) return "?";
  return filled[t];
}
