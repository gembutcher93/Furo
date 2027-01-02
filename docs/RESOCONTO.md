# FURO – resoconto per stare al passo (2 gennaio 2027, 0.17.0)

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
- **Risse** (decisione di Gem, fatte nella 0.14.0): partono in ogni posto affollato, locali veri e inventati, in strada e agli eventi. I testi non danno mai la colpa al locale.
- **Niente ricalco di Google Maps.**
- **Commit e push.** Commit piccoli, in italiano, e `git pull` prima del push. La web app è in pausa: niente push sul repo di Resolza finché Gem non lo dice.
- **Verifiche.** Dopo ogni passo si avvia il gioco e si guardano gli screenshot automatici (DebugShot) prima di dire che una cosa funziona.
- **Codici segreti.** I codici veri sono solo sul PC di Gem: mai su git, mai stampati.

## Come è fatto il codice Godot

- **Catena di moduli.** L'autoload `G` è una catena di script: ognuno estende il precedente e traduce un file della web app.
  - Prima i moduli della web app, in ordine: core, disegno, persone, interni, negozi, storia, mappa, ospedale, ritratti, intro.
  - Poi quelli del pareggio con le versioni web 0.23–0.32: notte, Oschiri, aerei, Cantaro, stazione, codici, audio, San Sebastiano…
  - Infine `gn_editor` (G0.12), `go_scale` (G0.13: scale e tasto V) e `gz_fine`.
  - Dalla 0.14.0: `gs_cellulare` (contatti, messaggi, notifiche, eventi) e `gt_risse` (arresto, carabinieri a piedi, risse), prima di `gz_fine`. Dalla 0.14.1 c'è in mezzo `gu_oggetti` (cabina di Rai, fermate, oggetti della mappa spostabili); i modelli 3D sono in `Arredi3D.gd`. La schermata del telefono è in `Cellulare.gd`.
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

## 0.13.2 (porte 3D, alberi, facciate, menu e caricamento)

Prompt `FURO-0.13.2/PROMPT.md` (sul PC, non su git). Foto in `docs/prova132/`.

| # | Parte | Cosa |
|---|---|---|
| 1 | **Camera** | velocità della camera lenta/normale/veloce (`furo_velcam`); nei vicoli, nelle viste Media e Inclinata, la camera si alza da sola fino a 18° se un palazzo copre il giocatore (`furo_vicoli`); finestra sopra una scheda che non fa più scorrere la scheda sotto. Prove `--prova-salti`, `--prova-finestra` |
| 2 | **Porte 3D** | 210 porte calcolate una volta dopo la mappa (`Citta3D._prepara_porte`), cinque tipi (legno, vetrina col vetro, portone ad arco, ospedale, studio nero con la tendina), si entra dalla porta 3D, muro liscio dietro la porta, porta 2D nascosta solo col 3D, nome sopra la tendina. Le 6 dubbie in `docs/porte-da-sistemare.md` |
| 3 | **Alberi** | alberi a carte di foglie dalla prova di Gem: chioma piena sempre (80 triangoli) e carte entro 16–26 m; tre forme, specie per zona (leccio e sughera nei boschi, olivo in campagna, verde acido e leccio in paese, qualche giallo secco), macchia ai bordi dei boschi; cespugli uguali. Qualità bassa: alberi vecchi. Bosco fitto GPU 2,1 → 2,9 ms (Media) |
| 4 | **Facciate** | intonaco con grana, macchie e umidità, zoccolo consumato, qualche casa di pietra a vista (`assets/facciate/`, fatte da noi), ombre sotto davanzali, cornicioni e architravi, persiane con spessore, tegole più varie, finestre lontane che sfumano (niente sfarfallio), suolo con un'ottava più fine da vicino |
| 5 | **Sfondo del menu** | chiome tonde (vicine a tre ciuffi), colori per specie, strade alla larghezza vera col bordo, campi più vari, più grana davanti; calcolo nel thread 5,2 s come prima |
| 6 | **Caricamento** | "Tocca per iniziare" solo a caricamento finito (mappa, mappa piccola, menu 3D, personaggi, materiali, blocchi della partenza); stemma che si riempie dal basso con l'anello ocra, percentuale vera e una frase per fase; avvio di Godot con lo stesso fondo; shader e personaggi preparati prima del tocco |
| 7 | **Chiusura** | versione 0.13.2 (code 15), prova di guida OK, misure prima/dopo, due APK |

### Tempi del caricamento (PC, GTX 1060, 25 dicembre 2026)

| | 0.13.1 | 0.13.2 (3D spento) | 0.13.2 (3D acceso) |
|---|---|---|---|
| motore pronto (`_ready`) | 5,4 s | 4,7 s | 4,8 s |
| "Tocca per iniziare" | 5,5 s (mappa ancora da leggere) | 21,9 s | 24,1 s |
| mappa letta e attaccata | 17,4 s | 16,7 s | 16,8 s |
| menu 3D pronto | circa 22,6 s | 21,2 s | 21,4 s |

Fasi della 0.13.2 col 3D (dal primo fotogramma della schermata; quelle dopo la mappa corrono insieme e si contano dalla mappa): mappa 12,0 s, mappa piccola 4,4 s, menu 3D 4,6 s, personaggi 2,2 s, materiali 0,4 s, partenza 7,2 s. In pratica il gioco è pronto quando lo era anche prima (22–24 s sul PC), ma adesso il tocco arriva solo a quel punto e dopo non si aspetta. Primo fotogramma di gioco in 3D dopo il tocco: 340 → 130–150 ms.

### Fps (PC, qualità media, 10 s per prova, stesso PC e stesse prove)

| Prova | 0.13.1 | 0.13.2 |
|---|---|---|
| piazza, Dall'alto | 59 fps, GPU 1,3 ms | 58 fps, GPU 1,4 ms |
| piazza, Media | 39 fps, GPU 3,8 ms | 42 fps, GPU 4,0 ms |
| piazza, Inclinata | 41 fps, GPU 1,5 ms | 36 fps, GPU 1,5 ms |
| in auto (Media) | 47 fps, GPU 1,5 ms | 45 fps, GPU 2,4 ms |
| bosco fitto (Media) | 60 fps, GPU 3,2 ms | 60 fps, GPU 3,0 ms |

In piazza con Media e Inclinata si sta sotto i 60 fps già nella 0.13.1: conta la CPU (update 7–8 ms + render 7 ms), non gli alberi. Le misure della GPU ballano di ±1 ms tra un avvio e l'altro: nella prova fatta apposta, nel bosco fitto la GPU passava da 2,1 a 2,9 ms (Media) e da 2,2 a 3,2 ms (Inclinata).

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

## 0.13.3 (60 fps sul telefono)

Nessun contenuto nuovo: solo velocità e correzioni. Numeri completi in `docs/prestazioni-0.13.3.md`, foto in `docs/prova133/`.

| # | Parte | Cosa |
|---|---|---|
| 0 | **Errori** | città invisibile all'avvio corretta, con una prova automatica; MSAA deciso solo dalla qualità |
| 1–2 | **Misure e release** | "Prova prestazioni" con rapporto dettagliato; APK release firmato come quelli di prima (`tools/esporta.sh`), misure sul PC (`tools/misura.sh`) |
| 3 | **Audio** | niente sintesi in partita: 0,6–1,3 → 0,03 ms |
| 4 | **Logica** | griglia delle collisioni e turni per distanza: 4–9 → 2–3 ms |
| 5 | **Suolo** | dipinto una volta sola, a piastrelle: 4–6 → circa 1 ms; fontane in 3D |
| 6 | **HUD** | si ridisegna solo quello che cambia: 2 → 0,3–0,5 ms; risoluzione 3D automatica; limite di fps 30/60/90/120 |
| 7 | **Disegno** | solo quello che si vede: da 125–210 a 60–110 mila triangoli all'aperto |
| 8 | **Caricamento** | dati già pronti nell'APK: 19,3 → 9,6 s sul PC |
| 9 | **Grafica** | facciate senza righe e finestre che non spariscono, due alberi in piazza Garibaldi con la cornice di pietra, clienti girati sui lettini, anelli dei pulsanti chiusi |

| CPU per fotogramma, PC, release | prima | dopo |
|---|---|---|
| Piazza, Dall'alto / Media / Inclinata | 11,6 / 15,6 / 15,8 ms | 5,0 / 5,2 / 5,7 ms |
| In auto, Dall'alto / Inclinata | 17,8 / 20,9 ms | 6,8 / 7,0 ms |
| Bar Taras | 3,4 ms | 2,2 ms |

**Sul telefono non è ancora misurato niente**: i traguardi (60 fps, caricamento sotto i 12 s) li conferma solo il rapporto di Gem.

## 0.13.4 (salto, piedi, scatti, prova automatica)

Dal telefono con la 0.13.3.1: il blocco a 30 fps è sparito (48–59 fps in alta), restano gli scatti e la GPU ferma a 12–14,5 ms anche a risoluzione 50%.

- **Salto**: pulsante a piedi che diventa SCAVALCA (fino a 1,2 m) o ARRAMPICA (fino a 2 m); barra spaziatrice sul PC. Le sbarre dell'ospedale e del parcheggio ora si vedono in 3D e fermano anche a piedi. Scagnozzi e ronda scavalcano, un po' più lenti. I carabinieri a piedi non esistono ancora: arrivano con la 0.14 e useranno le stesse funzioni.
- **Animazioni**: Universal Animation Library 1 (salto, arrampicata). Una clip apposta per scavalcare non c'è: si usa l'arrampicata accelerata, col busto in avanti e le mani portate sul bordo.
- **Piedi**: il piede appoggiato scivola al massimo di 4,3 cm per passo a tutte le velocità (misurato in piano con `tools/prova_passi.gd`).
- **Scatti**: personaggi e combinazioni di vestiti preparati durante il caricamento; ogni scatto nel rapporto ha la causa segnata e i millisecondi di ogni parte; dissolvenza da nero dopo caricamento, viaggi e risvegli. **Se sul telefono gli scatti sono calati lo dice solo il rapporto di Gem.**
- **Prova automatica** (pannello di debug): sbarre, 60 salti, quote, 135 punti e fermate, 211 porte.

## 0.13.5 (Ozieri a terrazze)

- **Quote delle strade**: ogni strada ha la sua quota, calcolata una volta sul PC (`tools/terrazze.py`) e salvata in `data/terrazze.bin`. Pendenze di 52 km di strade: metà sotto il 7,7% come prima; il 10% più ripido parte dal 16% (era 20%); massima 18,8% (era 52%).
- **Muraglioni**: circa 1.400 tratti, 19 km, in quattro aspetti (pietra ambra, pietra grigia, cemento, intonaco vecchio), con ringhiera dove serve. Dall'alto si scavalca e si salta giù, con i danni della caduta. Solo con la città 3D: il 2D non ha muri nuovi.
- **I tre posti** (foto in `docs/prova135/`, sopra prima e sotto dopo): Curva del Gobbo, muraglione dell'ospedale, piazza San Francesco con via Trento in ciottoli.
- **Suolo**: per ogni piastrella si copia solo quella, non più tutto l'anello; dentro gli interni si preparano le piastrelle dell'uscita. Sul PC una piastrella costa in media 0,05 ms di CPU (massimo 0,4). **Sul telefono non è misurato.**
- **Prova automatica**: fasi nuove Muri e Strade; le porte si dividono in due prove sul telefono.

Muri più alti, da guardare con Gem (metri, coordinate, via più vicina):

| Alto | Dove | Via |
|---|---|---|
| 8,0 | 30201, 25064 | via Vittorio Veneto (sotto la Curva del Gobbo) |
| 7,5 | 30560, 24558 | a 67 m da via Leonardo da Vinci |
| 7,1 | 30983, 25372 | via Ugo La Malfa |
| 7,1 | 30040, 25423 | via Fratelli Kennedy |
| 6,8 | 30029, 24896 | via Pietro Nenni |
| 6,7 | 30669, 25440 | via Matteo Madau |
| 6,7 | 31000, 25551 | via San Leonardo |

Punti dubbi: la scala del Gobbo è messa a occhio dalle foto e si vede anche sulla mappa 2D.

## 0.13.6 (editor delle terrazze)

- **Palazzi stabili**: l'aspetto viene da un numero legato alla posizione. Tornate le facciate della 0.13.4; cambiare il terreno non le tocca più.
- **Difetti**: terra scura sotto il terreno che si dirada, intonaco senza righe, l'albero di 30053, 25529 a terra (la quota ora usa gli stessi triangoli del terreno disegnato).
- **Strumento Terrazze**: Modifica muro, Piano, Pendenza, Quota strada, Muro nuovo, Togli muro, Varco, Scala; quota, dislivello e pendenza in alto; colori per altezza; avvisi che non bloccano; Prova qui e ritorno nello stesso punto. Sul PC una modifica si vede in 0,1–0,3 s. **Sul telefono non è misurato.**
- **Codice**: "Pacchetto" copia lo stato completo e "Condividi file" lo manda; "Import" controlla e chiede conferma. `tools/prendi_codice.py` lo mette nel gioco. Prova andata e ritorno (editor → codice → gioco pulito → script): quote, tagli e muri identici.
- **Guida** passo passo in `docs/editor.md`, con foto e tre esempi; pulsante **?** nell'editor.
- **Prova automatica**: fase nuova Modifiche; `sh tools/autoprova.sh` la fa intera a fette.

Scelte fatte senza chiedere a Gem:
- le modifiche stanno in `data/correzioni.json`, insieme alle altre, non in `terrazze-regole.json`: un file solo da mandare e nessun ricalcolo di tutta la città;
- `terrazze.py` non riparte più da solo (serve `TERRAZZE=1`), perché sposterebbe i muri sotto le modifiche;
- lo zip della G0.12 non si fa più (l'Import e lo script leggono ancora i formati vecchi);
- i gradini 3D di una scala compaiono con Applica o Prova qui, non subito.

## 0.13.7 (un editor che si riesce a usare)

- **Visuale**: gira, inclina e avvicina sempre attorno al mirino al centro; orizzonte dritto a ogni giro; l'inclinazione resta; due dita fanno un gesto per volta; all'uscita torna la camera del gioco.
- **Vedere**: palazzi pieni, trasparenti o solo base; alberi nascosti; linee dei muri visibili anche dietro ai palazzi; luce di mezzogiorno.
- **Pulsanti** da almeno 44 punti: una fila in alto con ⋯, visuale tutta insieme e spostabile di lato, 👁 che nasconde; la mappa si sposta se il pannello copre la cosa scelta.
- **Mappa grande**: dipinta su un'immagine (sul PC da 52 a 3 ms di HUD). Pallini e segni col bordo non sono più neri.
- **Prova prestazioni**: chiude le schermate, ignora i tocchi tranne Ferma, segna se la logica è ferma.
- **Terreno**: piastre da 50 m e maglia larga oltre 60 m; in vista da 23–53 a 3–18 mila triangoli, forme vicine identiche.

## 0.13.8 (ultimi ritocchi all'editor)

- **Nel gioco le 17 modifiche di Gem** del 31 dicembre (10 sui muri). Le bozze sul telefono hanno gli stessi nomi: sostituiscono, non si sommano.
- **Togli muro**: pulsante rosso nel pannello di ogni muro, e Canc sul PC. Provati tutti i 1068 muri del centro: nessun resto, tolto e rimesso identico. I "64 casi" della 0.13.7 non si sono riprodotti come muri rimasti: la spiegazione più probabile è che fossero i muri *vicini*, che toccano quello tolto in un nodo. Non sono stati accorciati.
- **Togli terrazza** (`t_naturale`): niente muri dentro, pendenza liscia tra le quote del bordo.
- **Piano** piano davvero: il pennello usato prima non conta, quello dopo sì. **Gomma**, velo e valore delle zone alzate.
- **Usa la forma della piazza** e **Pareggia al bordo più alto**.
- **Limiti**: la regola "nessun salto oltre 40 cm" (tra punti a 1,25 m) vale dentro la zona, se il versante non è già più ripido del 32%. Curva del Gobbo intera arriva a 84 cm, sotto l'ospedale in largo a 65 cm. Appena fuori dal bordo, dove finisce un muro alto, restano scarpate ripide (nelle prove fino a 1,8 m in 1,25 m): si vede l'avviso ⚠.

## 0.14.1 (via i disegni piatti, oggetti veri in 3D)

- **Disegni a terra**: col 3D acceso resta disegnato solo quello che è piatto. Inventario in `docs/disegni-a-terra.md`. Il 2D è come prima, a parte la scritta BUS al posto del nome dell'azienda e i pali spostati fuori dalla strada.
- **Cabina di Rai**: muratura, vetri, banchetto, lampada, registro, ventilatore, scritta VIGILANZA. Ci si entra camminando e ci si siede. Rai sta seduto dentro, esce per le auto o se gli parli, poi rientra. **Misura vera: 3,6 × 2,6 m, alta 3,5** (i personaggi sono più grandi del vero), e sta **circa 3 m più a ovest** del gabbiotto disegnato: lì sotto passa il muraglione, con 2 m di salto.
- **Fermate**: palina blu BUS alta 2,6 m, scritta da due lati, nel posto libero più vicino fuori dalla carreggiata. Quella di San Sebastiano sta accanto alla pensilina.
- **Terreno**: pullman inclinati come la strada con le ruote a terra, pensilina dritta coi pali lunghi quanto serve. Dall'editor si scelgono, si spostano e si girano pullman, pensilina, cabina, sbarre e paline. Uscendo subito dopo una modifica case e oggetti si aggiornano lo stesso (prima restavano alla quota vecchia).
- **Risse**: contano anche i gruppi fermi davanti ai locali; finita la rissa se ne vanno e più tardi il gruppo si riforma.
- **Fluidità a San Sebastiano**: trovate e corrette due cose, ma **la causa dei 24 fps visti sul telefono non è dimostrata**, perché sul PC non si riproduce.
  - Bastavano poche pennellate di terreno lontane tra loro perché tutto il paese usasse la maglia più fitta. Triangoli del suolo caricati, prima e dopo: San Sebastiano 109 → 70 mila, Cantaro 256 → 154, scalinata 240 → 166, ospedale 168 → 134.
  - La quota sotto il pennello si legge da una griglia pronta: stesse quote su 40.000 punti, circa metà del tempo.
  - Gli alberi vicini si rifanno quando cambia il loro blocco.

## 0.14.2 (via gli scatti, negozi e bar veri)

- **Scatti**: i posti sui muri e in strada e le corsie si calcolavano la prima volta che servivano, in partita. Ora si fanno al caricamento e si tengono salvati. Confronto automatico col conto vecchio: 150 posti e 7.735 corsie uguali. Collisioni e traffico uguali su 30.000 punti e 12.000 casi.
- **Numeri sul PC** (logica per fotogramma, prima e dopo; 6 finestre insieme, quindi con un po' di rumore): piazza a piedi 3,6 → 3,2 ms, Cantaro 4,2 → 3,0, San Sebastiano 3,6 → 2,2, auto in centro 5,5 → 4,3, auto Inclinata 8,7 → 4,6. "Auto, Inclinata" da sola: fotogramma peggiore da 117 a 18 ms. Nessuno scatto da posti o corsie.
- **Cantaro e Cantareddu**: il disegno a terra si dipingeva arrivandoci (73 e 195 ms sul PC). Ora si fa al caricamento, che dura 0,3 s in più. Dentro il supermercato, sul PC: fotogramma peggiore da 136 a 33 ms.
- **Rapporto della Prova prestazioni**: batteria e calore, prima tappa ripetuta alla fine, sezione che ha pesato di più in ogni scatto, limite di fps mai sopra quello dello schermo.
- **Negozi e bar**: scaffali, frighi, banchi, tavoli, vestiti, scarpe, pane, bottiglie veri in 3D. Posizioni e collisioni sono quelle di prima, il 2D anche. Prodotti inventati. Foto in `docs/prova142/`.
- **Peso**: al massimo 39 mila triangoli e 8 chiamate per stanza. Provati tutti i 215 locali (210 hanno mobili veri): si entra, si arriva a ogni servizio, si esce.
- **Limite**: sul PC, entrando in tanti locali di fila, resta circa uno scatto isolato da 90–110 ms per avvio, in attesa dello schermo o della GPU. C'era uguale nella 0.14.1, nello stesso locale: la causa non è trovata.
- **Restano scatole**: sportello degli uffici, rastrelliera, schedario, eliminacode, forno a legna, bersaglio.

## 0.14.3 (piazza San Sebastiano, editor, Fontana Grixoni, fluidità)

- **Piazza San Sebastiano** dalle foto di Gem (solo guardate, non copiate): piano dei pullman, bordo curvo di cemento col murale, cortile, parcheggio sotto in cui si entra a piedi e in auto, rotonda. È fatta con correzioni sopra `terrazze.bin`. Le bozze di terreno di Gem in quella zona sono messe da parte e si possono rimettere.
- **Traffico**: un'auto incastrata fa retromarcia e, se non basta, torna in corsia. Tre minuti alla rotonda: ferma al massimo 5,5 s.
- **Editor**: piani e pendenze lasciano aperte le strade (rampa fino a 4,8 m di dislivello), punto rosso dove un muro ne taglia una, "Apri varco". Via Eritrea e Via Cirenaica finiscono prima del muro già nella web app: non sono strade tagliate.
- **Fontana Grixoni**: 2.430 triangoli, acqua, suono, due scale che si salgono, nome sulla mappa. Il punto esatto è una stima.
- **Trovato un errore vecchio (dalla 0.13.6)**: ogni muro tagliato dall'editor si copiava una volta per ogni suo punto. I muri erano 4.396 invece di 1.418. Vicino alla piazza una cella della mappa si calcolava in 24 ms.
- **Numeri sul PC**: muraglioni di San Sebastiano da 16,5 a meno di 4 mila triangoli; auto in Inclinata, sezione `auto` da 1,4 a 0,6 ms.
- **`r_sotto` non era il suolo**: erano i passanti lontani, dipinti sul momento la prima volta (5–17 ms sul PC). Ora solo nel thread.
- **Suolo**: scalinate, acque e ferrovie si calcolano in un thread e le aree si posano una alla volta. Prima c'erano pezzi da 46 e 280 ms. Ora, sul PC, 120 su 125 stanno sotto i 3 ms e il peggiore è 7: **l'obiettivo dei 3 ms non è raggiunto sempre**. Dopo un viaggio o una porta i pezzi sono più lunghi, ma lo schermo è nero.
- **Prestazioni costanti** (Impostazioni, spenta): chiede ad Android di tenere il passo. Provata sull'emulatore (le chiamate funzionano), **non sul telefono**: se serve lo dice il rapporto.
- **Rapporto**: risparmio energetico acceso o spento, confronto con e senza "Prestazioni costanti".
- **Prova automatica**: 0 problemi in tutte le parti. La prova dei muri ora accetta un ciglio da cui si esce scavalcando la ringhiera.

## 0.14.4 (piazza Satta, Duomo, Cantareddu, Cantaro)

- **Piazza Satta**: cortile tondo della fontana, terrazza col giardinetto, ciottoli, auto parcheggiate, palazzo giallo col passaggio a volta e i gradini fino a via Asilo.
- **Duomo**: facciata con due ordini, timpano, portoni, scalinata che si sale, balaustre, campanile con la cupoletta. I portoni sono chiusi. Via Grixoni lì davanti è spostata di 2–3 m verso la piazza (anche nel 2D), se no la scalinata non ci stava.
- **Cantareddu**: via la conca e il muro in mezzo, cubetti con le fasce chiare, aiuole tonde, lampioni, chiesetta, palazzo rosa, terrazza dei tavolini con la scalinata. Tolta una buca di 3 m davanti alla rampa: col 3D in auto non si entrava nel parcheggio, da prima di questa versione.
- **Cantaro**: una pendenza sola; anfiteatro, palco e giochi in piano, tavolini quasi in piano (3,5%). Siepi e muretti seguono il terreno in tutta la città: nessun punto sotto terra (30 mila controllati).
- Le bozze di terreno fatte da Gem in queste zone sono "Da parte" nell'editor (⋯).
- "Prestazioni costanti" non si vede sui telefoni che non hanno quelle funzioni; tolte le quattro tappe dalla prova, aggiunta "Duomo".
- Foto in `docs/prova144/`.

## 0.15.0 (armi e caccia)

- **Mira**: si trascina il pollice da SPARA e compare la linea; tocco veloce = bersaglio più vicino davanti; tornando al centro si annulla. I colpi si fermano su palazzi, muraglioni, auto e sul primo bersaglio; sopra i muretti bassi passano. Gli alberi non li fermano.
- **Armi**: revolver a 6 colpi, doppietta, catena (prende due persone), spranga, mazza; munizioni e ricarica. Un colpo da mano ora prende una persona sola. Si comprano all'armeria di piazza Garibaldi. Con l'arresto spariscono armi e munizioni. Nei locali pubblici non si spara.
- **Caccia**: tre cacciatori inventati in un bar su tre, dalle 18 alle 8, una battuta al giorno, solo con la città 3D. Posta in una radura a quota 969, cane che punta, lepri, pernici, cinghiali feriti che caricano. Lepre 15 €, pernice 10 €, cinghiale 60 €, +30 € senza colpi a vuoto. Due volte verso i compagni o il cane e si torna a casa senza paga. Chi si interrompe torna al bar con le sue cose.
- **Animali in 3D**: mucca, pecora, cinghiale, lepre, pernice, cane. In giro si incontrano anche le lepri.
- Foto in `docs/prova150/`.

## 0.15.1 (mira alle spalle, tre poste di caccia)

- **Mira** (viste Media e Inclinata): la camera va alle spalle in un quarto di secondo e la linea punta sempre in alto; il pollice sposta, fermo = fermo; si annulla lasciando sulla ✕; dopo lo sparo la camera aspetta 1,5 s. Dall'alto la camera scivola verso il punto mirato. Doppio tocco a destra = camera alle spalle. Sensibilità nelle impostazioni. I tronchi fermano i colpi.
- **Caccia**: tre poste segnate, 12–14 passaggi sempre diversi, "Alla seconda!" 10 secondi prima, macchia mediterranea con massi, tronchi e sentiero, tre battute per giorno vero del telefono, anche dall'app Giochi. Paghe 11/7/32 € (con 12/8/40 le battute buone passavano i 200): su 30 simulate la media è circa 150.
- Foto in `docs/prova151/`.

## 0.15.2 (case strette, portici, partenza, Santa Lucia)

- **Case**: gli isolati sono divisi in case strette come si vede dal drone, ognuna col suo tetto, altezza e colore (`scripts/Case3D.gd`).
- **Piazza Garibaldi**: sopra i portici c'è una terrazza vera, larga 4 m e lunga 86, dove si cammina; si sale dalla scala esterna e lì c'è la porta del Teatro. Sotto si cammina come prima. La soletta ferma i colpi, chi insegue prende la scala, dalla ringhiera si salta giù (4–5 m, fa male). La fontana non c'è più: isola a riquadri, due aiuole, panchine di legno, 16 posti in diagonale.
- **Dal Logudoro alla Curva del Gobbo**: Logudoro, discesa con gommista e tipografia, bar Polo (si entra), commissariato, Comune con le aiuole, condomini coi negozi. La partita nuova comincia guardando il Comune.
- **Santa Lucia** col campanile e la statua.
- Tutto questo solo con la città 3D accesa. Differenze tra foto, video e dati, e cosa si può fare dopo: in fondo a `docs/ozieri-dall-alto.md`. Foto in `docs/prova152/`.

## 0.16.0 (torneo di Grodde)

- **Cosa è**: 1 contro 11 con la vernice, tre arene (piazza Garibaldi, Cantaro, San Sebastiano). Nessuno muore: chi è preso alza le mani, si colora ed esce. Cinque armi, sei chip tattici e tre speciali (solo negli airdrop), casse, zona che si stringe.
- **Come si entra**: messaggio di Gem Butcher, poi Grodde all'Hangar; iscrizione 20 €, premi 250/125/60, pieni per i primi tre tornei del giorno, poi al 30%. Chi è senza soldi entra all'Hangar e gioca la prima volta gratis. Dopo la prima partita è anche nell'app Giochi. Serve la città 3D.
- **Base comune** `gy1_modo`: la caccia e il torneo mettono da parte tutto e lo rimettono a posto; servirà per pallavolo e calcetto.
- **Prove sul PC**: 108 partite simulate con la versione finale: media 3,9 minuti, nessun avversario fermo più di 10 secondi, circa 1 su 6 preso dalla zona; qualche partita finisce prima dei 3 minuti e mezzo chiesti (la più corta 134 secondi). 1.500 cerchi estratti: tutti dentro il precedente e raggiungibili. 12 interruzioni: tutto com'era. Salvataggio vecchio: si apre. Caccia: 30 battute, a posto. Con 8 persone in vista 60 fps e 7,8 ms di CPU, come la rissa da 10.
- **Aggiunto rispetto al prompt**: una quinta fase in cui la zona si chiude del tutto.
- **Corretti per strada**: saltello che una volta su centinaia finiva a filo di un muro; cerchi della minimappa che si riempivano.
- **Non provato sul telefono.** Foto in `docs/prova160/`.
- **Versione 0.16.0** (code 32) su `main`. APK release in `build/furo-0.16.0.apk` (solo Mobile).

## 0.16.1 (posti veri attorno a San Gavino, alla chiesa e allo stadio)

- **Partenza**: tolta la casetta sul parcheggio dei condomini, al suo posto due auto parcheggiate. L'acciottolato resta in via San Francesco e finisce all'incrocio con via Trento.
- **Gesù Bambino di Praga**: chiesa rotonda col tetto a tenda, costoloni, vela con la croce, portico, sagrato in cotto, cipressi. Prima sulla mappa il suo nome cadeva sulle scuole medie: spostato sotto l'icona, e le medie hanno il loro.
- **Scuole medie** col cortile, la guardiola e il cancello; **palazzetto** a dodici lati coi pannelli solari (dentro si entra dalla 0.17.0); **Stadio Masala** in piano a 455 m, tribuna coperta, panchine, rete e fari.
- **Porte e canestri veri** su tutti i campi della mappa. Dislivelli di ogni campo in `docs/campi-dislivelli.md`: quasi tutti pendono, da sistemare uno per uno se Gem vuole.
- **San Gavino**: calcetto e basket su due piani (360 e 362 m), scaletta, gradinate, rete, spogliatoi; giardini coi vialetti, giochi, aiuole e lampioni; scuola Deledda col corpo bianco e un pannello a fasce inventato (il murale vero non si riproduce).
- **Corretto per strada**: la prova "in auto" dei percorsi passava senza girare dalla 0.14.4 (lista delle strade vuota). Ora gira davvero, e le strade provate sono libere.
- Foto in `docs/prova161/`. **Non provato sul telefono.** APK in `build/furo-0.16.1.apk`.

## 0.16.2 (distributori e benzina)

- Tredici distributori con quattro marche inventate (Mirto, Sa Pompa, Benthu, Chervu): pensilina sotto cui si passa, isole con le pompe, chiosco, totem coi prezzi. Quello di piazza San Sebastiano sta al posto di un palazzo che non c'è, e dietro il palazzo lungo ha portico, balconata bianca e coppi.
- Benzina: un pieno fa 35 km (Ape 25, furgone e pickup 40), a tutta velocità consuma il 30% in più. A 8 km spia, suono e messaggio col distributore più vicino. Si riempie alla pompa (tenendo premuto o con un tocco, circa 40 € da vuoto), con la tanica (15 €, 8 km) o col Soccorso stradale dal cellulare (circa un minuto, 30 € o debito). Non conta nelle missioni, nel torneo, nella caccia e nelle prove. Impostazioni → "Benzina: sì / no".
- L'ultima auto guidata resta nel salvataggio, dov'era e con la sua benzina.
- Foto in `docs/prova162/`. **Non provato sul telefono.** APK in `build/furo-0.16.2.apk`.

## 0.17.0 (palazzetto e pallavolo)

- **Palazzetto da dentro**: campo bordeaux e giallo, rete, antenne, seggiolone, panchine, due canestri sui carrelli, tribune coi seggiolini gialli e rossi, finestre in alto, striscioni inventati. Di solito ci sono tre che palleggiano e Mister Bainzu; il pubblico arriva per le partite. 20 mila triangoli in tutto.
- **Pallavolo 6 contro 6**: un set ai 15 con due punti di vantaggio (tetto 21), rotazione, tre tocchi, seconda linea. Si comanda chi ha l'anello giallo: BAGHER quando il cerchio si stringe, alzata scelta col joystick col tempo che rallenta, salto e colpo, muro, battuta con la barra (tenuta a lungo = in salto).
- **Torneo** quarti, semifinale, finale al meglio dei tre (30, 60, 150 €), amichevole (20 €), chi perde 10 €; il primo del giorno paga pieno, poi metà. Tra una partita e l'altra il punto del torneo resta salvato. Anche dall'app Giochi.
- In pausa, durante torneo, caccia e pallavolo, c'è "Lascia la partita": tutto torna com'era.
- Al primo giro l'allenatore propone la lezione: due azioni guidate, si può saltare.
- Prove: 200 set squadra contro squadra (da 4,9 a 6,3 minuti, da 7 a 9,6 tocchi a scambio, secondo la bravura; nessuna palla caduta senza che qualcuno si muova); un giocatore finto vince circa l'85% ai quarti, il 62% in semifinale e circa metà dei set in finale.
- Foto in `docs/prova170/`. **Non provato sul telefono.** APK in `build/furo-0.17.0.apk`.

## Dove siamo adesso

- **Versione 0.17.0** (code 35) su `main`. APK release in `build/furo-0.17.0.apk` (solo Mobile).
- **Prove automatiche OK**: guida contro il web nei due orientamenti, avvio con Continua e Nuova partita, camera dopo porte e viaggi, pulsanti che non si sovrappongono, 10 minuti di gioco senza cali.
- **Da provare sul telefono**: partita nuova (prima inquadratura), scala e terrazza dei portici, Teatro, bar Polo, tappa "Partenza, davanti al Comune" della Prova prestazioni; mira col pollice, armeria e battuta di caccia della 0.15.1 (anche dal pannello di debug, a qualunque ora); piazza Satta, Duomo, Cantareddu e Cantaro della 0.14.4; Prova prestazioni intera (c'è la tappa "Dentro un supermercato", la prima tappa ripetuta alla fine e la batteria), entrare in negozi e bar; cabina di Rai, San Sebastiano, spostare un pullman con l'editor, tappa "San Sebastiano a piedi" della Prova prestazioni; cellulare, arresto e risse della 0.14.0; Togli muro, Togli terrazza, Gomma e forma della piazza della 0.13.8; gesti a due dita e mappa grande della 0.13.7, Prova prestazioni intera; editor Terrazze col dito, Condividi file, Import; dalla 0.13.5 i tre posti a piedi e in auto, Prova automatica (due volte), Prova prestazioni.
- **Problema noto**: una volta, su molte prove, un Godot chiuso da DebugShot a metà caricamento è rimasto fermo (CPU a zero). Non si è più ripetuto in 9 prove fatte apposta: causa non trovata.
- **Problema noto**: all'uscita dopo certe prove compare un errore "Attempted to free invalid ID". C'era già nella G0.12 e non dà fastidio in gioco.

## Prossimo

Altre zone del paese, estetica della mappa, missioni 1.2–1.5. Vedi `docs/TODO.md`.
