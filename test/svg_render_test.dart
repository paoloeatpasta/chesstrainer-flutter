import 'package:chesstrainer/main.dart';
import 'package:chesstrainer/src/game_model.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regressione del bug flutter/flutter#158835: dopo il caricamento degli SVG
/// come stringa, la scacchiera deve mostrare SvgPicture (non i glifi di ripiego).
void main() {
  testWidgets('i pezzi renderizzano come SvgPicture.string', (tester) async {
    final game = GameModel();
    game.initPieces();
    await tester.pumpWidget(ChessTrainerApp(game: game));

    // lascia completare il caricamento asincrono degli SVG
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.byType(SvgPicture), findsWidgets,
        reason: 'i pezzi devono essere renderizzati come SVG, non come glifi di ripiego');

    game.stopEngine();
  });
}
