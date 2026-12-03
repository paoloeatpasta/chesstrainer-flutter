/// Etichette aggiuntive (annulla, suoni, promozione, riepilogo) in 9 lingue.

String extraLabel(String key, String langCode) {
  const labels = <String, Map<String, String>>{
    'undo': {
      'en': 'Undo move', 'it': 'Annulla mossa', 'es': 'Deshacer jugada',
      'fr': 'Annuler le coup', 'pt': 'Desfazer jogada', 'ru': 'Отменить ход',
      'zh': '悔棋', 'ar': 'تراجع عن النقل', 'hi': 'चाल वापस',
    },
    'sound': {
      'en': 'Sounds', 'it': 'Suoni', 'es': 'Sonidos', 'fr': 'Sons',
      'pt': 'Sons', 'ru': 'Звук', 'zh': '音效', 'ar': 'الأصوات', 'hi': 'ध्वनि',
    },
    'promotion': {
      'en': 'Promote to:', 'it': 'Promuovi a:', 'es': 'Promover a:',
      'fr': 'Promouvoir en :', 'pt': 'Promover para:', 'ru': 'Превратить в:',
      'zh': '升变为：', 'ar': 'الترقية إلى:', 'hi': 'पदोन्नति करें:',
    },
    'summary': {
      'en': 'Game summary', 'it': 'Riepilogo partita', 'es': 'Resumen de la partida',
      'fr': 'Résumé de la partie', 'pt': 'Resumo da partida', 'ru': 'Итоги партии',
      'zh': '对局总结', 'ar': 'ملخص المباراة', 'hi': 'गेम सारांश',
    },
    'movesPlayed': {
      'en': 'Moves played', 'it': 'Mosse giocate', 'es': 'Jugadas jugadas',
      'fr': 'Coups joués', 'pt': 'Jogadas jogadas', 'ru': 'Сыгранных ходов',
      'zh': '总步数', 'ar': 'النقلات الملعوبة', 'hi': 'खेली चालें',
    },
    'theoryUntil': {
      'en': 'In theory until move %d', 'it': 'In teoria fino alla mossa %d',
      'es': 'En teoría hasta la jugada %d', 'fr': 'En théorie jusqu\'au coup %d',
      'pt': 'Na teoria até a jogada %d', 'ru': 'По теории до хода %d',
      'zh': '符合理论至第 %d 步', 'ar': 'وفق النظرية حتى النقلة %d', 'hi': 'सिद्धांत के अनुसार चाल %d तक',
    },
    'theoryFull': {
      'en': 'Full opening line followed!', 'it': 'Linea di apertura seguita tutta!',
      'es': '¡Línea de apertura completada!', 'fr': 'Ligne d\'ouverture complète !',
      'pt': 'Linha de abertura completa!', 'ru': 'Весь вариант разыгран!',
      'zh': '完整走出开局路线！', 'ar': 'اكتمل خط الافتتاحية!', 'hi': 'पूरी ओपनिंग लाइन!',
    },
    'theoryLeft': {
      'en': 'Free game', 'it': 'Partita libera', 'es': 'Partida libre',
      'fr': 'Partie libre', 'pt': 'Jogo livre', 'ru': 'Свободная партия',
      'zh': '自由对局', 'ar': 'لعبة حرة', 'hi': 'मुक्त खेल',
    },
    'playAs': {
      'en': 'Play as:', 'it': 'Gioca come:', 'es': 'Jugar como:',
      'fr': 'Jouer les :', 'pt': 'Jogar como:', 'ru': 'Играть за:',
      'zh': '执子颜色：', 'ar': 'العب بـ:', 'hi': 'इनके रूप में खेलें:',
    },
  };
  return labels[key]?[langCode] ?? labels[key]?['en'] ?? key;
}
