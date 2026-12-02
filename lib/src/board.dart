const int kWhite = 0;
const int kBlack = 8;

int typeOf(int p) => p & 7;
int colorOf(int p) => p & 8;
int makePiece(int t, int c) => t | c;

String sqName(int i) => String.fromCharCode(97 + i % 8) + (1 + i ~/ 8).toString();
int nameToSq(String s) {
  final b = s.codeUnits;
  final f = b[0] - 97;
  final r = b[1] - 49;
  return r * 8 + f;
}

class Move {
  final int from;
  final int to;
  final int promo; // 0 = none, else piece type 2..5
  const Move(this.from, this.to, [this.promo = 0]);

  String get uci {
    var s = sqName(from) + sqName(to);
    switch (promo) {
      case 5: s += 'q';
      case 4: s += 'r';
      case 3: s += 'b';
      case 2: s += 'n';
    }
    return s;
  }

  static Move? fromUci(String uci) {
    final b = uci.codeUnits;
    if (b.length < 4) return null;
    final f = (b[1] - 49) * 8 + (b[0] - 97);
    final t = (b[3] - 49) * 8 + (b[2] - 97);
    if (f < 0 || f >= 64 || t < 0 || t >= 64) return null;
    var p = 0;
    if (b.length >= 5) {
      switch (String.fromCharCode(b[4])) {
        case 'q': p = 5;
        case 'r': p = 4;
        case 'b': p = 3;
        case 'n': p = 2;
        default: return null;
      }
    }
    return Move(f, t, p);
  }

  @override
  bool operator ==(Object other) => other is Move && other.from == from && other.to == to && other.promo == promo;
  @override
  int get hashCode => from * 100 + to * 10 + promo;
  @override
  String toString() => uci;
}

sealed class GameResult {}
class Ongoing extends GameResult {}
class Check extends GameResult {}
class Checkmate extends GameResult {
  final int winner;
  Checkmate(this.winner);
}
class Stalemate extends GameResult {}
class FiftyMoveDraw extends GameResult {}

class Board {
  List<int> sq = List.filled(64, 0);
  int turn = kWhite;
  String castling = "KQkq";
  int ep = -1;
  int halfmove = 0;
  int fullmove = 1;

  Board();

  factory Board.initial() {
    final b = Board();
    b.setupInitial();
    return b;
  }

  Board? fromFenOrNull(String fen) => Board.fromFen(fen);

  static Board? fromFen(String fen) {
    final parts = fen.trim().split(RegExp(r'\s+'));
    if (parts.length < 4) return null;
    final rows = parts[0].split('/');
    if (rows.length != 8) return null;
    final b = Board();
    for (var ri = 0; ri < 8; ri++) {
      final rank = 7 - ri;
      var file = 0;
      for (final ch in rows[ri].split('')) {
        final d = int.tryParse(ch);
        if (d != null && d > 0) {
          file += d;
        } else {
          final isUpper = ch == ch.toUpperCase();
          final c = isUpper ? kWhite : kBlack;
          int t;
          switch (ch.toLowerCase()) {
            case 'p': t = 1;
            case 'n': t = 2;
            case 'b': t = 3;
            case 'r': t = 4;
            case 'q': t = 5;
            case 'k': t = 6;
            default: return null;
          }
          if (file >= 8) return null;
          b.sq[rank * 8 + file] = makePiece(t, c);
          file++;
        }
      }
      if (file != 8) return null;
    }
    b.turn = parts[1] == 'b' ? kBlack : kWhite;
    b.castling = parts[2] == '-' ? '' : parts[2];
    b.ep = parts[3] == '-' ? -1 : nameToSq(parts[3]);
    if (parts.length > 4) b.halfmove = int.tryParse(parts[4]) ?? 0;
    if (parts.length > 5) b.fullmove = int.tryParse(parts[5]) ?? 1;
    return b;
  }

  void setupInitial() {
    sq = List.filled(64, 0);
    const back = [4, 2, 3, 5, 6, 3, 2, 4];
    for (var f = 0; f < 8; f++) {
      sq[f] = makePiece(back[f], kWhite);
      sq[8 + f] = makePiece(1, kWhite);
      sq[48 + f] = makePiece(1, kBlack);
      sq[56 + f] = makePiece(back[f], kBlack);
    }
    turn = kWhite;
    castling = "KQkq";
    ep = -1;
    halfmove = 0;
    fullmove = 1;
  }

  Board clone() {
    final b = Board();
    b.sq = List.of(sq);
    b.turn = turn;
    b.castling = castling;
    b.ep = ep;
    b.halfmove = halfmove;
    b.fullmove = fullmove;
    return b;
  }

  int kingSq(int c) {
    for (var i = 0; i < 64; i++) {
      if (sq[i] == makePiece(6, c)) return i;
    }
    return -1;
  }

  bool isAttacked(int s, int by) {
    final f = s % 8, r = s ~/ 8;
    if (by == kWhite) {
      if (r > 0) {
        if (f > 0 && sq[s - 9] == makePiece(1, kWhite)) return true;
        if (f < 7 && sq[s - 7] == makePiece(1, kWhite)) return true;
      }
    } else {
      if (r < 7) {
        if (f > 0 && sq[s + 7] == makePiece(1, kBlack)) return true;
        if (f < 7 && sq[s + 9] == makePiece(1, kBlack)) return true;
      }
    }
    const knightJumps = [-2, -1, -2, 1, -1, -2, -1, 2, 1, -2, 1, 2, 2, -1, 2, 1];
    for (var k = 0; k < 8; k++) {
      final nf = f + knightJumps[k * 2], nr = r + knightJumps[k * 2 + 1];
      if (nf >= 0 && nf < 8 && nr >= 0 && nr < 8 && sq[nr * 8 + nf] == makePiece(2, by)) return true;
    }
    for (var df = -1; df <= 1; df++) {
      for (var dr = -1; dr <= 1; dr++) {
        if (df == 0 && dr == 0) continue;
        final nf = f + df, nr = r + dr;
        if (nf >= 0 && nf < 8 && nr >= 0 && nr < 8 && sq[nr * 8 + nf] == makePiece(6, by)) return true;
      }
    }
    const diag = [-1, -1, 1, -1, -1, 1, 1, 1];
    for (var k = 0; k < 4; k++) {
      var nf = f + diag[k * 2], nr = r + diag[k * 2 + 1];
      while (nf >= 0 && nf < 8 && nr >= 0 && nr < 8) {
        final p = sq[nr * 8 + nf];
        if (p != 0) {
          if (colorOf(p) == by && (typeOf(p) == 3 || typeOf(p) == 5)) return true;
          break;
        }
        nf += diag[k * 2];
        nr += diag[k * 2 + 1];
      }
    }
    const orth = [-1, 0, 1, 0, 0, -1, 0, 1];
    for (var k = 0; k < 4; k++) {
      var nf = f + orth[k * 2], nr = r + orth[k * 2 + 1];
      while (nf >= 0 && nf < 8 && nr >= 0 && nr < 8) {
        final p = sq[nr * 8 + nf];
        if (p != 0) {
          if (colorOf(p) == by && (typeOf(p) == 4 || typeOf(p) == 5)) return true;
          break;
        }
        nf += orth[k * 2];
        nr += orth[k * 2 + 1];
      }
    }
    return false;
  }

  bool inCheck(int c) => isAttacked(kingSq(c), c ^ 8);

  List<Move> pseudoMoves() {
    final moves = <Move>[];
    final c = turn;
    for (var i = 0; i < 64; i++) {
      final p = sq[i];
      if (p == 0 || colorOf(p) != c) continue;
      final t = typeOf(p), f = i % 8, r = i ~/ 8;
      switch (t) {
        case 1:
          final dir = c == kWhite ? 1 : -1;
          final startRank = c == kWhite ? 1 : 6;
          final promoRank = c == kWhite ? 7 : 0;
          final one = i + dir * 8;
          if (one >= 0 && one < 64 && sq[one] == 0) {
            if (one ~/ 8 == promoRank) {
              for (final pr in [5, 4, 3, 2]) {
                moves.add(Move(i, one, pr));
              }
            } else {
              moves.add(Move(i, one));
            }
            final two = i + dir * 16;
            if (r == startRank && two >= 0 && two < 64 && sq[two] == 0) {
              moves.add(Move(i, two));
            }
          }
          for (final df in [-1, 1]) {
            final nf = f + df;
            if (nf < 0 || nf >= 8) continue;
            final j = i + dir * 8 + df;
            if (j < 0 || j >= 64) continue;
            if (sq[j] != 0 && colorOf(sq[j]) != c) {
              if (j ~/ 8 == promoRank) {
                for (final pr in [5, 4, 3, 2]) {
                  moves.add(Move(i, j, pr));
                }
              } else {
                moves.add(Move(i, j));
              }
            } else if (sq[j] == 0 && j == ep) {
              moves.add(Move(i, j));
            }
          }
        case 2:
          const jumps = [-2, -1, -2, 1, -1, -2, -1, 2, 1, -2, 1, 2, 2, -1, 2, 1];
          for (var k = 0; k < 8; k++) {
            final nf = f + jumps[k * 2], nr = r + jumps[k * 2 + 1];
            if (nf >= 0 && nf < 8 && nr >= 0 && nr < 8) {
              final j = nr * 8 + nf;
              if (sq[j] == 0 || colorOf(sq[j]) != c) moves.add(Move(i, j));
            }
          }
        case 3:
        case 4:
        case 5:
          List<List<int>> dirs;
          if (t == 3) {
            dirs = [[-1, -1], [1, -1], [-1, 1], [1, 1]];
          } else if (t == 4) {
            dirs = [[-1, 0], [1, 0], [0, -1], [0, 1]];
          } else {
            dirs = [[-1, -1], [1, -1], [-1, 1], [1, 1], [-1, 0], [1, 0], [0, -1], [0, 1]];
          }
          for (final d in dirs) {
            var nf = f + d[0], nr = r + d[1];
            while (nf >= 0 && nf < 8 && nr >= 0 && nr < 8) {
              final j = nr * 8 + nf;
              if (sq[j] == 0) {
                moves.add(Move(i, j));
              } else {
                if (colorOf(sq[j]) != c) moves.add(Move(i, j));
                break;
              }
              nf += d[0];
              nr += d[1];
            }
          }
        case 6:
          for (var df = -1; df <= 1; df++) {
            for (var dr = -1; dr <= 1; dr++) {
              if (df == 0 && dr == 0) continue;
              final nf = f + df, nr = r + dr;
              if (nf >= 0 && nf < 8 && nr >= 0 && nr < 8) {
                final j = nr * 8 + nf;
                if (sq[j] == 0 || colorOf(sq[j]) != c) moves.add(Move(i, j));
              }
            }
          }
          final enemy = c ^ 8;
          if (c == kWhite && i == 4) {
            if (castling.contains('K') && sq[5] == 0 && sq[6] == 0 && sq[7] == makePiece(4, kWhite) &&
                !isAttacked(4, enemy) && !isAttacked(5, enemy) && !isAttacked(6, enemy)) {
              moves.add(const Move(4, 6));
            }
            if (castling.contains('Q') && sq[1] == 0 && sq[2] == 0 && sq[3] == 0 && sq[0] == makePiece(4, kWhite) &&
                !isAttacked(4, enemy) && !isAttacked(3, enemy) && !isAttacked(2, enemy)) {
              moves.add(const Move(4, 2));
            }
          }
          if (c == kBlack && i == 60) {
            if (castling.contains('k') && sq[61] == 0 && sq[62] == 0 && sq[63] == makePiece(4, kBlack) &&
                !isAttacked(60, enemy) && !isAttacked(61, enemy) && !isAttacked(62, enemy)) {
              moves.add(const Move(60, 62));
            }
            if (castling.contains('q') && sq[57] == 0 && sq[58] == 0 && sq[59] == 0 && sq[56] == makePiece(4, kBlack) &&
                !isAttacked(60, enemy) && !isAttacked(59, enemy) && !isAttacked(58, enemy)) {
              moves.add(const Move(60, 58));
            }
          }
      }
    }
    return moves;
  }

  List<Move> legalMoves() {
    final res = <Move>[];
    final c = turn;
    for (final m in pseudoMoves()) {
      final b = clone();
      b.apply(m);
      if (!b.inCheck(c)) res.add(m);
    }
    return res;
  }

  void apply(Move m) {
    final p = sq[m.from];
    final c = colorOf(p);
    final isPawn = typeOf(p) == 1;
    final isEnPassant = isPawn && m.to == ep && m.from % 8 != m.to % 8 && sq[m.to] == 0;
    final captured = isEnPassant ? makePiece(1, c ^ 8) : sq[m.to];

    if (isEnPassant) {
      sq[m.to + (c == kWhite ? -8 : 8)] = 0;
    }
    sq[m.to] = m.promo != 0 ? makePiece(m.promo, c) : p;
    sq[m.from] = 0;

    if (typeOf(p) == 6) {
      if (m.from == 4 && m.to == 6) {
        sq[5] = sq[7];
        sq[7] = 0;
      }
      if (m.from == 4 && m.to == 2) {
        sq[3] = sq[0];
        sq[0] = 0;
      }
      if (m.from == 60 && m.to == 62) {
        sq[61] = sq[63];
        sq[63] = 0;
      }
      if (m.from == 60 && m.to == 58) {
        sq[59] = sq[56];
        sq[56] = 0;
      }
    }

    var cr = castling;
    if (p == makePiece(6, kWhite)) cr = cr.replaceAll('K', '').replaceAll('Q', '');
    if (p == makePiece(6, kBlack)) cr = cr.replaceAll('k', '').replaceAll('q', '');
    if (m.from == 7 || m.to == 7) cr = cr.replaceAll('K', '');
    if (m.from == 0 || m.to == 0) cr = cr.replaceAll('Q', '');
    if (m.from == 63 || m.to == 63) cr = cr.replaceAll('k', '');
    if (m.from == 56 || m.to == 56) cr = cr.replaceAll('q', '');
    castling = cr;

    ep = (isPawn && (m.to - m.from).abs() == 16) ? (m.from + m.to) ~/ 2 : -1;
    halfmove = (isPawn || captured != 0) ? 0 : halfmove + 1;
    if (c == kBlack) fullmove++;
    turn ^= 8;
  }

  bool makeUCI(String uci) {
    final m = Move.fromUci(uci);
    if (m == null || !legalMoves().contains(m)) return false;
    apply(m);
    return true;
  }

  GameResult result() {
    if (legalMoves().isEmpty) {
      if (inCheck(turn)) return Checkmate(turn ^ 8);
      return Stalemate();
    }
    if (halfmove >= 100) return FiftyMoveDraw();
    if (inCheck(turn)) return Check();
    return Ongoing();
  }

  String fen() {
    final rows = <String>[];
    for (var r = 7; r >= 0; r--) {
      var row = "";
      var empty = 0;
      for (var f = 0; f < 8; f++) {
        final p = sq[r * 8 + f];
        if (p == 0) {
          empty++;
        } else {
          if (empty > 0) {
            row += '$empty';
            empty = 0;
          }
          const names = ["", "P", "N", "B", "R", "Q", "K"];
          var ch = names[typeOf(p)];
          if (colorOf(p) == kBlack) ch = ch.toLowerCase();
          row += ch;
        }
      }
      if (empty > 0) row += '$empty';
      rows.add(row);
    }
    final t = turn == kWhite ? 'w' : 'b';
    final c = castling.isEmpty ? '-' : castling;
    final e = ep >= 0 ? sqName(ep) : '-';
    return '${rows.join('/')} $t $c $e $halfmove $fullmove';
  }

  String san(Move m) {
    var s = "";
    final p = sq[m.from];
    final t = typeOf(p);
    final isCap = sq[m.to] != 0 || (t == 1 && m.to == ep && m.from % 8 != m.to % 8);
    if (t == 6) {
      if ((m.from == 4 && m.to == 6) || (m.from == 60 && m.to == 62)) {
        s = "O-O";
      } else if ((m.from == 4 && m.to == 2) || (m.from == 60 && m.to == 58)) {
        s = "O-O-O";
      } else {
        s = "K" + (isCap ? "x" : "") + sqName(m.to);
      }
    } else if (t == 1) {
      if (isCap) s = '${String.fromCharCode(97 + m.from % 8)}x';
      s += sqName(m.to);
      if (m.promo != 0) s += "=" + ["", "", "N", "B", "R", "Q"][m.promo];
    } else {
      s = ["", "", "N", "B", "R", "Q", "K"][t];
      final others = legalMoves().where((x) => x.to == m.to && x.from != m.from && typeOf(sq[x.from]) == t).toList();
      if (others.isNotEmpty) {
        final sameFile = others.any((x) => x.from % 8 == m.from % 8);
        final sameRank = others.any((x) => x.from ~/ 8 == m.from ~/ 8);
        if (!sameFile) {
          s += String.fromCharCode(97 + m.from % 8);
        } else if (!sameRank) {
          s += '${1 + m.from ~/ 8}';
        } else {
          s += sqName(m.from);
        }
      }
      if (isCap) s += "x";
      s += sqName(m.to);
    }
    final b = clone();
    b.apply(m);
    if (b.inCheck(b.turn)) s += b.legalMoves().isEmpty ? "#" : "+";
    return s;
  }
}
