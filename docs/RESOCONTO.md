# FURO – resoconto per stare al passo (24 dicembre 2026)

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
- **Risse** (eccezione decisa da Gem per la G0.13): partono da sole in ogni posto affollato, compresi i locali veri. I testi però non danno mai la colpa al locale.
- **Niente ricalco di Google Maps.**
- **Commit e push.** Commit piccoli, in italiano, e `git pull` prima del push. Il push della web app solo con l'ok di Gem: per la 0.34 l'ok c'è.
- **Verifiche.** Dopo ogni passo si avvia il gioco e si guardano gli screenshot automatici (DebugShot) prima di dire che una cosa funziona.
- **Codici segreti.** I codici veri sono solo sul PC di Gem: mai su git, mai stampati.

## Come è fatto il codice Godot

- **Catena di moduli.** L'autoload `G` è una catena di script: ognuno estende il precedente e traduce un file della web app.
  - Prima i moduli della web app, in ordine: core, disegno, persone, interni, negozi, storia, mappa, ospedale, ritratti, intro.
  - Poi quelli del pareggio con le versioni web 0.23–0.32: notte, Oschiri, aerei, Cantaro, stazione, codici, audio, San Sebastiano…
  - Infine `gn_editor` (G0.12), `go_scale` (G0.13) e `gz_fine`.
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
- **G0.12** (finita, sul telefono): 0.12.0, APK di circa 59 MB.
  - Editor della mappa nel gioco: 8 strumenti, annulla, collisioni a colori, "Applica" e "Prova qui", pacchetto da mandare.
  - Lo strumento `porta_al_web.mjs` porta le correzioni anche nella web app.
  - Prova prestazioni di 60 s: sul PC da 38 a 60 fps secondo il posto.

## G0.13: cosa c'è in programma (14 parti)

| # | Parte | Stato |
|---|---|---|
| 1 | **Scale vere in 3D**: tutte le 273 scalinate con gradini sulle quote vere, pianerottoli, muretti, piedi sui gradini. Più un'opzione 2D "Scale in rilievo" | 3D fatto; manca l'opzione 2D |
| 2 | **Terrazze nell'editor** (caso San Francesco): piano a una quota scelta e per ogni lato muraglione, rampa, scala o libero; rampa larga tra due punti; avviso rosso se il salto è troppo forte; guida aggiornata | da fare |
| 3 | **Personaggi**: capelli doppi (doppia parrucca) da correggere; canotta vera (spalline larghe, giromanica normale, lunga fino ai fianchi); tavole di controllo | da fare |
| 4 | **Camera morbida in salita** (anti-nausea): segue l'altezza lentamente, con una zona morta | da fare |
| 5 | **Palazzi in rilievo in 2D** (effetto GTA 1/2 inclinato), opzione spenta di base | da fare |
| 6 | **Camera inclinata nel 3D** (circa 45°): interruttore "Dall'alto / Inclinata", suolo che copre tutta la vista, passanti lontani in 3D, almeno 40 fps sul telefono | da fare |
| 7 | **Cellulare**: pulsante nell'HUD, voce in Pausa, tasto su PC. App Missioni con tutte le secondarie dopo la missione 1: chi la dà, dove (si segna sulla mappa), stato e premio. Si salva | da fare |
| 8 | **Mappa grande (M) con la città 3D**: zoom con due dita e rotella, spostamento col dito | **fatto** |
| 9 | **Risse, carabinieri, coltello**: rissa generale automatica nei posti affollati (più una festa in piazza la sera e una bettola o discoteca inventate), a catena, chi è tranquillo scappa, finisce da sola o quando arrivano i carabinieri. Carabinieri a piedi in coppia (maglietta azzurrina, pantalone della tuta nero con la riga rossa, niente stemmi veri). Animazione del coltello e coltello in mano nel 3D | da fare |
| 10 | **Scritte negli interni 3D**: nomi di mobili e zone come striscioni dell'HUD (oggi si spezzano sui mobili 3D); controllare il riquadro OBIETTIVO vuoto | da fare |
| 11 | **Interfaccia nuova** | **fatto** (vedi sotto) |
| 12 | **Sfondo 3D del menu più bello**: paese con case, tetti e alberi, campagna verde, colline, tramonto, foschia, inquadratura bassa e cinematografica; al massimo 2–3 ms di GPU sul telefono | da fare |
| 13 | **Web app 0.34**: portare scale in rilievo, palazzi in rilievo, cellulare, risse e carabinieri, interfaccia nuova (come opzione) e correzioni dell'editor. Poi build, prove automatiche, push (Cloudflare pubblica da solo) e sincronizzazione dei dati in Godot | da fare (ok di Gem per pubblicare) |
| 14 | **Chiusura**: versione 0.13.0, tutte le prove, due APK (Mobile e Compatibility), commit, push, CLAUDE.md aggiornato, resoconto finale | da fare |

Non sono in questa versione: la camera alle spalle stile GTA 3/4 e la grafica generale della città (acciottolato, muri, luce).

### Parte 11 fatta: l'interfaccia personalizzabile (decisione di Gem)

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

- **Commit**: su `main` ci sono, solo in locale per ora:
  - parte 1 (scale 3D);
  - parte 8 (mappa grande);
  - parte 11 (proposte e interfaccia personalizzabile);
  - versione "0.13.0 prova".
- **APK di prova** esportato oggi: `build/furo-debug.apk`, versione "0.13.0 prova". Gem lo sta provando sul telefono.
- **Prova di guida** automatica (Godot contro web): ancora OK, quindi il 2D è rimasto identico al web.
- **Problema noto**: all'uscita dopo certe prove compare un errore "Attempted to free invalid ID". C'era già nella G0.12 e non dà fastidio in gioco.

## Ordine di lavoro previsto

Prima le parti piccole e quelle che Gem nota di più sul telefono, poi le grandi, poi la web e la chiusura:

1. camera morbida (4);
2. scritte negli interni (10);
3. cellulare (7);
4. risse, carabinieri e coltello (9);
5. personaggi (3);
6. terrazze nell'editor (2);
7. scale in rilievo 2D (fine della parte 1) e palazzi in rilievo 2D (5);
8. camera inclinata 3D (6);
9. sfondo del menu (12);
10. web 0.34 (13);
11. chiusura 0.13.0 (14).
