<p align="center">
  <img src="img/icon.png" alt="My Wallet Logo" width="110" />
</p>

<h1 align="center">My Wallet</h1>

<p align="center">
  <strong>App Android open-source in Flutter/Dart per la gestione personale delle finanze, 100% locale e orientata alla privacy.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Storage-SQLite%20Locale-1E88E5" alt="SQLite" />
  <img src="https://img.shields.io/badge/Cloud-Zero%20Cloud-0B0E14" alt="Zero Cloud" />
</p>

---

## Caratteristiche principali

- **100% Locale & Privata**: nessun server esterno, nessun account, nessun tracciamento. Tutti i dati restano nel database SQLite (`mywallet.db`) sul dispositivo.
- **Sicurezza integrata**: blocco opzionale con **PIN a 4 cifre** (salvato con hash SHA-256 in `FlutterSecureStorage`) e sblocco con **impronta digitale** (`local_auth`) sui dispositivi supportati.
- **Dashboard Wallet**: saldo/liquidità sempre in evidenza, grafico dell'andamento con filtri temporali (`1S`, `1M`, `3M`, `1A`, `TUTTO`), azioni rapide e ricerca nei movimenti.
- **Entrate & Uscite con completamento automatico**:
  - Categorie dedicate per entrate (*Stipendio, Rimborso, Donazione, Vendita, Freelance, Regalo, Interessi, Altro*) e uscite (*Acquisti generici, Cibo, Vestiti, Videogiochi, Elettronica, Trasporti, Casa & Bollette, Salute, Svago, Abbonamenti, Altro*).
  - **Registro automatico delle entità**: chi versa o riceve denaro viene salvato automaticamente e suggerito nei movimenti successivi senza doverlo riscrivere.
  - Data, ora e note aggiuntive per ogni movimento.
- **Grafici Settimanali e Mensili**: confronto visivo tra entrate, uscite e utile netto, più ripartizione percentuale delle uscite per categoria.
- **Scheda Entità**: elenco filtrabile di tutte le persone/aziende/negozi con vista dettaglio dedicata (bilancio netto, grafico ultimi 6 mesi e storico completo dei record).
- **Backup & Cambio dispositivo**: esportazione completa in formato **JSON** (condivisibile su Drive, file locali, ecc.) e importazione con scelta tra *Aggiungi* o *Sostituisci tutto*.

---

## Struttura del progetto

```text
lib/
├── main.dart                         # Entry point, localizzazione IT e AuthGate
├── theme/
│   └── app_theme.dart                # Palette colori e tema dark OLED
├── models/
│   └── finance_models.dart           # Modelli dati e categorie predefinite
├── services/
│   ├── database_service.dart         # SQLite locale + export/import JSON
│   ├── auth_service.dart             # Gestione PIN (SHA-256) e biometria
│   └── backup_service.dart           # Condivisione e selezione file JSON
├── utils/
│   └── formatters.dart               # Formattazione valuta (€) e date (it_IT)
└── screens/
    ├── lock_screen.dart              # Schermata PIN e impronta digitale
    ├── home_shell.dart               # Navigazione principale a pillola
    ├── wallet_screen.dart            # Home con saldo, grafico e movimenti
    ├── add_transaction_screen.dart   # Inserimento/modifica con autocomplete
    ├── stats_screen.dart             # Grafici settimanali/mensili e categorie
    ├── entities_screen.dart          # Elenco entità con filtri e ricerca
    ├── entity_detail_screen.dart     # Dettaglio entità con grafico e storico
    └── settings_screen.dart          # Sicurezza e backup/ripristino
```

---

## Avvio in locale

### Prerequisiti

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.5+)
- Android SDK / Android Studio (per compilare o eseguire su dispositivo/emulatore)

### Comandi

```bash
# 1. Clona il repository
git clone https://github.com/<TUO_UTENTE>/mywallet.git
cd mywallet

# 2. Scarica le dipendenze
flutter pub get

# 3. Esegui i test
flutter test

# 4. Avvia su dispositivo Android collegato o emulatore
flutter run

# 5. Compila l'APK release
flutter build apk --release
```

L'APK compilato si troverà in `build/app/outputs/flutter-apk/app-release.apk`.

### Build automatica dell'APK tramite GitHub Actions

Il progetto include il workflow [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml): ad ogni push su `main` (o tramite avvio manuale da **Actions → Build Android APK → Run workflow**), GitHub compila automaticamente l'APK release e lo rende scaricabile come artifact (`MyWallet-APK`).

---

## Come personalizzarla

- **Colori e stile**: modifica `AppColors` in [`lib/theme/app_theme.dart`](lib/theme/app_theme.dart).
- **Categorie di entrate/uscite**: aggiungi o modifica gli elementi in [`lib/models/finance_models.dart`](lib/models/finance_models.dart) (`FinanceCategories`).
- **Icona dell'app**: sostituisci `img/icon.png` ed esegui:
  ```bash
  dart run flutter_launcher_icons
  ```

---

## Contribuire

Contributi, segnalazioni di bug e nuove idee sono i benvenuti!

1. Fai un **Fork** del repository.
2. Crea un branch dedicato per la tua modifica:
   ```bash
   git checkout -b feat/nome-funzionalita
   ```
3. Assicurati che l'analisi statica e i test passino senza errori:
   ```bash
   flutter analyze
   flutter test
   ```
4. Fai commit e push sul tuo fork, poi apri una **Pull Request** descrivendo chiaramente le modifiche proposte.

---

## Licenza

Questo progetto è distribuito liberamente per uso personale e comunitario. Puoi aggiungervi una licenza `MIT` (o quella che preferisci) creando un file `LICENSE` nella root del repository.
