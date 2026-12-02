import 'package:chesstrainer/src/board.dart';
import 'package:chesstrainer/src/openings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tutte le linee di apertura sono sequenze di mosse legali', () {
    for (final o in Openings.all) {
      final b = Board.initial();
      for (final uci in o.moves) {
        final m = Move.fromUci(uci);
        expect(m, isNotNull, reason: '${o.id}: UCI invalido "$uci"');
        expect(
          b.legalMoves().contains(m),
          true,
          reason: '${o.id}: mossa illegale "${uci}" in posizione ${b.fen()}',
        );
        b.apply(m!);
      }
    }
  });

  test("gli id sono unici e 'free' e la prima linea", () {
    final ids = Openings.all.map((o) => o.id).toSet();
    expect(ids.length, Openings.all.length);
    expect(Openings.all[0].id, 'free');
    expect(Openings.all[0].moves, isEmpty);
  });

  test('byId restituisce free per id sconosciuto', () {
    expect(Openings.byId('non-esiste').id, 'free');
  });

  test('filtro apertura per nome e codice ECO', () {
    final byEco = filterOpenings('C50');
    expect(byEco.map((o) => o.id), contains('italian'));
    final byName = filterOpenings('najdorf');
    expect(byName.map((o) => o.id), contains('najdorf'));
    expect(filterOpenings(''), Openings.all);
  });
}
