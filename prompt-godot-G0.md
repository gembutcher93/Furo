# FURO – Godot, tappa G0: il prototipo che gira sul telefono

Ciao. Questo è un progetto nuovo: **FURO – Frades Unidos pro sa Rinàschida de Othieri**, la versione "vera" del gioco che finora esiste come web app nel repo **Resolza** (https://github.com/gembutcher93/Resolza, versione 0.18+). La web app resta online come demo; questo progetto Godot la sostituirà. Il codice JavaScript non si porta pari pari: si riusano **dati, documenti e decisioni**, non il codice.

Sei collegato a Godot tramite il server MCP `godot` (godot-mcp): puoi aprire l'editor, avviare il progetto, leggere l'output e gli errori del debug, creare scene e aggiungere nodi. Usalo sempre: **dopo ogni passo avvia il progetto e leggi l'output del debug prima di dire che funziona.** L'MCP non fa screenshot: per vedere cosa succede crea lo strumento descritto al punto 9.

## Prima di scrivere codice

1. Chiedimi il percorso della cartella del repo Resolza sul PC, se non lo trovi da solo.
2. Leggi da lì: `CLAUDE.md`, `docs/bibbia.md`, `docs/missioni-arcane.md`, `docs/TODO.md`, `src/data.json` (la mappa di Ozieri in metri), `data/fermate.json` (fermate ARST), e i moduli `src/*.js` solo per capire come sono fatti mappa, interni e studio.
3. Dimmi in poche righe: che versione di Godot trovi (`get_godot_version`), come sono strutturati i dati della mappa, e se hai dubbi. Aspetta la mia risposta solo se un dubbio cambia il lavoro; altrimenti vai avanti.

## Regole del progetto (valgono sempre)

- Godot 4 stabile, **GDScript** (niente C#), progetto 2D, vista dall'alto stile GTA 1.
- I cattivi sono inventati. Le attività reali di Ozieri compaiono solo in modo neutro o positivo. Luca, Vittoria (Vicky) e Aldo solo in positivo; Aldo **mai** con un cognome.
- Niente ricalco di Google Maps: la mappa viene da `data.json`, che è già nostro.
- Persone reali di Ozieri (Trotters, Testarossa): non metterle finché non te lo dico io.
- Commit piccoli e frequenti, messaggi in italiano, `git pull` prima di ogni `git push`. Se il push fallisce dimmelo subito con l'errore.
- Scrivi un `CLAUDE.md` per questo repo (architettura, regole qui sopra, come si avvia, come si esporta) e tienilo aggiornato.

## Impostazione del progetto

- Renderer **Mobile**. Orientamento orizzontale. Stretch `canvas_items`, aspect `expand`, risoluzione di riferimento 1920×1080, safe area rispettata (il telefono è un Realme GT2 Pro).
- Scala del mondo: **1 metro = 40 pixel** (costante `M` in un autoload `Furo.gd`). La web app usava 10 px/m: converti.
- Cartelle: `scenes/`, `scripts/`, `assets/personaggi/`, `assets/oggetti/`, `assets/mappa/`, `data/`, `tools/`, `docs/`.
- Copia in `docs/` i documenti di storia dal repo Resolza (bibbia, missioni arcane) e in `data/` i JSON che servono.

## Cosa deve fare il prototipo G0

**1. La mappa di Ozieri.** Uno script in `tools/` (Node o Python, come preferisci) converte `data.json` in dati che Godot carica (JSON in `data/` oppure una scena `.tscn` generata). Strade, marciapiedi, edifici, piazze, verde come `Polygon2D`/`Line2D` con colori piatti per ora; edifici con collisione (`StaticBody2D`). Deve esserci tutta la mappa della web app, centrata su piazza Garibaldi. Grafica provvisoria ma ordinata: niente rettangoli a caso, colori coerenti con la palette della web app.

**2. Il personaggio a pezzi (cutout).** Gem giocabile con `Skeleton2D` + `Bone2D` + uno `Sprite2D` per pezzo. I disegni arrivano dal mio **Manichino FURO**, che esporta un pacchetto ZIP con questa struttura:

```
FURO-pacchetto/
  personaggi/<nome>/pezzi/<nome>_<pezzo>.png   perno al centro della tela
  personaggi/<nome>/pose/<animazione>/<nome>_<animazione>_f01.png ...
  personaggi/<nome>/<nome>_rig.json            perni, rotazioni, allungamenti per fotogramma
  oggetti/<oggetto>.png + oggetti/oggetti.json
  personaggi.json
FURO-disegni/   (stessa struttura, i PNG che ridisegno io in Procreate)
```

Leggi il `_rig.json`: ha `px_per_metro`, la lunghezza di riposo di braccio e avambraccio (disegnati verso l'alto, perno al centro della tela) e, per ogni fotogramma, `perno`, `rot` (radianti, 0 = destra, positivo = orario) e `scala_lunghezza` (vista dall'alto le braccia si accorciano). Scrivi un importatore (`tools/` o `@tool` in Godot) che:
- crea lo scheletro e gli sprite del personaggio, rimpicciolendo da `px_per_metro` a 40 px/m;
- genera le animazioni `fermo`, `camminata`, `corsa`, `pugno`, `coltello`, `catena`, `guida` in un `AnimationPlayer`, con rotazione e scala delle ossa per fotogramma e interpolazione morbida;
- per ogni file cerca prima in `FURO-disegni/`, se non c'è usa `FURO-pacchetto/`. Così appena ridisegno un pezzo, lo rimetto nella cartella, rilancio l'importatore e il gioco lo usa.

Metti il pacchetto in `assets/personaggi/` (te lo passo io; se non c'è ancora, chiedimelo). Fai un'ombra a terra separata (6 cm in basso a destra), luce sempre da in alto a sinistra.

**3. Comandi.** Sul telefono: joystick virtuale a sinistra, pulsanti a destra (Colpisci, Corri, Entra/Esci auto, Azione). Sul PC: WASD/frecce, Shift corsa, E azione, F auto, Spazio colpo. Il personaggio ruota verso la direzione di marcia; camminata e corsa con le animazioni del rig, velocità coerenti con la web app.

**4. Una macchina.** La Panda 4x4 (3,38 × 1,49 m, sprite dal pacchetto `oggetti/panda-4x4.png`) parcheggiata in piazza Garibaldi. Sali e scendi con il pulsante, guida dall'alto con accelerazione, frenata, sterzo che dipende dalla velocità, un po' di derapata, collisioni con gli edifici. Camera che si allontana un po' quando vai veloce.

**5. Lo studio.** L'interno dello studio (come in `interior.js`: postazioni di Gem in alto a sinistra e di Vicky a destra, Luca, la reception di Aldo, il bagno *accessibile*). Si entra dalla porta giusta in piazza Garibaldi (doppia porta in fondo al muro) con una dissolvenza; si esce dalla stessa porta.

**6. Camera e HUD.** Camera che segue con un po' di anticipo nella direzione di marcia. HUD minimo con ancore (niente posizioni in pixel fisse): versione del gioco in un angolo, pulsante pausa. Menu pausa con "Riprendi", "Esci".

**7. Prestazioni.** 60 fps stabili sul GT2 Pro. Se la mappa intera pesa, dividi in blocchi e carica solo quelli vicini.

**8. Esportazione Android.** Prepara il preset di esportazione Android (debug), con nome app "FURO", icona dalla grafica che c'è nel repo Resolza (`icons/`), orientamento orizzontale. Guidami tu passo passo su quello che devo installare io (JDK, Android SDK, opzioni sviluppatore e debug USB sul telefono) e poi esporta l'APK o fai il deploy diretto sul telefono collegato.

**9. Occhi per te.** Siccome l'MCP non fa screenshot, crea un autoload `DebugShot.gd`: se il gioco parte con l'argomento `--shot=<percorso.png>` (e opzionalmente `--at=x,y` in metri e `--wait=60` fotogrammi), sposta il giocatore lì, aspetta, salva lo screenshot della viewport e chiude. Usalo per controllare tu stesso mappa, personaggio e studio, e guarda le immagini prima di dirmi che una cosa è a posto.

## Quando hai finito

Dammi un resoconto breve: cosa funziona, cosa è provvisorio, le prestazioni misurate, gli screenshot di controllo (piazza Garibaldi, Gem che cammina, la Panda, lo studio), e la lista di cosa ti serve da me (disegni, conferme, dati). Proponi la tappa G1 (missione 1 portata in Godot) ma non cominciarla.
