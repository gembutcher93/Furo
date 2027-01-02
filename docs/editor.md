# Editor della mappa (0.14.4)

> **Prima volta?** Leggi "In due minuti" e poi segui l'esempio 1. Le istruzioni brevi di ogni strumento sono in **⋯ → ? Aiuto**.
> Niente di quello che fai rovina il gioco: **↶** torna indietro di 60 passi e, finché non mandi il codice a Claude, le modifiche valgono solo sul tuo telefono.

## In due minuti

1. Accendi la città 3D (Impostazioni → Grafica) e comincia una partita. Vai a piedi nel posto da sistemare.
2. **Pausa → Editor della mappa**. Il gioco si ferma e vedi dall'alto dove sei.
3. Un dito sposta la vista. Due dita: zoom, giro e inclinazione (o i pulsanti a destra).
4. In basso a sinistra il pulsante giallo sceglie lo strumento (per muri, piazze e altezze: **Terrazze**). Accanto c'è quello che sa fare.
5. Tocca la mappa e cambia i numeri nel pannello. Si vede subito.
6. **▶ Prova qui**: cammini in quel punto. **✎ Editor** in alto ti riporta dov'eri, con Annulla ancora buono.
7. Quando sei contento: **⋯ → ⬇ Pacchetto → Condividi file** (o incolla il codice nella chat) e mandalo a Claude.

## L'esempio da cui partire: l'angolo dell'ospedale

Il posto è a x 30430, y 25722: sotto l'ospedale, dove via San Michele ha un muretto basso in mezzo alle curve.

1. Vai lì a piedi, poi **Pausa → Editor della mappa**. Si apre dall'alto, col nord in su. Il mirino al centro è il punto attorno a cui gira tutto.
   ![Dall'alto](prova137/angolo-1-alto.jpg)
2. **Gira e inclina**: due dita che ruotano, poi due dita insieme verso l'alto. Oppure i pulsanti **gira** e **inclina** (tenendoli premuti continuano). Il mirino resta sullo stesso punto.
   ![Girato e inclinato, coi palazzi pieni](prova137/angolo-2-girato.jpg)
3. **Palazzi trasparenti**: il pulsante con la casa passa da *pieni* a *traspar.* a *solo base*. Con Terrazze parti già da trasparenti. Le linee rosse sono i muri.
   ![Palazzi trasparenti](prova137/angolo-3-trasparenti.jpg)
4. **Modifica muro**, poi tocca il muretto. Diventa giallo, si apre il pannello e la mappa si sposta da sola per farlo vedere tutto.
   ![Muro scelto](prova137/angolo-4-muro.jpg)
5. **Altezza**: nel pannello, **Sopra** con +0.1 o +1 (o tocca il numero e scrivilo). **Fine**: trascina l'ultimo punto bianco dove il muro deve finire.
   ![Muro cambiato](prova137/angolo-5-cambiato.jpg)
6. **▶ Prova qui**: ti ritrovi accanto al muro. **✎ Editor** ti riporta alla stessa vista. Se non ti piace, **↶**.
   ![Prova qui](prova137/angolo-6-prova.jpg)

## Come tolgo una terrazza (0.13.8)

1. **Terrazze → Togli terrazza**.
2. Tocca i punti attorno alla zona, un po' fuori dai muri, poi **✓ Fine**.
3. Dentro spariscono tutti i muri e il terreno diventa una pendenza liscia tra le quote del bordo. I muri che escono dal bordo si fermano lì e scendono a terra in 2–4 metri.
4. Se compare **⚠** la pendenza è ripida: trascina i punti bianchi e allarga la zona verso il piano. Dove il versante è ripido di suo, ripido resta.
5. Quello che fai **dopo** (muri, piani, scale, pennello) vale sopra. **Elimina** rimette tutto com'era.

![Prima e dopo](prova138/togli-terrazza.jpg)

## Come alzo una piazza (0.13.8)

1. **Terrazze → Piano**, poi **▱ Usa la forma della piazza**.
2. Tocca dentro la piazza, il piazzale o il parcheggio: il contorno si prende da solo. I punti bianchi si spostano come sempre.
3. Nel pannello: **Pareggia al bordo più alto**, oppure scrivi la **Quota**.
4. **Bordo**: *muro tutto attorno*, *muro solo sul lato basso* o *scarpata*.
5. Il pennello usato prima, sotto il piano, non conta più: la piazza è piana davvero. Se elimini il piano torna. Il pennello usato dopo vale sopra.
6. **▶ Prova qui**.

![Piazza San Sebastiano con un piano di prova a 351 m (non è nel gioco)](prova138/piazza-piano.jpg)

## Terrazze: muri, piazze, quote e scale

(Le foto qui sotto sono della 0.13.6: i pulsanti ora stanno in altri posti, ma i pannelli dicono le stesse cose.)

Le altezze sono in metri sul mare, quelle vere. In alto una riga dice la **quota** del punto toccato e, dal tocco prima, il **dislivello** e la **pendenza**.
**Altezze** (in **⋯**) colora la mappa per altezza: `docs/prova136/altezze.jpg`. I muri sono le **linee rosse**.

![Altezze](prova136/altezze.jpg)

**Il pannello** (uguale per tutti): **−1 −0.1 +0.1 +1** cambiano il numero; toccando il numero lo scrivi con la tastiera; **⌖ prendi da un punto** copia la quota dal punto che tocchi dopo. In fondo **Nota** (scrivi a Claude cosa volevi) e il pulsante per togliere la modifica. Se il pannello è lungo, scorri col dito.

![Tastiera](prova136/tastiera.jpg)

**⚠** in alto conta gli avvisi (una strada troppo ripida, un muro che chiude una via, un dislivello senza muro). Non bloccano niente: toccalo e la vista va sul punto, segnato in viola. Toccalo ancora per il prossimo.

**Le strade restano aperte (0.14.3).** Un **Piano** o una **Pendenza** non chiude più le strade che arrivano sul bordo: lì non c'è muro, il terreno sale o scende con una rampa. Se il dislivello è più di 4,8 m la rampa sarebbe troppo ripida: resta il muro e un avviso te lo dice. I piani fatti prima si sistemano quando riapri l'editor.

Se un muro taglia una strada, sul posto compare un **punto rosso** e l'editor chiede: **Apri varco** o lasciarlo così. Anche l'avviso ⚠ ti porta lì.

### Modifica muro

Tocca un muro. **Punti bianchi**: trascinali (il primo e l'ultimo sono dove comincia e dove finisce). **+ verde**: trascinalo per aggiungere un punto. Tocca un punto (diventa rosso) per cambiare solo lui; **Tutto il muro** per tornare a tutti.
Nel pannello: **Sopra**, **Sotto**, **Sopra in piano** (la cima tutta alla stessa quota), **Gira il lato alto**, **Aspetto** (la pietra), **In cima** (ringhiera, muretto, niente), **Estremi che scendono in** (in quanti metri il muro cala a terra ai due capi), **Raccordo** (in quanti metri il terreno attorno si adatta). **Com'era prima** rimette il muro della mappa.

![Modifica muro](prova136/esempio3-prima.jpg)

### Piano

Tocca gli angoli uno dopo l'altro, poi **✓ Fine** (o **▱ Usa la forma della piazza**): l'area diventa piana, anche dove avevi già passato il pennello. **Quota** è l'altezza. **Bordo**: *muro tutto attorno*, *muro solo sul lato basso*, *scarpata, niente muro*. **Raccordo**: quanto lontano arriva l'aggiustamento.

![Piano, col telefono in verticale](prova136/piano-verticale.jpg)

### Pendenza

Come Piano, ma scende da A a B: sono le due maniglie **azzurre**, spostale per girare la discesa. Poi **Quota A** e **Quota B**.

![Pendenza](prova136/pendenza.jpg)

### Quota strada

Tocca la strada nel punto da alzare o abbassare e cambia la **Quota**. **Distanza del raccordo**: in quanti metri torna alla quota di prima.

![Quota strada](prova136/quota-strada.jpg)

### Muro nuovo

Tocca i punti, poi **✓ Fine**. I trattini gialli guardano il lato alto: se è quello sbagliato, **Gira il lato alto**. Poi **Sopra** e **Sotto**.

![Muro nuovo](prova136/muro-nuovo.jpg)

### Togli muro

Dalla 0.13.8 c'è anche il pulsante rosso **Togli muro** nel pannello di ogni muro (sul PC: Canc). **Com'era prima** è un'altra cosa: rimette il muro originale. Se un muro ha due soli punti, "Togli il punto" ti propone di togliere il muro intero.

![Il pulsante rosso](prova138/togli-muro.jpg)

Tocca il muro: sparisce. Al suo posto **Scarpata** (corta e ripida) o **Rampa** (lunga e dolce). **Rimetti il muro** lo fa tornare.

![Togli muro](prova136/togli-muro.jpg)

### Varco

Tocca il muro dove vuoi passare: si apre un passaggio. Trascina il punto azzurro per spostarlo. **Larghezza**, **Rampa dolce** o **Rampa corta**. **Chiudi il varco** lo toglie.

![Varco](prova136/varco.jpg)

### Scala

Tocca una scala che c'è già (anche della mappa) per cambiarla, oppure due punti per farne una nuova. **Quota A**, **Quota B**, **Gradini** (sotto c'è l'alzata: 15–18 cm è comoda), **Larghezza**, **In cima**. **Togli la scala** la toglie. I gradini in 3D compaiono con **Applica** o **Prova qui**.

![Scala](prova136/scala.jpg)

## Tre esempi completi

### 1. Togliere un muro che dal vero non c'è

1. **Pausa → Editor della mappa**, poi in basso **Terrazze**.
2. Sposta la vista finché vedi la linea rossa del muro.
3. **Togli muro**, poi tocca la linea rossa. Il muro sparisce.
4. Nel pannello scegli **Rampa** se dal vero si sale piano, **Scarpata** se c'è un pendio corto.
5. **▶ Prova qui** e cammina dove c'era il muro. **✎ Editor** per tornare.
6. Hai sbagliato muro? **↶**.

![Muro tolto con la rampa](prova136/togli-muro-rampa.jpg)

### 2. Mettere in piano una piazza, col muro sul lato basso

1. **Terrazze → Piano**.
2. Tocca gli angoli della piazza, uno dopo l'altro, poi **✓ Fine (4 punti)**.
   ![Angoli](prova136/esempio2-angoli.jpg)
3. Tocca **⌖ prendi da un punto** accanto a Quota, poi il punto della piazza che ha già l'altezza giusta (di solito dove si entra).
4. Tocca **Bordo** finché dice *muro solo sul lato basso*. Il muro nasce da solo dove la piazza resta più alta del terreno.
5. **Aspetto** per la pietra, **In cima** per ringhiera o muretto.
   ![Piazza in piano](prova136/esempio2-piano.jpg)
6. Se compare **⚠** "Troppo ripida", alza **Raccordo** di qualche metro o cambia la Quota di poco.
7. **▶ Prova qui**.

### 3. Spostare l'inizio di una terrazza e aggiungere una scala

1. **Terrazze → Modifica muro**, tocca il muro.
2. Trova il **primo punto bianco**, quello in fondo alla linea, e trascinalo dove la terrazza comincia davvero.
   ![Prima](prova136/esempio3-prima.jpg)
   ![Dopo](prova136/esempio3-inizio-spostato.jpg)
3. **Scala**, poi tocca un punto **sopra** il muro e uno **sotto**, dritti uno davanti all'altro. Il muro si apre da solo.
4. Guarda **Alzata** nel pannello: se passa i 18 cm aggiungi **Gradini** o allunga la scala trascinando un capo.
   ![Scala](prova136/esempio3-scala.jpg)
5. **▶ Prova qui** (qui la mappa si rifà, ci mette qualche secondo) e sali e scendi.

Con l'editor sistemi Ozieri direttamente nel gioco, sul telefono o sul PC: oggetti, palazzi, strade, verde, terreno, scale, zone bloccate e porte.
Le modifiche si salvano nello stesso formato delle correzioni della web app (`correzioni.json`), quindi poi si possono portare nel gioco per tutti e nel web.

Foto di tutte le schermate: `docs/prova12/editor/`.

## 1. Aprire e chiudere

- **Pausa → Editor della mappa**, oppure **Impostazioni → Editor della mappa** (con la partita iniziata). Negli interni non si apre: esci prima.
- Mentre l'editor è aperto il gioco è fermo: auto, pedoni e tempo non vanno avanti.
- **✕ Chiudi** (o Esc): esci. Quello che hai fatto resta salvato come bozza. Le terrazze si vedono subito; palazzi, strade e il resto quando premi **Applica**.

### La fila in alto

| Pulsante | Cosa fa |
|---|---|
| ✕ Chiudi | torna al gioco |
| ↶ / ↷ | annulla / rifai (fino a 60 passi, anche dopo Applica e Prova qui) |
| Salva | salva le bozze (giallo quando c'è qualcosa da salvare). Si salva anche da solo ogni 2 minuti e quando chiudi |
| ▶ Prova qui | mette il giocatore accanto alla cosa scelta, o sotto il mirino se non hai scelto niente. In alto compaiono **✎ Editor** per tornare dov'eri e **🚗 Auto**. Se hai cambiato solo terrazze è immediato |
| ⋯ | il resto, qui sotto |

Dentro **⋯**: **Applica** (salva e rifà la mappa, circa 10 s, con l'editor riaperto), **Altezze** (la mappa a colori), **Griglia** (da 1 m, i punti si agganciano), **Collisioni** (**rosso** nessuno passa, **blu** solo a piedi, **giallo** auto, **verde** tutti), **⬇ Pacchetto** (il codice da mandare a Claude, punto 4), **⬆ Import** (legge un codice dagli appunti; da qui anche la **Seduta di prima**), **Vai da te** (la vista torna sul personaggio), **? Aiuto**. In fondo c'è la versione.

![Menu](prova137/menu.jpg)

**Da parte** (0.14.3; dalla 0.14.4 anche piazza Satta, Duomo, Cantareddu e Cantaro), sempre in **⋯**: quando una piazza viene rifatta nel gioco, le tue modifiche al terreno di quella zona (muri, piani, pennello) non valgono più, ma **non si perdono**. All'apertura l'editor te lo dice; da qui le puoi rimettere. Per ora riguarda solo piazza San Sebastiano.

Quando ci sono avvisi compare anche **⚠ n**: tocca per andare sul punto.

### La visuale

Il **mirino** al centro dello schermo è il perno: giri, inclini e avvicini sempre attorno a quello. La vista resta dritta e inclinata come l'hai lasciata.

| | Telefono | PC |
|---|---|---|
| spostare | un dito sulla mappa (dove non c'è niente da prendere) | WASD o frecce, trascinare col tasto destro o centrale |
| avvicinare | due dita che si allargano o si stringono | rotella, + e − |
| girare | due dita che ruotano | Q / E |
| inclinare | due dita insieme in su o in giù | R / F |
| dall'alto | pulsante **dall'alto** | T |

I pulsanti, tutti insieme su un lato (tenuti premuti continuano):

| Pulsante | Cosa fa |
|---|---|
| gira ⟲ ⟳ | 45° per volta |
| inclina ▲ ▼ | 15° per volta, da dritta dall'alto a 75° |
| dall'alto | guarda dritto in giù |
| nord su | rimette il nord in alto |
| vicino + / lontano − | zoom |
| palazzi | **pieni**, **trasparenti**, **solo base** (la pianta a terra). Ogni strumento ricorda la sua scelta |
| alberi sì / no | nasconde alberi e arredi |
| nascondi 👁 | toglie tutti i pulsanti tranne lo strumento; toccalo di nuovo per rimetterli |
| sposta ⇄ | porta i pulsanti sull'altro lato, per chi usa la sinistra |
| attorno ⌖ / lascia ✕ | solo con qualcosa di scelto: mette il perno su quella cosa / la lascia |

Nell'editor c'è sempre luce di mezzogiorno, senza ombre e senza foschia. Le linee dei muri si vedono anche dietro ai palazzi, più chiare.

![Solo base](prova137/solo-base.jpg) ![In orizzontale](prova137/orizzontale.jpg)

Foto: `collisioni.png` (con la legenda), `collisioni-2d.png` (lo stesso con la città 3D spenta).

## 2. Gli altri strumenti

Il pulsante giallo in basso a sinistra apre la scelta dello strumento (sul PC i tasti **1–8**, Terrazze è il **9**); accanto ci sono i suoi modi. L'editor si riapre con l'ultimo strumento usato.

![Strumenti](prova137/strumenti.jpg)

Toccando una cosa la **scegli**: compaiono le maniglie e il pannello delle proprietà (a destra in orizzontale, in basso in verticale).

Maniglie: **bianche** = vertici (trascina per spostare; quello scelto diventa rosso e si toglie con "Togli il vertice" o Canc); **verdi con +** = a metà lato, trascinale per aggiungere un vertice; **azzurra** = rotazione. Trascinando dentro la cosa scelta la sposti tutta.

Il pannello ha sempre X e Y (con − e + di mezzo metro, o di 1 m con la griglia), **Duplica** (Ctrl+D), **Elimina** (Canc) e una **Nota (per Claude)**: scrivi lì cosa volevi ottenere, la leggo quando porto le correzioni nel gioco.

### 1 · Oggetti — `oggetti-catalogo.png`, `oggetti-proprieta.png`, `oggetti-2d.png`

- **Catalogo**: schede Recenti, Arredi (panchina, lampione, fontana, albero, cespuglio, cassonetto, tavolino, ombrellone, sbarra, paletti), Natura, Borgo, Città (223 pezzi 3D dei kit di Quaternius), con la ricerca (anche in inglese: "barrel", "fence"…).
- Scegli un oggetto e tocca la mappa per posarlo (si appoggia al terreno). Sbarra e paletti: due tocchi, inizio e fine.
- Proprietà: posizione, **rotazione** (15° a passo), **scala**, **Blocca chi passa** (sì = nessuno ci passa attraverso). **Blocca i nuovi** nella fila in basso vale per i prossimi che posi.
- I pezzi 3D si vedono in 3D; in 2D sono un rettangolo della loro misura.

- **Pullman, pensilina, cabina di Rai, sbarre, paline BUS e cartelli della stazione** (0.14.1): si toccano, si trascinano e si girano come gli altri. Il posto nuovo, collisioni comprese, vale con **Applica** o **Prova qui**. **Rimetti al suo posto** torna a quello di prima. Nel catalogo c'è anche la **Cabina**.
- **"La pensilina è a metà tra due quote: spostala"**: sotto l'oggetto il terreno fa un salto di oltre un metro. È un avviso, non blocca.
- Dopo una modifica al terreno oggetti e palazzi si rimettono alla quota nuova da soli, anche se esci subito.

![1 · Oggetti](prova12/editor/oggetti-catalogo.png)

Anche la **Fontana Grixoni** si sposta da qui (0.14.3). Le due scalette ai lati sono modifiche a parte (strumento Scala): se sposti la fontana, vanno spostate anche loro.

### 2 · Palazzi — `palazzi.png`, `verticale-palazzi.png`

- **Scegli**: tocca un palazzo. Sposta i vertici, aggiungine dalle maniglie verdi. Proprietà: **piani**, **tetto** (auto, coppi, falde, padiglione, terrazza), **intonaco** (8 colori), **persiane** (verdi, marroni, rosse, grigie, azzurre).
- **Disegna nuovo**: tocca i vertici uno dopo l'altro, poi **✓ Fine** (o Invio). ✕ (o Esc) annulla il disegno.
- **Portico**: due tocchi lungo la facciata (inizio e fine); "Dentro" è quanto è profondo. "Sopra: terrazza" mette sopra una terrazza dove si cammina invece del palazzo (serve "Fuori" di almeno 4 m: ci pensa da solo).
- **Elimina** su un palazzo dei dati lo toglie dal gioco.

![2 · Palazzi](prova12/editor/palazzi.png)

### 3 · Strade — `strade.png`

- **Scegli**: tocca una strada. Sposti i punti, cambi **larghezza**, **marciapiedi** (0 = niente), **Auto: sì/no**.
- **Strisce** e **Stalli**: due tocchi (inizio e fine). Strisce: larghezza; stalli: quanti.
- **Strada nuova**: punti uno dopo l'altro, poi ✓ Fine.

![3 · Strade](prova12/editor/strade.png)

### 4 · Verde — `verde-siepe.png`

- **Siepe**: una linea di punti, poi ✓ Fine. Le siepi bloccano.
- **Aiuola**: un'area chiusa che blocca. **Prato**: un'area d'erba dove si cammina. Dal pannello puoi cambiare "Blocca chi passa".
- **Albero**, **Cespuglio**: un tocco = uno.

![4 · Verde](prova12/editor/verde-siepe.png)

### 5 · Terreno — `terreno.png`

- Pennello (il cerchio bianco): **Alza**, **Abbassa**, **Spiana** (porta tutto all'altezza del punto dove hai iniziato), **Liscia**. **Raggio** e **Forza** con − e +.
- **Gomma** (0.13.8): riporta a com'era le celle dove passi. Toglie solo il pennello, non muri e piani.
- Il velo arancione è terreno alzato, quello azzurro abbassato; il numero ("+3,0 m") è il punto più alto della macchia.
- **Rampa**: due tocchi; il terreno sale o scende dritto dal primo al secondo punto.
- Lavora sopra le terrazze e non rompe i muri: il muro si alza o si abbassa col terreno.
- Celle da 2 m. Si vede in 3D dopo **Applica** (anche la camera e le persone seguono il terreno nuovo).

![5 · Terreno](prova12/editor/terreno.png)

### 6 · Scale — `scale.png`

- Due tocchi: inizio e fine. Il numero di gradini viene da solo (dalla lunghezza o dal dislivello); nel pannello cambi **gradini** e **larghezza**.
- In 3D sono gradini veri e ci si cammina sopra (a piedi; le auto no).

![6 · Scale](prova12/editor/scale.png)

### 7 · Blocchi — `blocchi.png`

- Pennello sulle celle da 2 m: **Blocca** (nessuno), **Ferma auto**, **Ferma pedoni**, **Libera** (passano tutti, anche dove prima era bloccato), **Gomma** (torna come prima).
- Con questo strumento le collisioni sono sempre colorate.

![7 · Blocchi](prova12/editor/blocchi.png)

### 8 · Porte — `porte.png`

- Tocca il muro di un palazzo dove vuoi la porta: compare la lista delle attività vicine (entro 120 m). Scegline una: la porta porta a quell'interno.

![8 · Porte](prova12/editor/porte.png)

## 3. Comodità

- Durante una battuta di caccia (0.15.0) l'editor non si apre: prima si finisce.
- **Annulla/Rifai**: ↶ ↷ o Ctrl+Z / Ctrl+Y, 60 passi.
- **Salvataggio**: da solo ogni 2 minuti, quando chiudi e con Applica; Ctrl+S o Salva quando vuoi.
- Tutto si vede **anche in 2D** (città 3D spenta): oggetti, siepi, scale, strisce, stalli, aree, zone bloccate. I pezzi 3D in 2D sono rettangoli.
- Tasti del PC: 1–8 strumenti, Ctrl+Z/Y/S/D, Canc elimina, Invio chiude il disegno, Esc annulla/deseleziona/chiude, C collisioni, G griglia, T dall'alto.

## 4. Mandare le modifiche a Claude

1. **⋯ → ⬇ Pacchetto**. Il codice è già negli appunti.
2. **Condividi file** e scegli dove mandarlo (Telegram, Drive, mail…), oppure incolla il codice nella chat con Claude.
3. Scrivi solo "ecco le modifiche dell'editor". Claude sa cosa fare, anche in una chat nuova.

![Pacchetto](prova136/pacchetto.jpg)

Il codice comincia con `FURO-ED1` e finisce con `FINE`: dentro c'è la versione, la data, quante modifiche e un controllo. È lo **stato completo**: quello che non c'è viene tolto. Se arriva a metà o rovinato, il gioco e lo script se ne accorgono e non toccano niente. Se la chat taglia i messaggi lunghi, manda il file.

**⬆ Import** fa il contrario: legge il codice dagli appunti, dice quante modifiche ha e **chiede conferma** prima di sostituire le tue. **Seduta di prima** rimette le modifiche com'erano quando hai aperto l'editor l'ultima volta. Sbagliato? **↶**.

### Per Claude

```
python tools/prendi_codice.py codice.txt             # controlla che sia intero e dice cosa cambia, senza scrivere
python tools/prendi_codice.py codice.txt --scrivi    # copia il vecchio in tools/copie/, scrive data/correzioni.json, prova automatica
```

Legge anche i formati vecchi (JSON e zip della G0.12), che si sommano a quello che c'è. Per la web app c'è ancora `node tools/porta_al_web.mjs data/correzioni.json --web` (salta le terrazze), solo quando Gem lo chiede.

## 5. Per chi sviluppa

- Oggetti della mappa: correzione `{tipo: "oggetto", cosa: "mappa", ref, pos, angolo, id: "ogg-" + ref}`, letta da `gu_oggetti.carica_oggetti`. Prova: `T=170 AT=30395,25030 sh tools/prova_editor.sh ogg141`.
- Codice: `scripts/Editor.gd` (interfaccia, strumenti, annulla, pacchetto), `scripts/g/gn_editor.gd` (bozze dentro le correzioni del gioco, blocchi, portici, marciapiedi, oggetti nuovi in 2D, catalogo dei pezzi), `Citta3D._editor3d` (muri, oggetti, pezzi e scale in 3D), `G.quota()` con il terreno dell'editor (`TERR3D`).
- **Applica** non ricarica il gioco: `Main.ricarica()` salva dove sei in `Furo.ripresa`, rimette lo script di `G` (azzera tutto senza cambiare il nodo, che è un autoload) e ricarica la scena; `G.riprendi()` rimette la partita.
- Terrazze: `scripts/EditorTerrazze.gd` (strumento) e `scripts/g/gr_ritocchi.gd` (motore, lo stesso del gioco finito). Le modifiche sono `t_piano`, `t_muro`, `t_togli`, `t_varco`, `t_strada` e le scale con `quote`, in metri veri, dentro `data/correzioni.json`; `terrazze.bin` non cambia. Prove: `sh tools/prova_editor.sh`, `tools/prova_ritocchi.gd`, `sh tools/autoprova.sh Modifiche`.
- Bozze: `user://editor-correzioni.json` (la copia della seduta di prima finisce in `-prima.json`); con DebugShot `user://prova-editor-correzioni.json` (i dati veri non si toccano, e il pacchetto non tocca gli appunti).
- Pezzi: `tools/pezzi_editor.py` copia da `scaricati/` i pezzi che vanno bene (non "stona", non stile vecchio, ≤ 4000 triangoli) in `assets/pezzi/<kit>/` con una sola texture da 256 px, e le miniature in `assets/pezzi/miniature/`.
- Prove: `--editor[=strumento[:modo]]`, `--ed-tap=x,y`, `--ed-cat=kit`, `--ed-coll`, `--ed-prova` (posa e toglie oggetti, sposta un vertice, siepe, scala, rampa, salva, pacchetto), `--ed-provaqui=N`, `--ricarica=N`, `--bozze` (le bozze di prova anche senza editor; senza, DebugShot non le carica).
