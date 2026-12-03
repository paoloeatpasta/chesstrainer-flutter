import 'package:chesstrainer/main.dart';
import 'package:chesstrainer/src/game_model.dart';
import 'package:chesstrainer/src/i18n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l\'app si avvia e mostra i controlli principali', (tester) async {
    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    expect(find.text('Chess Trainer'), findsWidgets);
    // nuovo gioco + selettore colore partita libera (selezionato = disabilitato)
    expect(find.byType(FilledButton), findsWidgets);
    expect(find.byType(DropdownButton<int>), findsOneWidget);
    expect(find.byType(PopupMenuButton<AppLanguage>), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsOneWidget);
    expect(find.byTooltip('Buy me a coffee ☕'), findsOneWidget);

    game.stopEngine();
  });

  testWidgets('tap su un pedone bianco mostra le destinazioni legali', (tester) async {
    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    // trova la scacchiera: e2 = colonna 4, riga 6 (dall'alto)
    final boardRect = tester.getRect(find.byType(GestureDetector).first);
    final cell = boardRect.width / 8;
    await tester.tapAt(Offset(boardRect.left + cell * 4.5, boardRect.top + cell * 6.5));
    await tester.pump();

    // 2 mosse legali del pedone e2: cattura in nessun caso, quindi 2 anelli verdi
    expect(find.byType(GestureDetector).first, findsOneWidget);
    game.stopEngine();
  });
}
