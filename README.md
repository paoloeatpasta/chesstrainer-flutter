# Chess Trainer (Flutter)

Porting multi-piattaforma di **ChessTrainer**, l'allenatore di scacchi scritto in origine in Swift/SwiftUI per macOS. Grazie a Flutter la stessa codebase gira su **Windows**, **Android** e **macOS** (e anche Linux desktop).

L'app è gratuita e lo resterà; in futuro è prevista la possibilità di lasciare una donazione per chi lo desidera.

## Funzionalità (parità con la versione macOS)

- Gioca contro **Stockfish** con Elo selezionabile da 700 a 3190
- **84 linee di apertura/difesa** con allenamento guidato (il motore segue la linea finché resti in teoria)
- Scacchiera con **animazioni a molla**, evidenziazione ultima mossa, scacco e destinazioni legali
- **Revisione della partita**: torna indietro/avanti tra le posizioni in sola lettura
- Pezzi catturati e **punteggio materiale** in tempo reale
- Storico mosse in notazione SAN
- **9 lingue** con selettore a bandierine: 🇬🇧 🇮🇹 🇪🇸 🇫🇷 🇵🇹 🇷🇺 🇨🇳 🇸🇦 🇮🇳
- Layout responsivo: pannello laterale su desktop, verticale su telefono

## Requisiti

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (canale stabile, 3.x)
- Per Windows: Visual Studio con il carico di lavoro "Sviluppo desktop con C++"
- Per Android: Android Studio / Android SDK
- Per macOS: Xcode e CocoaPods

## Compilazione

```bash
flutter pub get

# Windows
flutter build windows        # .exe in build/windows/x64/runner/Release/

# Android
flutter build apk            # APK in build/app/outputs/flutter-apk/
# oppure un AppBundle per il Play Store:
flutter build appbundle

# macOS
flutter build macos

# Esecuzione in sviluppo
flutter run -d windows       # oppure -d android / -d macos / -d linux
```

## Test

```bash
flutter test
```

La suite verifica la logica scacchistica (perft fino a depth 3, arrocchi, en passant, promozioni, stallo, regola delle 50 mosse) e che tutte le 84 linee di apertura siano sequenze di mosse legali.

## Struttura del progetto

```
lib/
  main.dart                  # UI: scacchiera, pannello laterale, revisione
  src/
    board.dart               # Motore di regole scacchi (Board, Move, SAN, FEN)
    engine.dart              # Wrapper UCI di Stockfish (package `stockfish`)
    game_model.dart          # Stato di gioco (ChangeNotifier)
    openings.dart            # Tipi aperture + filtro ricerca
    i18n.dart                # Localizzazione runtime (9 lingue)
    openings_data.dart       # [generato] 84 linee di apertura
    openings_localized_data.dart  # [generato] nomi aperture localizzati
    i18n_data.dart           # [generato] stringhe UI per lingua
```

I file `*_data.dart` sono generati a partire dalle tabelle della versione Swift originale.

## Come funziona il motore

La forza del motore è regolata via le opzioni UCI di Stockfish (`UCI_Elo`, `Skill Level`, `UCI_LimitStrength`): sotto Elo 1320 il pacchetto usa la combinazione minima consentita più un `Skill Level` proporzionale. Su tutte le piattaforme Stockfish gira in-process tramite FFI (package [`stockfish`](https://pub.dev/packages/stockfish)), senza file binari esterni da installare.
