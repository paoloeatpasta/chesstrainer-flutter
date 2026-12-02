import 'package:chesstrainer/main.dart';
import 'package:chesstrainer/src/game_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('su finestre desktop larghe ma basse la scacchiera non e\' tagliata', (tester) async {
    // 1200x700: layout ampio (>=950) con altezza ridotta, come un browser su MacBook
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    final boardRect = tester.getRect(find.byType(GestureDetector).first);
    expect(boardRect.width, boardRect.height, reason: 'la scacchiera resta quadrata');
    expect(boardRect.bottom, lessThanOrEqualTo(700), reason: 'il bordo inferiore resta dentro la finestra');
    expect(boardRect.right, lessThanOrEqualTo(1200), reason: 'il bordo destro resta dentro la finestra');
    // il pannello laterale resta a destra, non sovrapposto
    final boardCenter = boardRect.center;
    expect(boardCenter.dx, lessThan(1200 - 340), reason: 'il pannello laterale ha spazio per stare a destra');

    game.stopEngine();
  });

  testWidgets('su finestre molto basse la scacchiera si restringe invece di tagliarsi', (tester) async {
    tester.view.physicalSize = const Size(1400, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    final boardRect = tester.getRect(find.byType(GestureDetector).first);
    expect(boardRect.bottom, lessThanOrEqualTo(500), reason: 'nessun pezzo fuori schermo');
    expect(boardRect.width, boardRect.height);

    game.stopEngine();
  });
}
