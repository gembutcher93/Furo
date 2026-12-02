# FURO – Frades Unidos pro sa Rinàschida de Othieri (Godot)

Versione "vera" del gioco che prima era la web app **Resolza** (https://github.com/gembutcher93/Resolza, sul PC in `C:\Users\morbo\OneDrive\Desktop\ResolzaGta\resolza-progetto\resolza`). La web app resta online come demo. Da lì si riusano **dati, documenti e decisioni**, non il codice.

Autore: Gem (tatuatore e sviluppatore, Ozieri). Parla italiano, tono informale. Testa sul telefono: Realme GT2 Pro.

## Regole (valgono sempre)

- Godot 4 stabile (ora 4.7.2), **GDScript** (niente C#), 2D, vista dall'alto stile GTA 1.
- Il gioco deve restare identico alla web app Resolza 0.22: numeri, colori e testi si prendono da lì.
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
C:\Godot\Godot.exe --path . [--resolution 2400x1080] -- --shot=C:/Progetti/furo-godot/tools/shots/x.png [--at=30342,25262] [--ang=0] [--wait=60] [--zoom=0.6] [--joy=0,-1] [--fai=auto|guida|studio|ospedale|dialogo] [--vel=25] [--touch] [--menu] [--boot] [--intro=38] [--bench]
```
`--at` è in metri nelle coordinate della web app. Senza `--menu`/`--boot`/`--intro` salta menu e intro e parte in gioco. Alla fine stampa fps medi, fotogramma peggiore, draw call, avvio, ms di update e render e il profilo `pp`, poi chiude. `--bench` misura le prove di collisione su punti fissi. `tools/shots/` non va su git.

### Confronti con la web app

`sh tools/parita/confronta.sh <luogo> '<json per web.mjs>' '<argomenti DebugShot>'` → `docs/parita/<luogo>.png` (sinistra web a 2400×1080 con Playwright, destra Godot). `node tools/parita/prova_guida.mjs`: prova automatica di guida (joystick a destra per 5 s), deve dire OK.

## Architettura (dalla tappa G0.5: traduzione della web app funzione per funzione)

- **Scala e coordinate come la web app**: px della web app, `PXM = 10` px per metro, `U = 5`. Camera2D con lo zoom `cam_z` della formula web. Viewport 915×412 (`canvas_items`, `expand`), come il telefono in orizzontale.
- **Catena dei moduli** (autoload `G` = `scripts/g/gz_fine.gd`), ognuno estende il precedente e sovrascrive gli agganci vuoti con `super()`:
  `g0_core` (core.js: dati, griglie, collisioni, auto, IA, pedoni) → `g1_disegno` (render a blocchi, terreno, alberi) → `g2_persone` (people.js) → `g3_interni` (interior.js, studio) → `g4_negozi` (shops.js, piazza, Cantareddu) → `g5_storia` (story/life/demo.js: dialoghi, missione 1, menu, salvataggi, codici, bus) → `g6_mappa` (minimappa, mappa grande, pulsanti touch) → `g7_ospedale` (ospedale.js) → `g8_ritratti` (ritratti.js) → `g9_intro` (intro.js: sette scene, audio, schermata iniziale, sfondo del menu) → `gz_fine`.
- `scripts/Ctx.gd`: imitazione del canvas 2D del browser sopra il RenderingServer (path, gradienti, pattern, clip, testo, `lighter` su elementi figli in ordine). `scripts/Tela.gd`: canvas fuori schermo (SubViewport) e atlante di sprite.
- `scripts/Main.gd`: legge la mappa **in un thread** mentre si vede "Caricamento…", poi attach e avvio; non disegna il mondo sotto intro e menu.
- `scripts/Hud.gd` (tutto l'HUD e i pannelli, disegno immediato), `scripts/Comandi.gd` (joystick e pulsanti come la web app), `scripts/Suono.gd` (sintetizzatore: stessi inviluppi di WebAudio, bordone, suoni dell'intro), `scripts/Furo.gd` (versione, font, `USA_RIG_MANICHINO=false`).
- Il rig del Manichino della G0 è in `scripts/g0_manichino/` (spento, vedi LEGGIMI).
- `shaders/`: terreno, rilievo, chioma (buco sotto il giocatore), minimappa, tinta dell'intro.

## Dati e strumenti

- `data/data.json`, `battute.json`, `ritratti.json`, `fermate.json`: copiati tali e quali dalla web app. `data/derivati.json` da `node tools/derivati.mjs`.
- `assets/logo/furo-stemma-menu.png` e `furo-simbolo-boot.png`: già senza fondo grigio e rimpiccioliti (preparati con PIL; gli originali non vanno nell'APK).
- `tools/` ha un `.gdignore`. `docs/parita/`: i confronti affiancati.

## Esportazione Android

Preset "Android" in `export_presets.cfg`: debug, solo arm64, nome FURO, pacchetto `it.furo.othieri` (confermato da Gem), icona `assets/icon-192.png`, orientamento orizzontale a sensore. Il JSON va incluso (`include_filter`). Nel progetto è attiva la compressione texture ETC2/ASTC, che Android richiede.

Impostazioni dell'editor (Export → Android): JDK `C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot` (il JBR di Android Studio è Java 25, non usarlo), SDK `C:/Users/morbo/AppData/Local/Android/Sdk` (build-tools 35/36.1/37, platform 36), keystore di debug in `%APPDATA%/Godot/keystores/debug.keystore`.

**Niente deploy via USB**: Gem installa l'APK a mano. Si esporta solo così:
```
C:\Godot\Godot.exe --headless --path . --export-debug Android build/furo-debug.apk
```
Versione 0.5.0 (code 5). Il risultato pesa circa 34,5 MB (`data.json` 5,4 MB, il resto è soprattutto il motore).

## Prestazioni (misurate)

PC (GTX 1060), 2400×1080: 60 fps in piazza (vsync), update circa 5 ms (di cui auto 4 ms) e render circa 7 ms per fotogramma, 330–390 draw call in città, circa 30 in campagna. Intro 80 draw call, menu 24. Avvio: motore e script 2,4 s, mappa 2,8–4 s in un thread dietro la schermata iniziale. Sul GT2 Pro ancora da misurare.
