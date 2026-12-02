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
C:\Godot\Godot.exe --path . [--resolution 1920x864] -- --shot=C:/Progetti/furo-godot/tools/shots/x.png [--at=30342,25262] [--ang=0] [--wait=60] [--zoom=0.6] [--joy=0,-1] [--fai=auto|guida|studio|ospedale|dialogo|creatore] [--vel=25] [--touch] [--menu] [--boot] [--tocca] [--intro=38] [--bench] [--pannello] [--scrivi=Gem]
```
`--at` è in metri nelle coordinate della web app. Senza `--menu`/`--boot`/`--intro` salta menu e intro e parte in gioco. **Risoluzione**: lo schermo del PC è più stretto di 2400, quindi `--resolution 2400x1080` dà una finestra più piccola e una vista 915×504 invece di 915×412; per le foto usare `1920x864` (stesse proporzioni del telefono; DebugShot avvisa se non sono giuste).
Alla fine stampa fps medi, fotogramma peggiore, draw call, avvio, ms di update e render **a regime** (azzerati dopo il primo terzo), fotogrammi oltre 25 ms, GPU, il profilo `pp` (auto, coll, pedoni, spawn, `r_*` = sezioni di render(), `hud`) e lo stato (schermata iniziale, intro, menu); poi chiude. Ogni fotogramma con più di 15 ms di lavoro stampa `PICCO` con le sezioni che hanno pesato.
`--bench`: prove di collisione su punti fissi. `--pannello`: pannello di debug acceso. `--fai=creatore --scrivi=Gem`: tocca il campo del nome, scrive e preme Invio (prova della tastiera). `--boot --tocca`: tocca "Tocca per iniziare" prima che la mappa sia pronta. `tools/shots/` non va su git.

### Confronti con la web app

`sh tools/parita/confronta.sh <luogo> '<json per web.mjs>' '<argomenti DebugShot>'` → `docs/parita/<luogo>.png` (sinistra web a 2400×1080 con Playwright, destra Godot a 1920×864). `sh tools/parita/tutti.sh [luogo]` li rifà tutti (o uno). `node tools/parita/prova_guida.mjs`: prova automatica di guida (joystick a destra per 5 s), deve dire OK.

## Architettura (dalla tappa G0.5: traduzione della web app funzione per funzione)

- **Scala e coordinate come la web app**: px della web app, `PXM = 10` px per metro, `U = 5`. Camera2D con lo zoom `cam_z` della formula web. Viewport 915×412 (`canvas_items`, `expand`), come il telefono in orizzontale.
- **Catena dei moduli** (autoload `G` = `scripts/g/gz_fine.gd`), ognuno estende il precedente e sovrascrive gli agganci vuoti con `super()`:
  `g0_core` (core.js: dati, griglie, collisioni, auto, IA, pedoni) → `g1_disegno` (render a blocchi, terreno, alberi) → `g2_persone` (people.js) → `g3_interni` (interior.js, studio) → `g4_negozi` (shops.js, piazza, Cantareddu) → `g5_storia` (story/life/demo.js: dialoghi, missione 1, menu, salvataggi, codici, bus) → `g6_mappa` (minimappa, mappa grande, pulsanti touch) → `g7_ospedale` (ospedale.js) → `g8_ritratti` (ritratti.js) → `g9_intro` (intro.js: sette scene, audio, schermata iniziale, sfondo del menu) → `gz_fine`.
- `scripts/Ctx.gd`: imitazione del canvas 2D del browser sopra il RenderingServer (path, gradienti, pattern, clip, testo, `lighter` su elementi figli in ordine). `scripts/Tela.gd`: canvas fuori schermo (SubViewport) e atlante di sprite.
- `scripts/Main.gd`: prima della mappa solo `G.prima_della_mappa()` (salvataggi, audio, scene dell'intro): "Tocca per iniziare" compare subito e intro e menu girano mentre la mappa si legge **in un thread**; "Nuova partita" aspetta con "Caricamento della mappa…". Poi attach e `avvio()` (che rimette il giocatore dov'era: schermata, intro o menu). Non disegna il mondo sotto intro e menu; lì prepara i blocchi della partenza (`prepara_partenza`) e la mappa piccola a pezzi da 4 ms.
- **Fluidità (G0.6)**, sempre con lo stesso risultato a schermo:
  - blocchi statici da 250 m: ogni blocco è una lista di lavori piccoli (`lavori_blocco`); quelli in vista subito, gli altri 3 ms a fotogramma (`_avanza_cantiere`);
  - aree dipinte (piazze, giardini, parcheggi…) e sprite delle persone si calcolano **nei thread** con `Ctx.registra = true` (triangoli tenuti e mandati al RenderingServer dal thread principale con `riproduci()`; le texture delle sfumature si creano lì, nei thread venivano bianche);
  - decorazioni con `fisso = true` e portici disegnati una volta (`_fisso`, strato `Z_PAV`); la trasparenza dei portici è il modulate dell'elemento;
  - HUD di gioco a 30 Hz, alternato alla minimappa (elemento suo); menu e intro a 60;
  - auto del traffico fuori vista (+25 m): fisica semplificata con una prova al centro (permesso di Gem); vicino al giocatore è quella della web app;
  - `Ctx`: ritaglio saltato quando la forma sta dentro (rettangolo interno o griglia di celle), registro degli elementi creati (`Ctx.nuovo_item`/`libera`, liberati all'uscita), mutex sulle cache;
  - `max_fps = 60` (niente salti tra 60 e 120 Hz sul GT2 Pro).
- **Tastiera**: il campo del nome (unico campo di testo) non va mai nascosto a ogni fotogramma (nascondere un Control gli toglie il fuoco e Android chiude la tastiera); l'HUD lascia passare il tocco sul campo; Invio conferma; Indietro chiude la tastiera (`quit_on_go_back` spento: Indietro apre la pausa, non esce); joystick e tasti fermi mentre si scrive (`Hud.scrive()`).
- **Pannello di debug**: 5 tocchi veloci (entro 1,5 s) sulla versione in basso a sinistra durante la partita: fps, fotogramma medio e peggiore degli ultimi 2 s, logica/mondo/HUD, GPU, draw call, auto e pedoni, renderer.
- `scripts/Hud.gd` (tutto l'HUD e i pannelli, disegno immediato), `scripts/Comandi.gd` (joystick e pulsanti come la web app), `scripts/Suono.gd` (sintetizzatore: stessi inviluppi di WebAudio, bordone, suoni dell'intro), `scripts/Furo.gd` (versione, font, `USA_RIG_MANICHINO=false`).
- Il rig del Manichino della G0 è in `scripts/g0_manichino/` (spento, vedi LEGGIMI).
- `shaders/`: terreno, rilievo, chioma (buco sotto il giocatore), minimappa, tinta dell'intro.

## Dati e strumenti

- `data/data.json`, `battute.json`, `ritratti.json`, `fermate.json`: copiati tali e quali dalla web app. `data/derivati.json` da `node tools/derivati.mjs`.
- `assets/logo/furo-stemma-menu.png` e `furo-simbolo-boot.png`: già senza fondo grigio e rimpiccioliti (preparati con PIL; gli originali non vanno nell'APK).
- `tools/` ha un `.gdignore`. `docs/parita/`: i confronti affiancati.

## Esportazione Android

Preset "Android" (renderer Mobile, quello scelto) e "Android Compatibility" (stesso APK con `--rendering-method gl_compatibility`, per confrontare sul telefono) in `export_presets.cfg`: debug, solo arm64, nome FURO, pacchetto `it.furo.othieri` (confermato da Gem), icona `assets/icon-192.png`, orientamento orizzontale a sensore. Il JSON va incluso (`include_filter`). Nel progetto è attiva la compressione texture ETC2/ASTC, che Android richiede.

Impostazioni dell'editor (Export → Android): JDK `C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot` (il JBR di Android Studio è Java 25, non usarlo), SDK `C:/Users/morbo/AppData/Local/Android/Sdk` (build-tools 35/36.1/37, platform 36), keystore di debug in `%APPDATA%/Godot/keystores/debug.keystore`.

**Niente deploy via USB**: Gem installa l'APK a mano. Si esporta solo così:
```
C:\Godot\Godot.exe --headless --path . --export-debug Android build/furo-debug.apk
C:\Godot\Godot.exe --headless --path . --export-debug "Android Compatibility" build/furo-debug-compat.apk
```
Versione 0.6.0 (code 6). Il risultato pesa circa 34,6 MB (`data.json` 5,4 MB, il resto è soprattutto il motore).

## Prestazioni (misurate)

PC (GTX 1060), a regime, dopo la G0.6 (prima, 0.5.0):
- a piedi vicino allo studio: update 3,1 ms + mondo 4,0 + HUD 2,0 = 9 ms (prima 7,4 + 3,9 + 3,9 = 15 ms); fotogramma peggiore 18 ms (prima 58 ms, e 100–200 ms quando si costruivano i blocchi);
- in auto: 3,7 + 4,3 + 2,0 = 10 ms (prima 14,5); piazza Garibaldi: 3,3 + 5,0 + 2,0 ms;
- GPU 0,5 ms; 300–350 draw call in città. Compatibility sul PC: CPU del motore 2,7 ms invece di 0,6, GPU 1,0 invece di 0,5, minimappa più chiara.
- avvio: "Tocca per iniziare" a 3,3 s (prima 8,5 s); mappa pronta a circa 8,5 s, dietro intro e menu.
Sul GT2 Pro: da misurare col pannello di debug.
