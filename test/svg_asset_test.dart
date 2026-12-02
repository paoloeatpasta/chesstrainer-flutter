import 'package:chesstrainer/main.dart' show pieceAsset;
import 'package:chesstrainer/src/board.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('i 12 SVG dei pezzi sono registrati e caricabili dal bundle', () async {
    for (final p in [
      makePiece(1, kWhite), makePiece(2, kWhite), makePiece(3, kWhite),
      makePiece(4, kWhite), makePiece(5, kWhite), makePiece(6, kWhite),
      makePiece(1, kBlack), makePiece(2, kBlack), makePiece(3, kBlack),
      makePiece(4, kBlack), makePiece(5, kBlack), makePiece(6, kBlack),
    ]) {
      final path = pieceAsset(p);
      final data = await rootBundle.loadString(path);
      expect(data, contains('<svg'), reason: 'SVG mancante o vuoto: $path');
    }
  });
}
