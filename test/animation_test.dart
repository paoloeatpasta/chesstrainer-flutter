import 'package:chesstrainer/main.dart';
import 'package:chesstrainer/src/game_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verifica che il pedone e2->e4 scivoli animato (posizioni intermedie tra
/// partenza e arrivo) invece di teletrasportarsi.
void main() {
  testWidgets('la mossa del pezzo e\' animata (scivola, non salta)', (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    final boardRect = tester.getRect(find.byType(GestureDetector).first);
    final cell = boardRect.width / 8;

    double topOf(Finder f) => tester.getTopLeft(f).dy - boardRect.top;

    // il pedone e2 ha id 13 (assegnato per ordine di casella: 0..15 bianchi)
    final pawnKey = const ValueKey(13);
    final startTop = topOf(find.byKey(pawnKey));
    expect(startTop, closeTo(cell * 6, 0.5), reason: 'il pedone parte da e2 (riga 6)');

    // tap su e2 poi e4
    await tester.tapAt(Offset(boardRect.left + cell * 4.5, boardRect.top + cell * 6.5));
    await tester.pump();
    await tester.tapAt(Offset(boardRect.left + cell * 4.5, boardRect.top + cell * 4.5));
    await tester.pump(); // applica la mossa (frame 0 dell'animazione)
    await tester.pump(const Duration(milliseconds: 100)); // frame intermedio

    final midTop = topOf(find.byKey(pawnKey));
    expect(midTop, greaterThan(cell * 4.05),
        reason: 'dopo 50ms il pezzo deve essere a meta\' strada (o comunque partito), non gia\' arrivato');
    expect(midTop, lessThan(cell * 5.9),
        reason: 'dopo 50ms il pezzo non deve essere ancora alla partenza');

    // al termine dell'animazione (340ms) deve essere esattamente su e4
    await tester.pumpAndSettle();
    final endTop = topOf(find.byKey(pawnKey));
    expect(endTop, closeTo(cell * 4, 0.5), reason: 'alla fine il pezzo e\' su e4 (riga 4)');

    game.stopEngine();
  });
}
