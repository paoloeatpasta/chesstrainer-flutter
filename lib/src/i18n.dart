import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n_data.dart';
import 'openings_localized_data.dart';

/// Localizzazione runtime: 9 lingue, default inglese, selettore a bandierine.
/// La lingua scelta e' salvata nelle SharedPreferences.
enum AppLanguage {
  en('🇬🇧', 'English'),
  it('🇮🇹', 'Italiano'),
  es('🇪🇸', 'Español'),
  fr('🇫🇷', 'Français'),
  pt('🇵🇹', 'Português'),
  ru('🇷🇺', 'Русский'),
  zh('🇨🇳', '中文'),
  ar('🇸🇦', 'العربية'),
  hi('🇮🇳', 'हिन्दी');

  final String flag;
  final String nativeName;
  const AppLanguage(this.flag, this.nativeName);

  String t(String key) => kUiStrings[name]?[key] ?? key;

  String f(String key, List<Object?> args) {
    var s = t(key);
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', args[i].toString());
    }
    return s;
  }
}

class L10n extends ChangeNotifier {
  static final L10n instance = L10n._();

  AppLanguage lang = AppLanguage.en;

  L10n._();

  /// Carica la lingua salvata (chiamato all'avvio, prima del primo frame).
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('appLanguage') ?? 'en';
    lang = AppLanguage.values.where((l) => l.name == raw).firstOrNull ?? AppLanguage.en;
  }

  /// Imposta la lingua e la persiste.
  Future<void> setLang(AppLanguage l) async {
    lang = l;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('appLanguage', l.name);
  }

  String t(String key) => lang.t(key);
  String f(String key, List<Object?> args) => lang.f(key, args);

  String openingName(String id, {required String italian}) {
    final entry = kOpeningsLocalized[id];
    return entry?[lang.name] ??
        (lang == AppLanguage.it ? italian : (entry?['en'] ?? italian));
  }
}
