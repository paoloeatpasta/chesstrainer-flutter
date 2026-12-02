import 'package:flutter/services.dart' show rootBundle;

/// Cache degli SVG dei pezzi caricati come stringa.
///
/// Necessaria per evitare il bug di flutter_svg in release
/// (flutter/flutter#158835): SvgPicture.asset passa il bundle a un isolate
/// e fallisce solo in build release. Caricando le stringhe con rootBundle
/// e renderizzando con SvgPicture.string il problema non si presenta.
class PieceImages {
  static final Map<int, String> _svgs = {};
  static bool _loading = false;

  static String? svg(int piece) => _svgs[piece];

  static bool get isLoaded => _svgs.isNotEmpty;

  static Future<void> ensureLoaded() async {
    if (isLoaded || _loading) return;
    _loading = true;
    const names = ['P', 'N', 'B', 'R', 'Q', 'K'];
    try {
      for (final color in ['w', 'b']) {
        for (var t = 1; t <= 6; t++) {
          _svgs[(color == 'w' ? 0 : 8) | t] =
              await rootBundle.loadString('assets/pieces/$color${names[t - 1]}.svg');
        }
      }
    } finally {
      _loading = false;
    }
  }
}
