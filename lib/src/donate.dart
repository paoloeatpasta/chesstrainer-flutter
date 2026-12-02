import 'package:url_launcher/url_launcher.dart';

/// Configurazione donazioni: sostituisci TUO-NOME con il tuo nome utente Ko-fi
/// (es. https://ko-fi.com/paoloderrico). Il pulsante appare nel pannello laterale
/// e apre questa pagina nel browser.
const String kDonateUrl = 'https://ko-fi.com/paoloeatpasta';

/// Etichetta del pulsante per lingua (stesse 9 lingue dell'app).
String donateLabel(String langCode) {
  const labels = <String, String>{
    'en': 'Buy me a coffee ☕',
    'it': 'Offrimi un caffè ☕',
    'es': 'Invítame a un café ☕',
    'fr': 'Offre-moi un café ☕',
    'pt': 'Me pague um café ☕',
    'ru': 'Угостить кофе ☕',
    'zh': '请我喝杯咖啡 ☕',
    'ar': 'اشترِ لي قهوة ☕',
    'hi': 'मुझे कॉफ़ी दें ☕',
  };
  return labels[langCode] ?? labels['en']!;
}

/// Apre la pagina donazioni nel browser esterno.
/// Ritorna false se non c'è un browser disponibile.
Future<bool> openDonatePage() async {
  final uri = Uri.tryParse(kDonateUrl);
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
