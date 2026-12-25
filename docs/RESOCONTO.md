# FURO – resoconto per stare al passo (25 dicembre 2026)

Questo documento serve per passare il contesto a un'altra chat. Lo scrive Claude Code, che lavora sul PC di Gem dentro il progetto.

## Il progetto in breve

- **FURO – Frades Unidos pro sa Rinàschida de Othieri**: gioco in stile GTA 1 (vista dall'alto) ambientato a **Ozieri (Othieri)**, in Sardegna.
- **Autore**: Gem, tatuatore e sviluppatore di Ozieri. Parla italiano, tono informale. Prova il gioco sul telefono (Realme GT2 Pro) installando l'APK a mano.
- **Due versioni del gioco**:
  - **Resolza**: la web app (JavaScript, canvas 2D), online su Cloudflare Pages. Sul PC sta in `C:\Users\morbo\OneDrive\Desktop\ResolzaGta\resolza-progetto\resolza`. È la demo ed è il riferimento: ora alla 0.33.
  - **FURO Godot**: la versione "vera", in `C:\Progetti\furo-godot`. Godot 4.7.2, GDScript, renderer Mobile, esportata per Android.
- **Città**: viene da OpenStreetMap (`data.json` della web app). Le quote vere vengono dal DEM TINITALY dell'INGV (10 m).
- **Città 3D**: oltre al 2D identico al web c'è una città in 3D, attivabile dalle Impostazioni. Edifici, tetti, portici, alberi, auto, interni e personaggi 3D (corpi Quaternius CC0, vestiti generati in Blender).

## Regole fisse

- **2D identico al web.** Senza la città 3D il gioco resta identico a Resolza: numeri, colori e testi si prendono dal web. Le novità del 2D sono opzioni, spente di base.
- **Personaggi e attività reali.**
  - Cattivi, scagnozzi e spacciatori sono inventati.
  - Le attività reali di Ozieri compaiono solo in modo neutro o positivo.
  - Luca, Vittoria (Vicky) e Aldo solo in positivo, e Aldo mai con un cognome.
  - Trotters e Testarossa non si mettono finché Gem non lo dice.
- **Risse** (decisione di Gem, si fanno nella G0.14): partono in ogni posto affollato, locali veri e inventati, in strada e agli eventi. I testi non danno mai la colpa al locale.
- **Niente ricalco di Google Maps.**
- **Commit e push.** Commit piccoli, in italiano, e `git pull` prima del push. La web app è in pausa: niente push sul repo di Resolza finché Gem non lo dice.
- **Verifiche.** Dopo ogni passo si avvia il gioco e si guardano gli screenshot automatici (DebugShot) prima di dire che una cosa funziona.
- **Codici segreti.** I codici veri sono solo sul PC di Gem: mai su git, mai stampati.

## Come è fatto il codice Godot

- **Catena di moduli.** L'autoload `G` è una catena di script: ognuno estende il precedente e traduce un file della web app.
  - Prima i moduli della web app, in ordine: core, disegno, persone, interni, negozi, storia, mappa, ospedale, ritratti, intro.
  - Poi quelli del pareggio con le versioni web 0.23–0.32: notte, Oschiri, aerei, Cantaro, stazione, codici, audio, San Sebastiano…
  - Infine `gn_editor` (G0.12), `go_scale` (G0.13: scale e tasto V) e `gz_fine`.
- **File principali**:
  - `Hud.gd`: tutto l'HUD e i pannelli, disegnati a mano;
  - `Comandi.gd`: joystick e pulsanti touch;
  - `Ctx.gd`: imitazione del canvas del browser;
  - `Citta3D.gd`: la città 3D;
  - `Personaggio3D.gd`: i personaggi 3D;
  - `Editor.gd`: l'editor della mappa dentro il gioco;
  - `DebugShot.gd`: screenshot e prove automatiche da riga di comando.
- **Documentazione**: `CLAUDE.md` nella cartella del progetto è il riferimento completo (comandi, architettura, prestazioni misurate).

## Versioni fatte

- **G0.5–G0.9**: traduzione della web app funzione per funzione e pareggio con Resolza 0.31.
- **G0.10–G0.11**: personaggi 3D, interni 3D, creazione del personaggio con anteprima 3D, Qualità 3D, Cantaro e San Sebastiano.
- **G0.12**: 0.12.0, APK di circa 59 MB.
  - Editor della mappa nel gioco: 8 strumenti, annulla, collisioni a colori, "Applica" e "Prova qui", pacchetto da mandare.
  - Lo strumento `porta_al_web.mjs` porta le correzioni anche nella web app.
  - Prova prestazioni di 60 s: sul PC da 38 a 60 fps secondo il posto.

## G0.13 (finita: 0.13.0)

Il piano a 14 parti è stato rivisto da Gem (`furo-0.13-prompt/PROMPT.md`, sul PC): web in pausa, niente rilievi nel 2D, cellulare e risse rimandati alla G0.14. Le parti fatte, in ordine (foto in `docs/prova13/`):

| # | Parte | Cosa |
|---|---|---|
| 1 | **Tetti** | falde lungo il contorno sistemate (`tetti.patch` di Gem in `_tetto_contorno`) |
| 2 | **Camera** | morbida in salita (zona morta 0,4 m), tre viste 3D "Dall'alto" 14°, "Media" 30°, "Inclinata" 45° (pulsante, tasto V, Impostazioni), suolo che copre la vista, palazzo fra camera e giocatore trasparente (`_dirada`) |
| 3 | **Scalinate** | tagliate dove passano le auto (`go_scale.gd`, `docs/scale-da-sistemare.md`), niente denti scuri ai bordi |
| 4 | **APK prova 2** | dato a Gem a metà lavoro |
| 5 | **Personaggi** | contorno diviso per la scala del modello (niente palle nere nelle mani), niente contorno sui capelli (niente "doppia parrucca"), canotta rifatta, clienti e pazienti sdraiati bene sul lettino, water e lavandino 3D nel bagno dello studio |
| 6 | **Icona del coltello** | il pulsante dell'arma disegna leppa e resolza come la ruota; nomi della ruota leggibili nello stile Cartolina |
| 7 | **Scritte negli interni 3D** | nomi dei mobili sopra i mobili (HUD), OBIETTIVO rimpicciolito con la freccina |
| 8 | **Erba e terreno 3D** | grana dipinta per erba, terra, asfalto e pietra (`assets/terreno/`, fatte da noi), ciuffi d'erba 3D vicino al giocatore (qualità media e alta) |
| 9 | **Sfondo del menu** | tramonto, alberi in MultiMesh, Cattedrale col campanile, paese nitido, tre inquadrature (`Menu3D.INQ`, scelta la 1) |
| 10 | **Chiusura** | versione 0.13.0, due APK, documenti |

## 0.13.1 (ritocchi dopo la prova di Gem)

Prompt "camera alle spalle, scorrimento dei menu e ritocchi". Foto in `docs/prova131/`.

| # | Parte | Cosa |
|---|---|---|
| 1 | **Scorrimento dei menu** | si trascina la scheda anche partendo da un pulsante (scatta solo se ci si muove meno di 8 px); cursori e anteprima 3D girano subito; pulsante illuminato quando lo premi; inerzia uguale a 30 e 60 fps; un tocco la ferma. Prova `--prova-scorri` |
| 2 | **Camera alle spalle** | nelle viste Media e Inclinata la camera gira dietro al giocatore (a piedi 110°/s, in auto 150°/s, zona morta 12°, niente trottola col joystick di lato, niente giro in retromarcia o quando vieni verso la camera); Dall'alto resta col nord in alto. Impostazioni → "Camera alle spalle" (`furo_spalle`, sì di base). Joystick girato con la camera, nomi dei negozi dritti sopra la porta (nascosti dietro i palazzi), minimappa col nord in alto |
| 3 | **Palazzi trasparenti** | il palazzo si dirada solo entro 8–11 m dalla linea camera–giocatore, con bordo morbido |
| 4 | **Ritocchi** | alberi del menu visibili (boschi, macchie, siepi), terreno vicino più nitido; pulsanti in orizzontale che non si toccano (`--sovrapposti`: tutti gli stili, disposizioni e grandezze); canotta chiusa ai fianchi, niente macchie scure; ciuffi d'erba del colore del prato e più fitti vicino al giocatore |
| 5 | **Chiusura** | versione 0.13.1 (code 14), due APK, documenti |

### Interfaccia personalizzabile (fatta prima del PROMPT, approvata)

Gem non ha voluto uno stile unico: ha chiesto un'interfaccia che ognuno regola come vuole.

- **Stili di base**: Classica (quella del web, predefinita), Stemma (nero e ocra come il logo), Cartolina (crema e rosso mattone, stile fumetto), Vetro scuro (trasparente, sottile).
- **Varianti in Impostazioni → Interfaccia**:
  - colore d'accento (7 colori);
  - trasparenza dei pannelli;
  - angoli tondi o squadrati;
  - pulsanti con scritte o con icone;
  - grandezza dei pulsanti;
  - minimappa tonda o quadrata;
  - disposizione classica o nuova (pulsanti a ventaglio, icone in colonna, obiettivo in alto al centro).
- **Primo avvio**: dopo "Tocca per iniziare", mentre la mappa finisce di caricare, si sceglie fra i tre stili nuovi (o si tiene la classica). Un avviso dice che si può personalizzare nelle Impostazioni.
- **Codice e prove**: `scripts/Tema.gd`, `Hud.gd`, `Comandi.gd`. Foto in `docs/prova13/interfaccia/`, proposte iniziali in `docs/prova13/hud-proposte/`.

## Dove siamo adesso

- **Versione 0.13.1** su `main`, spinta su GitHub. APK in `build/furo-debug.apk` (Mobile) e `build/furo-debug-compat.apk` (Compatibility).
- **Prova di guida** automatica (Godot contro web): nella 0.13.1 dice DIVERSO perché la web app, col PC carico (Apex aperto), andava più piano (41,9 m/s contro 46); Godot dà lo stesso risultato di prima della 0.13.1. Da rifare a PC libero.
- **Fps della 0.13.1 non validi**: misurati con Apex Legends aperto. Da rifare a PC libero e sul telefono.
- **Da misurare sul telefono**: GPU dello sfondo del menu (sul PC 0,84 ms in orizzontale, come la G0.12) e la vista Inclinata nei posti pieni.
- **Problema noto**: all'uscita dopo certe prove compare un errore "Attempted to free invalid ID". C'era già nella G0.12 e non dà fastidio in gioco.

## Prossimo: G0.14

Cellulare con l'app Missioni, risse e carabinieri (in ogni posto affollato, locali veri e inventati, in strada e agli eventi; i testi non danno la colpa al locale), missioni 1.2–1.5. Dopo: terrazze nell'editor, poi la web app. Vedi `docs/TODO.md`.
