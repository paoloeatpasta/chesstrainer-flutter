import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema giorno/notte persistente (modalita' scelta salvata sul dispositivo).
class AppTheme extends ChangeNotifier {
  static final AppTheme instance = AppTheme._();

  bool dark = false;

  AppTheme._();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    dark = prefs.getBool('appDarkTheme') ?? false;
  }

  Future<void> setDark(bool value) async {
    dark = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('appDarkTheme', value);
  }

  void toggle() => setDark(!dark);
}

/// Etichette dell'interruttore giorno/notte per lingua.
String themeModeLabel(String langCode, bool dark) {
  const labels = <String, String>{
    'en': 'Dark mode',
    'it': 'Modalità notte',
    'es': 'Modo nocturno',
    'fr': 'Mode nuit',
    'pt': 'Modo noturno',
    'ru': 'Тёмная тема',
    'zh': '夜间模式',
    'ar': 'الوضع الليلي',
    'hi': 'डार्क मोड',
  };
  return (labels[langCode] ?? labels['en']!) + (dark ? ' ✖' : '');
}
