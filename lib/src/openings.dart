import 'board.dart';
import 'i18n.dart';
import 'openings_data.dart';

class OpeningLine {
  final String id;
  final String name;
  final String eco;
  final List<String> moves; // mosse UCI dalla posizione iniziale, in ordine
  final int playerSide; // kWhite = l'utente gioca l'apertura, kBlack = la difesa
  const OpeningLine({
    required this.id,
    required this.name,
    required this.eco,
    required this.moves,
    required this.playerSide,
  });

  /// Etichetta corta per il menu a tendina: nome + codice ECO + colore.
  String shortLabel() {
    final l10n = L10n.instance;
    final nm = l10n.openingName(id, italian: name);
    final side = l10n.t(playerSide == kWhite ? 'white' : 'black');
    return '$nm ($eco) · $side';
  }

  /// Etichetta localizzata completa, nella lingua corrente dell'app.
  String localizedLabel() {
    final l10n = L10n.instance;
    final side = l10n.t(playerSide == kWhite ? 'white' : 'black');
    final nm = l10n.openingName(id, italian: name);
    return "$nm ($eco) — ${l10n.f('playsCol', [side])}";
  }
}

class Openings {
  static const List<OpeningLine> all = kOpeningLines;

  static OpeningLine byId(String id) {
    for (final o in all) {
      if (o.id == id) return o;
    }
    return all[0];
  }
}

/// Cerca aperture filtrando per nome/eco/id, ignorando maiuscole e accenti.
List<OpeningLine> filterOpenings(String query) {
  final q = stripDiacritics(query.trim().toLowerCase());
  if (q.isEmpty) return Openings.all;
  return Openings.all.where((o) {
    return stripDiacritics(o.name.toLowerCase()).contains(q) ||
        stripDiacritics(o.eco.toLowerCase()).contains(q) ||
        o.id.contains(q);
  }).toList();
}

String stripDiacritics(String s) {
  const map = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  var out = StringBuffer();
  for (final ch in s.split('')) {
    out.write(map[ch] ?? ch);
  }
  return out.toString();
}
