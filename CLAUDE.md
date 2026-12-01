# FURO – Frades Unidos pro sa Rinàschida de Othieri (Godot)

Versione "vera" del gioco che prima era la web app **Resolza** (https://github.com/gembutcher93/Resolza, sul PC in `C:\Users\morbo\OneDrive\Desktop\ResolzaGta\resolza-progetto\resolza`). La web app resta online come demo. Da lì si riusano **dati, documenti e decisioni**, non il codice.

Autore: Gem (tatuatore e sviluppatore, Ozieri). Parla italiano, tono informale. Testa sul telefono: Realme GT2 Pro.

## Regole (valgono sempre)

- Godot 4 stabile (ora 4.7.2), **GDScript** (niente C#), 2D, vista dall'alto stile GTA 1.
- I cattivi sono inventati. Le attività reali di Ozieri compaiono solo in modo neutro o positivo.
- Luca, Vittoria (Vicky) e Aldo solo in positivo. Aldo **mai** con un cognome.
- Niente ricalco di Google Maps: la mappa viene da `data.json` della web app (OpenStreetMap), che è già nostro.
- Persone reali di Ozieri (Trotters, Testarossa): non metterle finché Gem non lo dice.
- Commit piccoli e frequenti, messaggi in italiano, `git pull` prima di ogni `git push`. Se il push fallisce, dirlo subito con l'errore.
- Dopo ogni passo: avvia il progetto (MCP `godot`, `run_project` + `get_debug_output`), leggi gli errori e **guarda gli screenshot** (`DebugShot`) prima di dire che una cosa funziona.
- Tieni aggiornato questo file.

## Come si avvia

- Editor: `C:\Godot\Godot.exe --path .` (oppure MCP `launch_editor`). Scena principale: `scenes/main.tscn`.
- PC: WASD/frecce, Shift corsa (in auto: freno a mano), E azione (porte), F sali/scendi dall'auto, Spazio colpo, Esc/P pausa.
- Telefono: joystick a sinistra (nasce dove appoggi il pollice), pulsanti Colpisci, Corri, Auto, Azione a destra. Sul PC si vedono con `--touch`.

### Screenshot di controllo (DebugShot)

```
C:\Godot\Godot.exe --path . -- --shot=C:/Progetti/furo-godot/tools/shots/x.png [--at=30342,25262] [--wait=60] [--zoom=0.6] [--joy=0,-1] [--fai=cammina|corri|pugno|auto|guida|scendi|studio|entra|esci] [--touch]
```
`--at` è in metri nelle coordinate della web app (quelle di `data.json` e dei documenti di Resolza). Alla fine stampa fps medi, fotogramma peggiore, draw call e tempo di avvio, poi chiude. `tools/shots/` non va su git.

## Architettura

- **Scala**: 1 m = 40 px (`Furo.M`). L'origine del mondo è piazza Garibaldi (30342, 25262 m nelle coordinate della web app). `Furo.da_web(x_m, y_m)` converte.
- `scripts/Furo.gd` (autoload `Furo`): costanti (M, versione, velocità a piedi), azioni di input create in codice, `direzione()` da tastiera o joystick.
- `scripts/DebugShot.gd` (autoload): screenshot automatici (vedi sopra).
- `scripts/Main.gd` + `scenes/main.tscn`: crea Gem, la Panda e lo studio. Gestisce camera (anticipo nella direzione di marcia, zoom indietro con la velocità), porte con dissolvenza, pausa, area sicura del telefono. HUD con ancore nella scena.
- `scripts/Mappa.gd`: legge `data/mappa.json`. Aree, acque e ferrovie si costruiscono all'avvio a gruppi da 1 km. Strade ed edifici stanno in blocchi da 250 m, caricati 3×3 intorno al giocatore (uno nuovo per fotogramma). Ogni strato di ogni gruppo è **un solo array di triangoli** (classe `Mesh2`), cioè una draw call. Le strade diventano poligoni con `Geometry2D.offset_polyline` (giunti tondi). Gli edifici hanno ombra in basso a destra e collisione `ConcavePolygonShape2D` per blocco. La palette è quella della web app.
- `scripts/Personaggio.gd`: personaggio a pezzi montato **a runtime** dal rig del Manichino. Skeleton2D con Bone2D (busto, piedi, braccio-sup, avambraccio, mani), uno Sprite2D per pezzo, ombra separata 6 cm in basso a destra che non gira con la luce. Le animazioni (`fermo`, `camminata`, `corsa`, `pugno`, `coltello`, `catena`, `guida`) si generano in un AnimationPlayer con interpolazione cubica. Le braccia passano davanti o dietro al busto come nel Manichino.
- `scripts/Giocatore.gd`: Gem (CharacterBody2D). Cammina a 4,5 m/s e corre a 9,5 m/s (la web app aveva un solo passo, 9,5).
- `scripts/Auto.gd`: auto (CharacterBody2D) con la fisica di `stepCar2` della web app portata in m/s: accelerazione 44 m/s², massima 37 m/s, sterzo che cala con la velocità, derapata, freno a mano.
- `scripts/Studio.gd`: interno dello studio Podere 173 dalla planimetria di `interior.js`. Sta fuori mappa (`Main.STUDIO_ORIGINE`). La porta sulla mappa è il portone doppio di `story.js` (`STUDIO_DOOR`, 30483, 25373 m) in piazzetta Mannu, a circa 200 m da piazza Garibaldi.
- `scripts/Comandi.gd`: comandi touch con multitocco gestito a mano (i Button di Godot vedono solo il primo dito).

## Dati e strumenti

- `tools/sorgente/data.json`: copia della mappa della web app. `node tools/converti_mappa.mjs` → `data/mappa.json`, con coordinate intere in mezzi metri dall'origine (in Godot si moltiplica per 20). Le correzioni alla mappa vanno nel convertitore (esempio: il parcheggio OSM dentro l'anello di piazza Garibaldi diventa piazza pedonale).
- `data/fermate.json`: fermate ARST (`[nome, x_m, y_m, [linee]]`, coordinate della web app).
- `tools/` ha un `.gdignore`: Godot non lo importa, ma gli script si lanciano lo stesso con `--script`.
- **Personaggi e oggetti dal Manichino FURO**: lo ZIP si estrae in `assets/personaggi/FURO-pacchetto/`. I ridisegni di Procreate vanno in `assets/personaggi/FURO-disegni/` con lo stesso percorso e hanno la precedenza file per file. Entrambe le cartelle hanno un `.gdignore`. Poi si lancia:
  ```
  C:\Godot\Godot.exe --headless --path . --script res://tools/importa_personaggi.gd
  C:\Godot\Godot.exe --headless --path . --import
  ```
  Pezzi e oggetti vengono rimpiccioliti a 128 px/m e scritti in `assets/personaggi/<nome>/` e `assets/oggetti/`, con il rig (`<nome>_rig.json`) e `oggetti.json`. Si usano i **pezzi**: le pose disegnate fotogramma per fotogramma per ora non si usano.
- `docs/`: bibbia, missioni arcane e TODO copiati da Resolza.

## Esportazione Android

Preset "Android" in `export_presets.cfg`: debug, solo arm64, nome FURO, pacchetto `it.furo.othieri` (confermato da Gem), icona `assets/icon-192.png`, orientamento orizzontale a sensore. Il JSON va incluso (`include_filter`). Nel progetto è attiva la compressione texture ETC2/ASTC, che Android richiede.

Impostazioni dell'editor (Export → Android): JDK `C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot` (il JBR di Android Studio è Java 25, non usarlo), SDK `C:/Users/morbo/AppData/Local/Android/Sdk` (build-tools 35/36.1/37, platform 36), keystore di debug in `%APPDATA%/Godot/keystores/debug.keystore`.

**Niente deploy via USB**: Gem installa l'APK a mano. Si esporta solo così:
```
C:\Godot\Godot.exe --headless --path . --export-debug Android build/furo-debug.apk
```
Il risultato pesa circa 32 MB (`mappa.json` 4,8 MB, il resto è soprattutto il motore).

## Prestazioni (misurate)

PC (GTX 1060, monitor 144 Hz): circa 144 fps in piazza, fotogramma peggiore circa 10 ms, 35–75 draw call, avvio circa 2,3 s (di cui la lettura di `mappa.json` da 4,8 MB). Sul GT2 Pro ancora da misurare.
