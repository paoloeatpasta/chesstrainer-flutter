# Chess Trainer (Flutter)

Porting multi-piattaforma di **ChessTrainer**, l'allenatore di scacchi scritto in origine in Swift/SwiftUI per macOS. Grazie a Flutter la stessa codebase gira su **Windows**, **Android**, **macOS**, **Linux** e nel **browser** (web app).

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
- **Pulsante donazioni** ☕: apre la pagina Ko-fi dello sviluppatore (configurabile in `lib/src/donate.dart`) — l'app resta gratis

## Web app (GitHub Pages)

L'app è anche una web app: la CI la compila e la pubblica automaticamente su GitHub Pages a ogni push su `main`, all'indirizzo `https://paoloeatpasta.github.io/chesstrainer-flutter/`.

- Su web il motore Stockfish gira tramite **WebAssembly in un Web Worker** (build lite di [stockfish.js](https://github.com/nmrugg/stockfish.js), ~1,8 MB, inclusa in `web/stockfish/`)
- Requisito: nella repo, *Settings → Pages → Source* deve essere impostato su **GitHub Actions**
- Per provarla in locale: `flutter run -d chrome`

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

La forza del motore è regolata via le opzioni UCI di Stockfish (`UCI_Elo`, `Skill Level`, `UCI_LimitStrength`): sotto Elo 1320 il pacchetto usa la combinazione minima consentita più un `Skill Level` proporzionale.

- **Android, Windows, macOS, Linux**: Stockfish gira in-process tramite FFI (package [`stockfish`](https://pub.dev/packages/stockfish)), senza file binari esterni da installare
- **Web**: Stockfish 19 lite in WASM dentro un Web Worker (`lib/src/engine_web.dart`)

L'interfaccia comune è `lib/src/engine.dart`, con selezione automatica del backend a compile-time.

## Grafica dei pezzi

I pezzi sono il set vettoriale **Cburnett** di C. M. L. Burnett (lo stesso usato da Lichess), incluso in `assets/pieces/` e distribuito con licenza CC-BY-SA 3.0. Restano nitidi a ogni dimensione su tutte le piattaforme.

## Licenza

Il progetto è distribuito con licenza **GPL-3.0** (vedi `LICENSE`): il motore Stockfish integrato è GPL-3.0, quindi l'app che lo incorpora deve essere distribuita con la stessa licenza. Il codice resta gratuito e open source.

## Verificare senza un PC Windows

La repo include un workflow **GitHub Actions** (`.github/workflows/build.yml`) che a ogni push su `main`:

1. esegue `flutter analyze` e tutti i test;
2. compila l'app su una macchina **Windows** di GitHub e pubblica l'`exe` come artifact;
3. compila l'**APK Android** (per architettura) e lo pubblica come artifact;
4. compila l'app **macOS** (se un runner è disponibile).

Per scaricare gli eseguibili senza avere un PC Windows: apri la repo → scheda **Actions** → clicca l'ultima esecuzione di *Build & Test* → sezione **Artifacts** in fondo alla pagina → scarica `chesstrainer-windows` o `chesstrainer-android`. L'APK si installa su un telefono Android abilitando "Installa app da origini sconosciute".

## Sicurezza e privacy

**Per chi scarica l'app:**

- **Nessuna comunicazione di rete**: l'app non effettua alcuna richiesta internet e non chiede alcun permesso Android (nemmeno `INTERNET`). Il motore Stockfish gira interamente in locale, dentro l'app
- **Nessun dato raccolto**: l'unica informazione salvata è la lingua scelta, nel salvataggio locale del dispositivo
- **Nessun account richiesto**: non ci sono login, pubblicità né tracker
- L'unico contenuto esterno è il pulsante donazioni, che apre il browser con la pagina Ko-fi: la transazione avviene su ko-fi.com, mai dentro l'app

**Per chi esamina il codice:**

- Nessuna API key, token o segreto nel codice o nella cronologia git (verificato)
- Il codice è offuscato (`--obfuscate`) nelle build di rilascio per rendere più difficile la decompilazione
- Il C++ di Stockfish incluso in `packages/stockfish_local` è privo di codice di rete
- Le build sono riproducibili da chiunque con `flutter build` a partire da questo codice

**Note sul grado di fiducia (per la piena trasparenza):**

- L'`exe` Windows **non è firmato con un certificato di code signing**: al primo avvio Windows SmartScreen può mostrare l'avviso "Proteggi il tuo PC". Il certificato costa ~100-400 €/anno e non è previsto per un progetto gratuito; chiunque può verificare il codice sorgente e ricompilare da solo
- L'APK Android è firmato con una chiave generata automaticamente dalla CI: sicuro per l'installazione diretta, ma per il Play Store serve una [keystore personale](https://docs.flutter.dev/deployment/android#signing-the-app)
- Le release sono firmate da GitHub Releases e scaricabili solo via HTTPS
