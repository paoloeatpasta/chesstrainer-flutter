import 'package:chesstrainer/src/board.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('posizione iniziale: 20 mosse legali e FEN corretto', () {
    final b = Board.initial();
    expect(b.legalMoves().length, 20);
    expect(b.fen(), 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1');
  });

  test('perft depth 2 e 3 dalla posizione iniziale', () {
    final b = Board.initial();
    int perft(Board board, int depth) {
      if (depth == 0) return 1;
      var n = 0;
      for (final m in board.legalMoves()) {
        final clone = board.clone();
        clone.apply(m);
        n += perft(clone, depth - 1);
      }
      return n;
    }

    expect(perft(b, 1), 20);
    expect(perft(b, 2), 400);
    expect(perft(b, 3), 8902);
  });

  test('arrocco corto e lungo', () {
    final b = Board.fromFen('r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1')!;
    expect(b.san(const Move(4, 6)), 'O-O');
    expect(b.san(const Move(4, 2)), 'O-O-O');
    final b2 = b.clone()..apply(const Move(4, 6));
    expect(b2.sq[5] != 0 && b2.sq[7] == 0, true);
  });

  test('en passant', () {
    final b = Board.fromFen('4k3/8/8/8/4pP2/8/8/4K3 b - f3 0 1')!;
    final ep = b.legalMoves().where((m) => m.uci == 'e4f3').toList();
    expect(ep.length, 1);
    b.apply(ep.first);
    expect(b.sq[28], 0); // pedone bianco catturato en passant
  });

  test('promozione in SAN', () {
    final b = Board.fromFen('8/P6k/8/8/8/8/8/K7 w - - 0 1')!;
    expect(b.san(const Move(48, 56, 5)), 'a8=Q');
  });

  test('scacco matto: fool\'s mate', () {
    final b = Board.initial();
    for (final u in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
      expect(b.makeUCI(u), true, reason: u);
    }
    expect(b.result(), isA<Checkmate>());
  });

  test('stallo', () {
    final b = Board.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1')!;
    expect(b.result(), isA<Stalemate>());
  });

  test('regola delle 50 mosse', () {
    final b = Board.fromFen('8/8/4k3/8/8/4K3/8/8 w - - 99 60')!;
    b.apply(Move.fromUci('e3e4')!);
    expect(b.result(), isA<FiftyMoveDraw>());
  });
}
