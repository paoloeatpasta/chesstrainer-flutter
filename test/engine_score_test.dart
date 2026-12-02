import 'package:chesstrainer/main.dart';
import 'package:chesstrainer/src/engine_native.dart' show UciScoreParser;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parser punteggi UCI (cp e mate)', () {
    expect(UciScoreParser.parse('info depth 10 score cp 34 nodes 123'), 34);
    expect(UciScoreParser.parse('info depth 10 score cp -125 nodes 1'), -125);
    expect(UciScoreParser.parse('info depth 20 score mate 3'), 9997);
    expect(UciScoreParser.parse('info depth 20 score mate -2'), -9998);
    expect(UciScoreParser.parse('info depth 10 nodes 123'), null);
  });

  test('mappa valutazione -> probabilita\' di vittoria del Bianco', () {
    // posizione pari: meta' barra
    expect(AdvantageBar.whiteShare(0, 0), closeTo(0.5, 0.01));
    // +1 pedone: Bianco chiaramente sopra
    expect(AdvantageBar.whiteShare(100, 0), greaterThan(0.55));
    expect(AdvantageBar.whiteShare(100, 0), lessThan(0.70));
    // +5 pedoni: vantaggio netto ma non ancora vittoria
    expect(AdvantageBar.whiteShare(500, 0), greaterThan(0.85));
    expect(AdvantageBar.whiteShare(500, 0), lessThan(0.99));
    // -3 pedoni: il Nero sopra (~25% per il Bianco con la curva di Lichess)
    expect(AdvantageBar.whiteShare(-300, 0), lessThan(0.30));
    expect(AdvantageBar.whiteShare(-300, 0), greaterThan(0.15));
    // matto: barra piena
    expect(AdvantageBar.whiteShare(10000, 0), 1.0);
    expect(AdvantageBar.whiteShare(-10000, 0), 0.0);
    // motore non disponibile: ripiego sul materiale
    expect(AdvantageBar.whiteShare(null, 3), closeTo(0.65, 0.001));
    expect(AdvantageBar.whiteShare(null, 0), 0.5);
  });
}
