# FURO – Frades Unidos pro sa Rinàschida de Othieri (Godot)

Versione "vera" del gioco che prima era la web app **Resolza** (https://github.com/gembutcher93/Resolza, sul PC in `C:\Users\morbo\OneDrive\Desktop\ResolzaGta\resolza-progetto\resolza`). La web app resta online come demo. Da lì si riusano **dati, documenti e decisioni**, non il codice.

Autore: Gem (tatuatore e sviluppatore, Ozieri). Parla italiano, tono informale. Testa sul telefono: Realme GT2 Pro.

## Regole (valgono sempre)

- Godot 4 stabile (ora 4.7.2), **GDScript** (niente C#), 2D, vista dall'alto stile GTA 1.
- Il gioco deve restare identico alla web app Resolza 0.31 (G0.9; la tabella è `docs/pareggio-web-G09.md`): numeri, colori e testi si prendono da lì.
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
C:\Godot\Godot.exe --path . [--resolution 1920x864] -- --shot=C:/Progetti/furo-godot/tools/shots/x.png [--at=30342,25262] [--ang=0] [--wait=60] [--zoom=0.6] [--joy=0,-1] [--fai=auto|guida|studio|ospedale|dialogo|creatore] [--vel=25] [--touch] [--menu] [--boot] [--tocca] [--intro=38] [--bench] [--pannello] [--scrivi=Gem] [--ruota=45] [--impost] [--solo3d] [--citta3d=1|2] [--incl=14] [--fov=30] [--seq=8]
```
`--at` è in metri nelle coordinate della web app. **Verticale**: `--resolution 450x1000` (lo schermo del PC è alto 1040). Senza `--menu`/`--boot`/`--intro` salta menu e intro e parte in gioco. **Risoluzione**: lo schermo del PC è più stretto di 2400, quindi `--resolution 2400x1080` dà una finestra più piccola e una vista 915×504 invece di 915×412; per le foto usare `1920x864` (stesse proporzioni del telefono; DebugShot avvisa se non sono giuste).
Alla fine stampa fps medi, fotogramma peggiore, draw call, avvio, ms di update e render **a regime** (azzerati dopo il primo terzo), fotogrammi oltre 25 ms, GPU, il profilo `pp` (auto, coll, pedoni, spawn, `r_*` = sezioni di render(), `hud`) e lo stato (schermata iniziale, intro, menu); poi chiude. Ogni fotogramma con più di 15 ms di lavoro stampa `PICCO` con le sezioni che hanno pesato.
`--fai=pausa|mappa|codici|fine|zaino|negozio|parole|crediti`: apre quel pannello. `--missione=furgone|consegnas|magasinu|imbriagos|consolle`: avvia quella secondaria saltando i dialoghi e stampa `MISSIONE` (obiettivo) ogni 60 fotogrammi. `--senza-contorno`: personaggi 3D senza contorno (prove in verticale). `--ruota=N`: al fotogramma N la finestra si gira come il telefono e stampa `RUOTA` (pausa, scrittura, testo). `--impost`: Impostazioni aperte. `--solo3d`: sfondo del menu senza pulsanti. `--citta3d=1` (giorno) o `=2` (tramonto): città 3D accesa senza salvarlo; `--incl`/`--fov` per provare la camera; `--seq=N` salva un fotogramma ogni N accanto a `--shot` (sequenze del parallasse). DebugShot stampa anche i triangoli. `--bench`: prove di collisione su punti fissi. `--pannello`: pannello di debug acceso. `--fai=creatore --scrivi=Gem`: tocca il campo del nome, scrive e preme Invio (prova della tastiera). `--boot --tocca`: tocca "Tocca per iniziare" prima che la mappa sia pronta. G0.11: `--fumo=S` (fumo di S secondi), `--seq0` (sequenza dal primo fotogramma), `--qualita=0|1|2` (Qualità 3D), `--seme=N` con `--fai=creatore` (personaggio a caso ma sempre lo stesso), `--giro=rad` (anteprima 3D girata), `--inizia` (preme Inizia), `--vicino=GEM|LUCA|VICKY|ALDO` (giocatore accanto a quel personaggio dello studio). Con DebugShot il gioco **non scrive** `user://furo.json` (i salvataggi veri restano intatti). `tools/shots/` non va su git.

### Confronti con la web app

`sh tools/parita/confronta.sh <luogo> '<json per web.mjs>' '<argomenti DebugShot>'` → `docs/parita/<luogo>.png` (sinistra web a 2400×1080 con Playwright, destra Godot a 1920×864). `sh tools/parita/tutti.sh [luogo]` li rifà tutti (o uno); con `VERT=1` davanti, in verticale (`<luogo>-verticale.png`, web 1080×2400, Godot 450×1000). `node tools/parita/prova_guida.mjs`: prova automatica di guida (joystick a destra per 5 s), deve dire OK (anche con `VERT=1`). Ogni tanto la prima prova dopo tanti avvii dice DIVERSO per un fotogramma lento: si rifà.

## Architettura (dalla tappa G0.5: traduzione della web app funzione per funzione)

- **Scala e coordinate come la web app**: px della web app, `PXM = 10` px per metro, `U = 5`. Camera2D con lo zoom `cam_z` della formula web.
- **Verticale e orizzontale (G0.7)**: viewport base **412×412** con `canvas_items` + `expand`: il lato corto vale sempre 412 px CSS, quindi 915×412 in orizzontale e 412×915 in verticale, come la web app sul telefono. Tutto l'HUD è già scritto rispetto a W/H come la web app, quindi si adatta da solo. Orientamento `sensor` nel progetto; Impostazioni → Schermo (Automatico/Verticale/Orizzontale, `furo_schermo`) con `screen_set_orientation` (solo dove c'è `FEATURE_ORIENTATION`). In verticale l'anticipo della camera in auto è più lungo sull'asse lungo (`ly`); in orizzontale identico alla web app.
- **Catena dei moduli** (autoload `G` = `scripts/g/gz_fine.gd`), ognuno estende il precedente e sovrascrive gli agganci vuoti con `super()`:
  `g0_core` (core.js: dati, griglie, collisioni, auto, IA, pedoni) → `g1_disegno` (render a blocchi, terreno, alberi) → `g2_persone` (people.js) → `g3_interni` (interior.js, studio) → `g4_negozi` (shops.js, piazza, Cantareddu) → `g5_storia` (story/life/demo.js: dialoghi, missione 1, menu, salvataggi, codici, bus) → `g6_mappa` (minimappa, mappa grande, pulsanti touch) → `g7_ospedale` (ospedale.js) → `g8_ritratti` (ritratti.js) → `g9_intro` (intro.js: sette scene, audio, schermata iniziale, sfondo del menu) → (G0.9, pareggio con il web 0.23–0.31) `ga_ospstrade` (strade dell'ospedale) → `gb_notte` (alcol, fumo, spacciatori inventati, Hangar) → `gc_oschiri` (Oschiri, Vicky, Luciennn) → `gd_aerei` (Chilivani) → `ge_cantaro` → `gf_interni` (interni dal contorno vero) → `gg_stazione` → `gh_cantareddu` → `gi_carlo` → `gj_correzioni` → `gk_codici` (codici dal vero) → `gl_audio` (canali, radio, musica, ambiente, voci) → (G0.11, web 0.32) `gm_sansebastiano` (pullman e pensilina; il parco nuovo del Cantaro è in `ge_cantaro`, le altezze in `gi_carlo`) → `gz_fine`.
- Dati del web: `node tools/sincronizza_web.mjs` (copia i JSON dalla web app, ora 0.33), poi `node tools/derivati.mjs`. Controllo veloce degli script: `sh tools/controlla.sh [res://…]` (niente output = tutto a posto).
- Musica: `scripts/Musica.gd` rende gli 8 stili di audio.js in `assets/musica/*.wav` (`Godot --headless --path . --script res://scripts/Musica.gd`, 27 s); il resto (effetti, bordone, ambiente un campione su 4) è sintetizzato in `scripts/Suono.gd`.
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
- **Pannello di debug**: 5 tocchi veloci (entro 1,5 s) sulla versione in basso a sinistra durante la partita: fps, fotogramma medio e peggiore degli ultimi 2 s, logica/mondo/HUD, GPU, draw call e triangoli, auto e pedoni, renderer.
- **Quote vere (G0.7)**: `tools/quote.py` legge TINITALY 1.1 dell'INGV (DEM a 10 m, CC BY 4.0; riquadri w44545 w44550 w45045 w45050, UTM 32N, scaricati da https://tinitaly.pi.ingv.it/Download_Area1_1.html, non sono nel repo) e scrive `data/quote.bin` (gzip, griglia a 40 m, decimetri) e `data/ombre.rilievo` (PNG grigio+alfa a 20 m, luce da nord-ovest). Quota 48,8–1087,2 m nell'area; piazza Garibaldi 359 m, Cattedrale 390 m. `G.quota(x, y)` e `G.pendenza(x, y)` leggono la griglia; **guida e pedoni in salita usano ancora `h_at` (HG finto della web app)** per restare identici a Resolza; l'HUD mostra la quota vera. L'ombreggiatura è un rettangolo per blocco a `Z_RILIEVO` (cotta nei blocchi, `_ombre_blocco`, `clip_uv` spento: niente giunture); intensità `Furo.OMBRE_INTENSITA`, minimappa `Furo.OMBRE_MAPPA`; interruttore in Impostazioni (`furo_ombre`, solo la vista di gioco). Crediti nelle Impostazioni (`Hud.FONTI`).
- **Menu in 3D (G0.7)**: `scripts/Menu3D.gd`, creato in `avvio()`. Nel thread: terreno da `quota()` (griglia 40 m entro 3 km, 160 m entro 8 km, 640 m oltre: 66k vertici) ed edifici entro 2,3 km (2–4 piani da hash, chiese più alte, tetti a padiglione se rettangolari; OSM non ha le altezze). Poi un SubViewport a 0,6 della risoluzione che `menu_bg` mette a tutto schermo (si aggiorna solo mentre il menu lo usa); finché non è pronto resta lo sfondo dipinto. Texture: la mappa piccola copiata a metà risoluzione con mipmap fatte in un thread. Volo di 160 s, foschia esponenziale, ciclo di 3 toni in 90 s. GPU 1,7 ms sul PC.
- **Città 3D di prova (G0.8)**: `scripts/Citta3D.gd`, creato in `avvio()`, acceso da Impostazioni → Grafica → "Città 3D (prova)" (`furo_citta3d`: no / di giorno / al tramonto). Il gioco 2D non cambia: logica, collisioni e dati sono gli stessi.
  - Suolo: un SubViewport (`vista`) che condivide il `world_2d` del gioco disegna solo suolo e persone (gli strati `Z_SOLO_2D` — ombre e tetti degli edifici, tettoie, alberi, rilievo, etichette — sono spenti) nel riquadro `G.vista3d` che la camera 3D vede; lo shader `c3d_suolo` lo appoggia sulla griglia a 5 m delle quote vere. Lo schermo principale non disegna il mondo 2D (`canvas_cull_mask`, `Mondo.visibility_layer = 2`). Le auto 2D non si disegnano (sono in 3D).
  - Blocchi da 250 m come il 2D, calcolati in un thread (`_calcola_blocco`) e messi in scena uno per fotogramma, al massimo 16: terreno, muri (`c3d_facciata`: zoccolo, finestre con persiane verdi/marroni/rosse, balconi, portoni, vetrine, cornicione, intonaco che cambia ogni 2–4 campate), tetti (`c3d_tetto`: coppi; due falde o padiglione sui rettangoli stretti, falde lungo il contorno sugli altri), terrazze sui palazzi moderni, oggetti in MultiMesh (alberi da `alberi_cella`, cespugli, lampioni, panchine, tavolini delle tettoie, cassonetti). Portici: case, soletta e pilastri con materiali loro, diradati quando ci passi sotto (come il 2D). Statua di Garibaldi e panchine (`PANCHINE`) della piazza.
  - Altezze stimate (OSM a Ozieri non le ha): centro storico (450 m dalla piazza) 2–4 piani (+1 sopra 500 m²), fuori 1–3, palazzi grandi 4–6 con terrazza; chiese più alte.
  - Camera prospettica: stessa scala del 2D sul bersaglio (lato corto = stessi metri, quindi segue `cam_z`), inclinata `Furo.C3D_INCL` (14°) verso sud, campo visivo `Furo.C3D_FOV` (30°) sul lato corto. Luce da nord-ovest con ombre, ambiente caldo, nebbia in lontananza, vignetta; al tramonto sole basso arancione, finestre e lampioni accesi. Quello che sta tra camera e giocatore si dirada a puntini (`scarta` in `c3d_comune.gdshaderinc`).
  - Personaggi 3D (G0.10, vedi `docs/personaggi-3d.md`): corpi Regular uomo/donna dei Universal Base Characters di Quaternius (CC0, `docs/licenze.md`), animazioni UAL1+UAL2. Vestiti, cappelli, occhiali ricavati dal corpo in Blender da `tools/genera_vestiti.py` (legge `scaricati/estratti/`), stampa e tatuaggi sulla mappa UV del corpo da `tools/texture_personaggi.py` (mappe per disegnare in `docs/modelli-uv/`). Pezzi e animazioni in `scripts/Personaggio3D.gd`, ricette in `data/personaggi.json`. Il giocatore è il personaggio creato (G0.11: `P3D.da_creatore(look)`; GemButcher è un personaggio fisso alla sua postazione dello studio), i 12 passanti più vicini sono in 3D (gli altri restano 2D sul suolo; quelli in 3D non si disegnano in 2D, `G.nascosti_3d`), scala 1,8, oltre 28 m `lontano()` (niente contorno, 10 Hz, LOD basso). Impostazioni → "Contorno fumetto" (`furo_contorno`). Vetrina: `scripts/Vetrina3D.gd` (`--vetrina=fronte|nudo|pezzi|passanti|anim --foto=… [--cam=…]`). Tutte le altre persone del mondo (personaggi fissi, nemici, chi dà le commissioni…) con la città 3D accesa non si disegnano: `draw_person` le mette in `G.persone_3d` e `Citta3D._fissi` le fa in 3D, con la ricetta col nome se l'aspetto 2D è in `FISSI` (Rai, Manunta, Alessia, Luca, Vicky, Aldo, Luciennn, Carlo, Bachisia, Gavinu), altrimenti `da_look`; elenco in `docs/personaggi-elenco.md`, scheda con `--vetrina=fissi`. Il manichino della G0.8 c'è solo dal pannello di debug (spento), insieme a "GemButcher a caso/vero" e al conteggio dei personaggi 3D. `scaricati/` ha un `.gdignore` (dentro ci sono .blend che Godot proverebbe a importare).
  - Interni 3D (G0.10 parte 5): con la città 3D accesa anche dentro gli edifici è 3D (non nel garage). `Citta3D._stanza` costruisce solo l'interno dove sei, sotto la città (`Y_INT`, coordinate `_pp`): pavimento = disegno 2D dell'interno (stesso `vista`), muri alti 2,9 m con battiscopa sui muri del 2D e sul contorno vero (`I.poly`) o sul rettangolo, intonaco `I.pareti` o uno per stanza, muro in basso (porta, verso la camera) a puntini (`M.sud`), mobili alzati per tipo (`MOBILI`: fianchi a colori, piano col disegno 2D), banco curvo della reception, tavoli tondi, sedie; niente soffitto. Luce calda (bianca all'ospedale), tetto dell'ospedale con la luce di fuori e l'elicottero. Le persone dell'interno passano da `draw_person` su `xi2` e diventano 3D come fuori; i nomi dei mobili si scrivono solo in 2D. Prove: `--poi=Nome` (entra in quel locale), `--fai=entra` (porta più vicina), `--fai=ospedale --piano=0..4` (4 = tetto), `--entra_dopo=S` (secondi prima di entrare con `--poi`). Vetrina: `--vetrina=fissi [--pose=1]`.
  - Città 3D con l'ospedale (tetto piatto, eliporto), elicotteri e aerei di Chilivani. Auto 3D generate per modello e colore, appoggiate alla pendenza.
  - Kit di Quaternius (G0.10 parte 6): catalogo di 556 pezzi in `data/catalogo_pezzi.json` e `docs/catalogo/` (tavole per kit, rosso = stona, viola = stile vecchio, `confronto-stile-vecchio.png`), fatto da `tools/catalogo_pezzi.py` (Blender) e `tools/catalogo_tavole.py`. Alberi e cespuglio dello Stylized Nature provati e scartati (ridotti si rompono le foglie, interi la GPU va da 2 a 5–8 ms); lampioni, panchine, cassonetti, pozzi e fontane non ci sono nelle versioni Standard: restano i modelli generati. Gli abiti Fantasy calzano sui Regular (`--vetrina=fantasy`, vedi `docs/personaggi-3d.md`).
  - Prove della G0.10 in `docs/prova10/` (foto e GIF), della G0.11 in `docs/prova11/`.
  - G0.11:
    - camera: con la città 3D il personaggio sta sempre al centro (niente anticipo, pendenza o ritardo; anche negli interni);
    - fumo e alcol in 3D: colori, tinta (tabella 3D di colori) e sfocatura dall'`Environment` della città (`Citta3D._effetti`), non leggendo lo schermo;
    - vestiti: la pelle coperta si calcola in Blender con raggi dal corpo ai vestiti (`pelle()` in `genera_vestiti.py`); un personaggio = **una mesh con un materiale** (`Personaggio3D._unisci`, livelli di dettaglio in un thread, mesh leggera sotto 1.500 triangoli per i lontani); corpi preparati durante il menu (`prepara_tutto`). Tavola: `sh tools/tavola_vestiti.sh` → `docs/prova11/vestiti-pose.png`;
    - creazione del personaggio: con la città 3D anteprima 3D girevole (`scripts/Anteprima3D.gd`), altezza, corporatura (`scripts/Forma3D.gd`, ossa scalate dopo l'animazione), cappello, scarpe, tatuaggi provvisori (`assets/personaggi/tatuaggi_<tipo>_<corpo>.png` da `texture_personaggi.py`); la ricetta 3D va nel salvataggio (`ricetta`);
    - altezze vere dei fissi dal campo `altezza` dei ritratti (`P3D.altezza_vera`), tavola `--vetrina=altezze`;
    - Qualità 3D (Impostazioni → Grafica, `furo_qualita3d`, media predefinita): `Citta3D.QUALITA`. FXAA sul Mobile costa troppo: niente;
    - Cantaro (siepi, gradoni, palco, giochi, ombrelloni) e San Sebastiano (pullman, pensilina) in `Citta3D._cantaro` e `_sseb`;
    - fumetti, nomi e "!" sopra la testa con la camera 3D: `G.testo3d()` → `Hud._scritte3d()`.
  - Modelli veri: `assets/modelli/` (vedi il LEGGIMI), tabella `data/modelli3d.json` (file, scala), `tools/alleggerisci_modelli.py` per Blender 5.2 in automatico. Se il file manca resta il modello generato.
  - Confronti: `sh tools/prova3d.sh` → `docs/prova3d/` (2D, 3D giorno, 3D tramonto, nei due orientamenti); lì anche `cammina.gif`, `guida.gif`, le prove della camera.
  - Misure sul PC (GTX 1060), piazza Garibaldi: 60 fps, update 3,1 + render 4–6,6 ms come il 2D, città 3D 0,2 ms, GPU 2,0 ms (2D 0,8), 138 draw call (2D 282), 240 mila triangoli con le ombre; in auto GPU 1,6 ms, 150 mila triangoli.
- `scripts/Hud.gd` (tutto l'HUD e i pannelli, disegno immediato), `scripts/Comandi.gd` (joystick e pulsanti come la web app), `scripts/Suono.gd` (sintetizzatore: stessi inviluppi di WebAudio, bordone, suoni dell'intro), `scripts/Furo.gd` (versione, font, `USA_RIG_MANICHINO=false`).
- Il rig del Manichino della G0 è in `scripts/g0_manichino/` (spento, vedi LEGGIMI).
- `shaders/`: `c3d_*` della città 3D; terreno, rilievo, chioma (buco sotto il giocatore), minimappa, tinta dell'intro.

## Dati e strumenti

- `data/data.json`, `battute.json`, `ritratti.json`, `fermate.json`: copiati tali e quali dalla web app. `data/derivati.json` da `node tools/derivati.mjs`.
- `assets/logo/furo-stemma-menu.png` e `furo-simbolo-boot.png`: già senza fondo grigio e rimpiccioliti (preparati con PIL; gli originali non vanno nell'APK).
- `tools/` ha un `.gdignore`. `docs/parita/`: i confronti affiancati.

## Esportazione Android

Preset "Android" (renderer Mobile, quello scelto) e "Android Compatibility" (stesso APK con `--rendering-method gl_compatibility`, per confrontare sul telefono) in `export_presets.cfg`: debug, solo arm64, nome FURO, pacchetto `it.furo.othieri` (confermato da Gem), icona `assets/icon-192.png`, orientamento a sensore (verticale e orizzontale; la scelta in Impostazioni). Il JSON va incluso (`include_filter`). Nel progetto è attiva la compressione texture ETC2/ASTC, che Android richiede.

Impostazioni dell'editor (Export → Android): JDK `C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot` (il JBR di Android Studio è Java 25, non usarlo), SDK `C:/Users/morbo/AppData/Local/Android/Sdk` (build-tools 35/36.1/37, platform 36), keystore di debug in `%APPDATA%/Godot/keystores/debug.keystore`.

**Niente deploy via USB**: Gem installa l'APK a mano. Si esporta solo così:
```
C:\Godot\Godot.exe --headless --path . --export-debug Android build/furo-debug.apk
C:\Godot\Godot.exe --headless --path . --export-debug "Android Compatibility" build/furo-debug-compat.apk
```
Versione 0.11.0 (code 11). `include_filter` comprende `data/quote.bin` e `data/ombre.rilievo` (non sono risorse importate). L'APK pesa circa 52 MB con la G0.11 (42 nella G0.10; musica 2,5 MB, personaggi e tatuaggi di più, `data.json` 5,4 MB, quote 1,9, ombre 2,9, il resto è soprattutto il motore).

## Prestazioni (misurate)

PC (GTX 1060), a regime, dopo la G0.6 (prima, 0.5.0):
- a piedi vicino allo studio: update 3,1 ms + mondo 4,0 + HUD 2,0 = 9 ms (prima 7,4 + 3,9 + 3,9 = 15 ms); fotogramma peggiore 18 ms (prima 58 ms, e 100–200 ms quando si costruivano i blocchi);
- in auto: 3,7 + 4,3 + 2,0 = 10 ms (prima 14,5); piazza Garibaldi: 3,3 + 5,0 + 2,0 ms;
- GPU 0,5 ms; 300–350 draw call in città. Compatibility sul PC: CPU del motore 2,7 ms invece di 0,6, GPU 1,0 invece di 0,5, minimappa più chiara.
- avvio: "Tocca per iniziare" a 3,3 s (prima 8,5 s); mappa pronta a circa 8,5 s, dietro intro e menu.
Sul GT2 Pro: da misurare col pannello di debug.
