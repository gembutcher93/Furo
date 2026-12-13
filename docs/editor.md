# Editor della mappa (G0.12)

Con l'editor sistemi Ozieri direttamente nel gioco, sul telefono o sul PC: oggetti, palazzi, strade, verde, terreno, scale, zone bloccate e porte.
Le modifiche si salvano nello stesso formato delle correzioni della web app (`correzioni.json`), quindi poi si possono portare nel gioco per tutti e nel web.

Foto di tutte le schermate: `docs/prova12/editor/`.

## 1. Aprire e chiudere

- **Pausa → Editor della mappa**, oppure **Impostazioni → Editor della mappa** (con la partita iniziata). Negli interni non si apre: esci prima.
- Mentre l'editor è aperto il gioco è fermo: auto, pedoni e tempo non vanno avanti.
- **✕ Chiudi** (o Esc): esci. Quello che hai fatto resta salvato come bozza, ma la mappa non cambia finché non premi **Applica**.

### La barra in alto

| Pulsante | Cosa fa |
|---|---|
| ✕ Chiudi | torna al gioco |
| ↶ / ↷ | annulla / rifai (fino a 60 passi) |
| Salva | salva le bozze (diventa giallo quando c'è qualcosa da salvare). Si salva anche da solo ogni 2 minuti e quando chiudi |
| Applica | salva e rifà la mappa con le modifiche (circa 10 s), poi torni al gioco dov'eri, con l'editor riaperto |
| ▶ Prova qui | come Applica, ma mette il giocatore dove guarda la camera. In alto compare **✎ Editor** per tornare nell'editor |
| Collisioni | colora la mappa: **rosso** nessuno passa, **blu** solo a piedi, **giallo** auto, **verde** tutti |
| Griglia | griglia da 1 m; gli oggetti e i punti si agganciano alla griglia |
| ⬇ Pacchetto | copia tutte le correzioni negli appunti e scrive uno zip (vedi il punto 4) |
| ⬆ | importa le correzioni che hai negli appunti |

In verticale la barra va su due righe.

### La camera

Colonna a sinistra: **⌂** vista dall'alto, **⤢** inclina (alterna dritta e inclinata), **◎** torna sul giocatore, **⟲ ⟳** gira, **+ −** zoom.

| | Telefono | PC |
|---|---|---|
| spostare la vista | un dito sulla mappa (dove non c'è niente da prendere) | WASD o frecce, trascinare col tasto destro o centrale |
| zoom | due dita (pizzico) | rotella (zooma verso il mouse), + e − |
| girare | due dita che ruotano | Q / E |
| inclinare | pulsante ⤢ | R / F |
| dall'alto | ⌂ | T |

Foto: `collisioni.png` (con la legenda), `collisioni-2d.png` (lo stesso con la città 3D spenta).

## 2. Gli otto strumenti

La barra in basso sceglie lo strumento (sul PC i tasti **1–8**). Sopra c'è la fila dei modi dello strumento.
Toccando una cosa la **scegli**: compaiono le maniglie e il pannello delle proprietà (a destra in orizzontale, in basso in verticale).

Maniglie: **bianche** = vertici (trascina per spostare; quello scelto diventa rosso e si toglie con "Togli il vertice" o Canc); **verdi con +** = a metà lato, trascinale per aggiungere un vertice; **azzurra** = rotazione. Trascinando dentro la cosa scelta la sposti tutta.

Il pannello ha sempre X e Y (con − e + di mezzo metro, o di 1 m con la griglia), **Duplica** (Ctrl+D), **Elimina** (Canc) e una **Nota (per Claude)**: scrivi lì cosa volevi ottenere, la leggo quando porto le correzioni nel gioco.

### 1 · Oggetti — `oggetti-catalogo.png`, `oggetti-proprieta.png`, `oggetti-2d.png`

- **Catalogo**: schede Recenti, Arredi (panchina, lampione, fontana, albero, cespuglio, cassonetto, tavolino, ombrellone, sbarra, paletti), Natura, Borgo, Città (223 pezzi 3D dei kit di Quaternius), con la ricerca (anche in inglese: "barrel", "fence"…).
- Scegli un oggetto e tocca la mappa per posarlo (si appoggia al terreno). Sbarra e paletti: due tocchi, inizio e fine.
- Proprietà: posizione, **rotazione** (15° a passo), **scala**, **Blocca chi passa** (sì = nessuno ci passa attraverso). **Blocca i nuovi** nella fila in basso vale per i prossimi che posi.
- I pezzi 3D si vedono in 3D; in 2D sono un rettangolo della loro misura.

### 2 · Palazzi — `palazzi.png`, `verticale-palazzi.png`

- **Scegli**: tocca un palazzo. Sposta i vertici, aggiungine dalle maniglie verdi. Proprietà: **piani**, **tetto** (auto, coppi, falde, padiglione, terrazza), **intonaco** (8 colori), **persiane** (verdi, marroni, rosse, grigie, azzurre).
- **Disegna nuovo**: tocca i vertici uno dopo l'altro, poi **✓ Fine** (o Invio). ✕ (o Esc) annulla il disegno.
- **Portico**: due tocchi lungo la facciata (inizio e fine); "Dentro" è quanto è profondo.
- **Elimina** su un palazzo dei dati lo toglie dal gioco.

### 3 · Strade — `strade.png`

- **Scegli**: tocca una strada. Sposti i punti, cambi **larghezza**, **marciapiedi** (0 = niente), **Auto: sì/no**.
- **Strisce** e **Stalli**: due tocchi (inizio e fine). Strisce: larghezza; stalli: quanti.
- **Strada nuova**: punti uno dopo l'altro, poi ✓ Fine.

### 4 · Verde — `verde-siepe.png`

- **Siepe**: una linea di punti, poi ✓ Fine. Le siepi bloccano.
- **Aiuola**: un'area chiusa che blocca. **Prato**: un'area d'erba dove si cammina. Dal pannello puoi cambiare "Blocca chi passa".
- **Albero**, **Cespuglio**: un tocco = uno.

### 5 · Terreno — `terreno.png`

- Pennello (il cerchio bianco): **Alza**, **Abbassa**, **Spiana** (porta tutto all'altezza del punto dove hai iniziato), **Liscia**. **Raggio** e **Forza** con − e +.
- **Rampa**: due tocchi; il terreno sale o scende dritto dal primo al secondo punto.
- Celle da 2 m. Si vede in 3D (anche la camera e le persone seguono il terreno nuovo).

### 6 · Scale — `scale.png`

- Due tocchi: inizio e fine. Il numero di gradini viene da solo (dalla lunghezza o dal dislivello); nel pannello cambi **gradini** e **larghezza**.
- In 3D sono gradini veri e ci si cammina sopra (a piedi; le auto no).

### 7 · Blocchi — `blocchi.png`

- Pennello sulle celle da 2 m: **Blocca** (nessuno), **Ferma auto**, **Ferma pedoni**, **Libera** (passano tutti, anche dove prima era bloccato), **Gomma** (torna come prima).
- Con questo strumento le collisioni sono sempre colorate.

### 8 · Porte — `porte.png`

- Tocca il muro di un palazzo dove vuoi la porta: compare la lista delle attività vicine (entro 120 m). Scegline una: la porta porta a quell'interno.

## 3. Comodità

- **Annulla/Rifai**: ↶ ↷ o Ctrl+Z / Ctrl+Y, 60 passi.
- **Salvataggio**: da solo ogni 2 minuti, quando chiudi e con Applica; Ctrl+S o Salva quando vuoi.
- Tutto si vede **anche in 2D** (città 3D spenta): oggetti, siepi, scale, strisce, stalli, aree, zone bloccate. I pezzi 3D in 2D sono rettangoli.
- Tasti del PC: 1–8 strumenti, Ctrl+Z/Y/S/D, Canc elimina, Invio chiude il disegno, Esc annulla/deseleziona/chiude, C collisioni, G griglia, T dall'alto.

## 4. Dal telefono al PC, al gioco e al web

Le bozze stanno nel telefono (`editor-correzioni.json` nella cartella del gioco). Per portarle a Claude:

1. Nell'editor premi **⬇ Pacchetto**: tutte le correzioni (quelle del gioco + le tue) vanno negli **appunti**.
2. Incollale dove vuoi che arrivino al PC (Telegram/WhatsApp a te stesso, una mail, Google Keep…).
3. Sul PC salva il testo in un file `.json` (per esempio `Desktop/correzioni-telefono.json`) e dimmi dov'è. Sul PC lo stesso pulsante scrive anche `furo-correzioni-AAAA-MM-GG.zip` in `%APPDATA%/Godot/app_userdata/FURO/`, con dentro `correzioni.json` e un `leggimi.txt` con l'elenco e le note.
4. Io (o tu) lancio:

```
node tools/porta_al_web.mjs <file.json o .zip>            # dice solo cosa cambia
node tools/porta_al_web.mjs <file> --godot                 # scrive data/correzioni.json del gioco (vale per tutti, anche nell'APK)
node tools/porta_al_web.mjs <file> --web                   # scrive data/correzioni.json della web app
node tools/porta_al_web.mjs <file> --web=C:/una/copia       # in un'altra cartella
```

Senza file prende le bozze del PC (`%APPDATA%/Godot/app_userdata/FURO/editor-correzioni.json`) e le mette sopra quelle del gioco.
Lo script elenca le correzioni nuove o cambiate, con le note, e segna quelle che il web usa solo in parte o per niente: pezzi 3D, blocchi, portici, terreno in 3D, tetti, intonaci e persiane, scale con i gradini, siepi, "blocca". Il web le salta senza errori (provato su una copia del web: si vedono la siepe come muro e il resto è come prima). Dopo `--web`, nella web app: `node tools/build.mjs`.

**Import**: con ⬆ l'editor legge le correzioni dagli appunti (per esempio un pacchetto mandato da un altro telefono) e le mette nelle bozze.

## 5. Per chi sviluppa

- Codice: `scripts/Editor.gd` (interfaccia, strumenti, annulla, pacchetto), `scripts/g/gn_editor.gd` (bozze dentro le correzioni del gioco, blocchi, portici, marciapiedi, oggetti nuovi in 2D, catalogo dei pezzi), `Citta3D._editor3d` (muri, oggetti, pezzi e scale in 3D), `G.quota()` con il terreno dell'editor (`TERR3D`).
- **Applica** non ricarica il gioco: `Main.ricarica()` salva dove sei in `Furo.ripresa`, rimette lo script di `G` (azzera tutto senza cambiare il nodo, che è un autoload) e ricarica la scena; `G.riprendi()` rimette la partita.
- Bozze: `user://editor-correzioni.json`; con DebugShot `user://prova-editor-correzioni.json` (i dati veri non si toccano, e il pacchetto non tocca gli appunti).
- Pezzi: `tools/pezzi_editor.py` copia da `scaricati/` i pezzi che vanno bene (non "stona", non stile vecchio, ≤ 4000 triangoli) in `assets/pezzi/<kit>/` con una sola texture da 256 px, e le miniature in `assets/pezzi/miniature/`.
- Prove: `--editor[=strumento[:modo]]`, `--ed-tap=x,y`, `--ed-cat=kit`, `--ed-coll`, `--ed-prova` (posa e toglie oggetti, sposta un vertice, siepe, scala, rampa, salva, pacchetto), `--ed-provaqui=N`, `--ricarica=N`, `--bozze` (le bozze di prova anche senza editor; senza, DebugShot non le carica).
