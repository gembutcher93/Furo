> **Aggiornamenti di Gem dopo la stesura (30/11/2026), valgono sopra il resto del documento:**
> - Nello studio Podere 173 lavorano in tre: Gem (postazione più in alto), Luca e **Vittoria**. Anche Vittoria è una persona vera: solo ruoli positivi. Ufficialmente non c'entrano con la rivolta (devono restare anonimi), ma in realtà fanno tutti parte del gruppo.
> - Le missioni arcane sono in `docs/missioni-arcane.md`.

# FURO – Frades Unidos pro sa Rinàschida de Othieri
## Bibbia della storia e delle missioni (v1.0)

> Documento per lo sviluppo. Ogni missione è scritta per essere codificata a mano: passi numerati, nemici, veicoli, ricompense, fallimento.
> Il nome del protagonista è libero: nei dialoghi si usa sempre il segnaposto `{nome}`.
> Tutti i personaggi, le ditte, i locali e le fazioni sono di fantasia, tranne Gem Butcher e Luca (vedi schede). I luoghi pubblici (piazze, chiese, stazioni, diga, ospedale) sono reali e usati solo come ambientazione.

---

## 0. Convenzioni per lo sviluppatore

### 0.1 Tipi di passo (verbi del motore)
Ogni obiettivo di missione usa uno di questi verbi. Tra parentesi i parametri.

| Verbo | Significato |
|---|---|
| `VAI(luogo, [raggio])` | raggiungi un punto in mappa (in auto o a piedi) |
| `VAI_A_PIEDI(luogo)` | raggiungi il punto senza veicolo (boschi, centro storico) |
| `ENTRA(interno)` | entra in un interno (studio, bar, stazione…) |
| `PARLA(npc)` | avvia dialogo |
| `SCONFIGGI(n, tipo, [area])` | stendi N nemici (a terra = KO, non necessariamente uccisi) |
| `BOSS(npc)` | scontro con un nemico con barra vita propria |
| `SEGUI(veicolo/npc, distanza_min, distanza_max)` | pedinamento: se troppo vicino si viene scoperti, se troppo lontano lo si perde |
| `INSEGUI(veicolo)` | inseguimento: fermare/distruggere/speronare il bersaglio |
| `SCORTA(npc/veicolo, destinazione)` | proteggi un alleato fino alla meta |
| `CONSEGNA(oggetto/veicolo, luogo)` | porta qualcosa da A a B |
| `RACCOGLI(oggetto)` | prendi un oggetto in mappa |
| `RUBA(veicolo)` | sali su un veicolo specifico |
| `DIFENDI(luogo, secondi)` | resta nell'area e respingi le ondate |
| `FUGGI_STELLE()` | perdi il livello ricercato |
| `TIMER(secondi)` | limite di tempo sul passo |
| `FURTIVO(area)` | attraversa l'area senza essere visto (cono visivo nemici) |
| `GARA(circuito, posizione)` | arriva almeno in posizione N |
| `SCELTA(a, b, [c])` | scelta di dialogo con conseguenze |

### 0.2 Etichette fisse
- **Rispetto (R)**: punti esperienza della confraternita. Servono per i gradi.
- **Stelle**: livello ricercato (1-5), già implementato.
- **Controllo zona (CZ)**: 0-100 per ciascuna zona del Logudoro (vedi cap. 7).
- **Notte**: dove scritto "notte", se il ciclo giorno/notte non è ancora pronto basta un filtro scuro durante la missione.

### 0.3 Glossario sardo usato nel gioco
Alla prima apparizione nel dialogo mostrare la traduzione tra parentesi, poi non più.

| Sardo logudorese | Italiano |
|---|---|
| Ajò | Dai, andiamo |
| Eja | Sì |
| Ite b'at? | Che c'è? |
| Mi'! | Guarda! |
| Bae! | Vai! |
| Fizu meu | Figlio mio |
| Mischinu | Poverino |
| Su mere | Il padrone |
| Lassa istare | Lascia stare |
| Nos bidimus | Ci vediamo |
| Bona fortuna | Buona fortuna |
| Fradile | Fratello, compagno |
| Bratzu destru | Braccio destro |
| Su traitore | Il traditore |
| Sa Cumpanzia | La compagnia, la confraternita |
| Chie mòvet sos filos | Chi muove i fili |
| Filu 'e ferru | Acquavite sarda |
| Resolza / leppa | Coltello sardo a serramanico |

---

## 1. Premessa, temi e struttura

### 1.1 Premessa
215 a.C.: Amsicora guida i sardi contro Roma e perde. Ventidue secoli dopo, nel Logudoro, la gente è ancora sotto qualcuno: il **Commendator Efisio Porcu** compra terre, acqua, debiti e silenzi. Chi non vende riceve la visita delle squadracce di **Bastianu "Su Corvu" Fadda**.

Il protagonista `{nome}` è uno senza un posto preciso nel mondo. Un pacco ritirato per un tatuatore lo trascina dentro **Sa Cumpanzia de Amsicora**, la confraternita segreta guidata da **Gem Butcher**. Da ragazzo di consegne a **bratzu destru** di Gem, fino allo scontro con chi muove i fili.

### 1.2 Temi
- **Né rossi né neri**: la confraternita non ha bandiere né partiti. Combatte per la gente del Logudoro: pastori, ferrovieri, contadini, baristi, meccanici.
- **Il cattivo visto da fuori**: per i giornali e per i carabinieri `{nome}` è un teppista. Il giocatore sa la verità, ma il gioco deve fargli sentire il peso del giudizio altrui (titoli di giornale in caricamento, battute dei passanti).
- **Guerra etica**: la confraternita stende, non giustizia. Chi si arrende viene lasciato andare. Il finale premia la verità più della vendetta.
- **Radici**: il coltello, il revolver di Broccu, Amsicora. Gli oggetti antichi come memoria di chi non ha abbassato la testa.
- **Ironia sarda**: anche nei momenti tesi c'è sempre una battuta secca, mai una barzelletta.

### 1.3 Struttura generale
- **5 atti, 27 missioni principali** (M1.1 già giocabile).
- Le missioni principali si sbloccano in ordine dentro l'atto; dall'Atto 2 alcune missioni dello stesso atto sono **in ordine libero** (indicato nella scheda).
- Tra un atto e l'altro c'è un **requisito di rispetto** minimo, che si raggiunge con le secondarie: serve a far esplorare la mappa senza bloccare troppo (valori bassi, raggiungibili in 2-4 secondarie).
- Le **missioni secondarie** (cap. 4) si rigenerano e danno soldi e rispetto.
- Il **controllo del territorio** (cap. 7) cresce con missioni e secondarie e cambia la mappa.

### 1.4 Gradi nella confraternita

| Grado | Nome | Si ottiene | Sblocchi |
|---|---|---|---|
| 0 | **Istranzu** (forestiero) | inizio gioco | leppa, mappa di Ozieri e Chilivani |
| 1 | **Amigu** (amico) | fine M1.1 | telefono con missioni di Gem, secondaria "Taxi" |
| 2 | **Fradile** (fratello) | fine M1.5 | Rifugio 1 (Pont'Ezzu), garage a 2 posti, zone dell'Atto 2 |
| 3 | **Fradile de Leppa** | fine M2.6 | Armeria, territorio conquistabile, corse clandestine, recupero crediti |
| 4 | **Mastru** (capo squadra) | fine M3.5 | 1-2 fratelli AI che ti seguono (comando "Ajò"), revolver di Broccu, Rifugio 2 |
| 5 | **Bratzu Destru** | fine M4.5 | 3 fratelli AI, tutte le zone, guida della confraternita in Atto 5, Rifugio 3 |

I gradi arrivano solo con la storia. Per aprire un atto serve anche un rispetto minimo cumulativo: **Atto 2 = 500 R, Atto 3 = 1.500 R, Atto 4 = 2.800 R, Atto 5 = 4.200 R**. Con le sole missioni principali mancano circa 60 / 220 / 390 / 440 R: si coprono con 1-4 secondarie per atto.

### 1.5 Sblocco della mappa
- **Inizio**: Ozieri, San Nicola, Chilivani (le altre zone sono visibili ma con nebbia sulla minimappa; si possono raggiungere, ma niente missioni né negozi).
- **Atto 2**: Nughedu San Nicolò, Tula e Lago Coghinas, Ardara, Ploaghe.
- **Fine Atto 2 (M2.6)**: Mores ed Erula. **Atto 3**: battute di caccia nei boschi.
- **Atto 4-5**: Lago Lerno e tenute di Porcu.

---

## 2. Personaggi

### 2.1 La confraternita (Sa Cumpanzia de Amsicora)

**Gem Butcher**
- *Ruolo*: tatuatore a Podere 173 Tattoo, in segreto fondatore e capo della confraternita.
- *Carattere*: carismatico, calmo, ironico. Parla poco e preciso. Non alza mai la voce, non è mai crudele. Ha una regola: "Chi si arrende torna a casa."
- *Motivazione*: ha visto il paese svuotarsi, amici emigrare, botteghe chiudere sotto i debiti con le finanziarie di Porcu. Il tatuaggio per lui è memoria sulla pelle; la confraternita è memoria che si mette in piedi.
- *Arco*: da mentore misterioso a leader esposto. In Atto 4 viene rapito e `{nome}` deve guidare al suo posto. In Atto 5 combattono da pari. Nel finale è lui a fermare `{nome}` se sceglie la vendetta.
- *Dove*: studio, Piazzetta Francesco Ignazio Mannu 4, Ozieri. Dopo l'Atto 4 anche al Rifugio 2.

**Luca**
- *Ruolo*: titolare dello studio Podere 173, collega di Gem. Personaggio positivo e secondario.
- *Carattere*: concreto, tranquillo, ironico. Sa che Gem "ha giri strani" e preferisce non fare domande, ma lo copre sempre.
- *Uso nel gioco*: gestisce il negozio dei tatuaggi (personalizzazione) quando Gem è in missione. In M4.2 mette in salvo i clienti dallo studio sotto attacco e dà l'allarme. Mai coinvolto in scontri, mai ambiguo.
- *Dove*: studio, sempre.

**Tonino Pinna**
- *Ruolo*: barista del **Bar Sa Funtana** (locale di fantasia, centro di Ozieri). Sente tutto, dice metà.
- *Motivazione*: suo fratello ha perso il frantoio per un prestito di Porcu.
- *Arco*: informatore (dà le soffiate per le missioni), viene picchiato in Atto 3, torna più convinto di prima.
- *Dove*: Bar Sa Funtana (interno). Durante l'Atto 3 al rifugio di San Nicola.

**Giommaria Sanna**
- *Ruolo*: meccanico, **Officina Sanna** a San Nicola (di fantasia). Procura, modifica e "ripulisce" le auto.
- *Carattere*: brontolone, parla con le macchine più che con le persone.
- *Arco*: fornitore, poi garage della confraternita. In Atto 5 prepara il "Pickup de Amsicora" (veicolo blindato artigianale).
- *Dove*: Officina Sanna (garage, punto di consegna dei furti su ordinazione).

**Zio Peppino Mura**
- *Ruolo*: allevatore anziano, ovile tra Ozieri e Nughedu San Nicolò. Custode del revolver di Broccu.
- *Carattere*: saggio, lento a fidarsi, offre sempre filu 'e ferru. Racconta storie di Broccu e di Amsicora come fossero parenti.
- *Arco*: prima diffidente, poi la persona che dà a `{nome}` la "benedizione" (il revolver). Il suo ovile diventa il Rifugio 2.
- *Dove*: ovile Mura (campagna sud-est di Ozieri).

**Nanni Deiana**
- *Ruolo*: giovane pilota di kart, sveglio e simpatico. Il traditore.
- *Motivazione*: debiti di gioco con la bisca di Porcu. Porcu lo ricatta: o tradisce o la sua famiglia perde la casa.
- *Arco*: reclutato in M2.3, diventa l'"amico" di `{nome}`. Indizi seminati in Atto 3 (vedi M3.6). Tradisce in M4.1-M4.2. In M4.3 il giocatore decide cosa farne. Non è un mostro: è uno che ha avuto paura.
- *Dove*: Kartodromo, poi in giro con la sua auto sportiva gialla.

**Bainzu Cossu** (nuovo)
- *Ruolo*: ferroviere della Stazione di Ozieri-Chilivani, conosce ogni binario e ogni treno merci.
- *Arco*: reclutato in M2.2, fornisce informazioni sui carichi che arrivano per Porcu.
- *Dove*: Stazione di Ozieri-Chilivani (interno con il bar storico a volte e colonne).

**Tzia Mariangela Solinas** (nuova)
- *Ruolo*: presidente della cooperativa agricola di fantasia **Terra de Tula**.
- *Arco*: reclutata in M2.4. Porta la gente delle campagne in piazza nell'Atto 5.
- *Dove*: Tula, magazzino della cooperativa vicino al lago.

### 2.2 I potenti e le squadracce

**Commendator Efisio Porcu**
- *Ruolo*: antagonista principale. Patron di **Logudoro Sviluppo S.p.A.** (edilizia, finanziarie, rimesse), proprietario della **Tenuta Porcu** vicino al Lago Lerno e del **Circolo Sa Mesa** (bisca clandestina, Mores).
- *Carattere*: elegante, cordiale in pubblico, freddo in privato. Non sporca mai le mani. Si presenta come benefattore.
- *Motivazione*: comprare a prezzo di fame le terre intorno al Coghinas e a Chilivani per un grande progetto (la "Piattaforma Logudoro": acqua del lago e scalo merci) che rivenderà a un consorzio esterno.
- *Arco*: invisibile in Atto 1, solo voce al telefono in Atto 2, dichiara guerra in fine Atto 2, cade in Atto 5.
- *Dove*: Tenuta Porcu (Lago Lerno), uffici di Logudoro Sviluppo (zona industriale di Chilivani).

**Bastianu "Su Corvu" Fadda**
- *Ruolo*: capo delle squadracce, i **Corvos**. Ex buttafuori, violento e teatrale.
- *Motivazione*: soldi e paura altrui. Non crede in niente, nemmeno in Porcu.
- *Arco*: nemico ricorrente. Fugge in M1.5 e M4.4; scontro finale in M5.3.
- *Dove*: covo **Autorimessa Fadda** (zona industriale di Chilivani).

**I Corvos** (fazione 1)
- Squadracce locali pagate da Porcu. Nessuna ideologia, nessun simbolo politico: giubbotti grigio scuro, una piuma nera cucita sul braccio.
- Armi: pugni, bastoni, leppe; da Atto 3 anche pistole.
- Veicoli: berline scure, pickup grigi.

**La Custodia** (fazione 2, da Atto 3)
- Agenzia di sicurezza privata di fantasia, "**Custodia Servizi S.r.l.**", fatta arrivare da fuori da Porcu quando i Corvos non bastano. Vestiti neri, auricolare, disciplinati.
- Più resistenti, attaccano in gruppo, usano furgoni neri. Non parlano sardo, e i passanti lo notano.

**Ragionier Salvatore Piras** (nuovo)
- Contabile di Porcu. Pauroso, non violento. Tiene il registro dei prestiti. Ricompare nel finale come testimone se il giocatore l'ha trattato bene in M2.5.

**Il Consorzio** (sfondo)
- "**Consorzio Tirrenia Futura**", investitori senza volto per cui Porcu lavora. Mai visti: solo lettere, una voce al telefono, un elicottero nel finale. Serve all'endgame.

### 2.3 Personaggi neutrali

**Maresciallo Satta**
- *Ruolo*: comandante dei carabinieri di zona. Dà la caccia a chiunque faccia casino: confraternita e Corvos allo stesso modo.
- *Carattere*: asciutto, onesto, stanco. Sospetta di Porcu ma non ha prove.
- *Arco*: inseguitore (Atto 1-3), figura ambigua (Atto 4: può ricevere Nanni), possibile alleato nel finale se gli porti le prove (finale "La legge").
- *Dove*: in pattuglia; nelle missioni appare in scena.

---

## 3. Missioni principali

Formato di ogni scheda: **chi la dà / dove**, sinossi, obiettivi (verbi del cap. 0.1), nemici-alleati-veicoli, dialoghi chiave, ricompensa, fallimento.
Regola generale di fallimento (vale per tutte, salvo diverso): **morte del protagonista** = missione fallita, respawn all'Ospedale Antonio Segni (cap. 6.4); **arresto** = missione fallita, respawn alla caserma. Il marcatore della missione resta dove era, si riprova subito.

---

### ATTO 1 – IL PACCO
*Da Istranzu a Fradile. `{nome}` scopre che il Logudoro ha un padrone e che qualcuno ha deciso di non chinare la testa.*
Ordine: lineare.

#### M1.1 – Il pacco *(già implementata)*
- **Dà**: Gem Butcher (telefonata) / davanti al Comune di Ozieri.
- **Sinossi**: Gem chiede a `{nome}` di passare in studio, poi di ritirare un pacco di attrezzatura alla stazione di Chilivani. Tre Corvos provano a prenderselo. Riportato il pacco, Gem rivela la confraternita.
- **Obiettivi**:
  1. `PARLA(telefono Gem)` davanti al Comune.
  2. `VAI(Podere 173 Tattoo)` → `ENTRA(studio)` → `PARLA(Gem)`. Ricevi leppa.
  3. `VAI(Stazione di Ozieri-Chilivani)` → `RACCOGLI(pacco)`.
  4. `SCONFIGGI(3, Corvos, piazzale stazione)`.
  5. `CONSEGNA(pacco, studio)` → `PARLA(Gem)`.
- **Nemici**: 3 Corvos (pugni). **Veicoli**: qualsiasi auto rubata.
- **Dialoghi chiave**:
  - Gem: "{nome}, mi serve una mano. Passa in studio, Piazzetta Mannu."
  - Gem: "Tieni la leppa. Non si sa mai."
  - Gem: "Né rossi né neri. Solo gente del Logudoro stanca di abbassare la testa. Come Amsicora contro Roma."
- **Ricompensa**: 200 €, 50 R, grado **Amigu**, telefono missioni.
- **Fallimento**: pacco distrutto (se il veicolo che lo trasporta esplode) o perso (raccolto da un Corvo che raggiunge la sua auto).

#### M1.2 – Orecchie al bar
- **Dà**: Gem / studio.
- **Sinossi**: Gem vuole sapere chi ha mandato i tre della stazione. Manda `{nome}` da Tonino, al Bar Sa Funtana. Tonino indica una berlina dei Corvos parcheggiata fuori: va pedinata fino al covo, senza farsi vedere.
- **Obiettivi**:
  1. `VAI(Bar Sa Funtana)` → `ENTRA(bar)` → `PARLA(Tonino)`.
  2. `RUBA(qualsiasi auto)` o usa la propria.
  3. `SEGUI(berlina Corvos, 15 m, 80 m)` da Ozieri a Chilivani (percorso: discesa verso San Nicola, statale per Chilivani).
  4. `VAI_A_PIEDI(recinzione Autorimessa Fadda)` → `FURTIVO(cortile, 30 s)`: guarda dentro (cutscene: Su Corvu che conta soldi).
  5. `VAI(studio)` → `PARLA(Gem)`.
- **Nemici**: 2 Corvos in berlina; 4 guardie fisse nel cortile (se ti vedono: `SCONFIGGI` facoltativo e 1 stella).
- **Dialoghi chiave**:
  - Tonino: "Ite b'at? (che c'è?) Un caffè o una domanda? Le domande costano di più."
  - Tonino: "Quelli bevono qui e non pagano mai. Mi', la berlina scura. Seguila, ma da lontano."
  - Gem: "Bastianu Fadda. Su Corvu. Allora il pacco non era il problema. Il problema siamo noi."
- **Ricompensa**: 250 €, 60 R. Sblocca il **Bar Sa Funtana** come punto soffiate (Tonino vende indizi sulle secondarie) e la secondaria **Consegne in Ape**.
- **Fallimento**: berlina persa (oltre 80 m per 10 s) o pedinamento scoperto (sotto 15 m per 5 s).

#### M1.3 – Ruote per la causa
- **Dà**: Gem (telefonata) → Giommaria Sanna / Officina Sanna, San Nicola.
- **Sinossi**: alla confraternita serve un mezzo che non sia intestato a nessuno. Giommaria sa dove trovarne uno: il pickup nuovo del deposito di Logudoro Sviluppo, a Chilivani. Va rubato e portato in officina senza graffi e senza carabinieri alle calcagna.
- **Obiettivi**:
  1. `VAI(Officina Sanna)` → `PARLA(Giommaria)`.
  2. `VAI(deposito Logudoro Sviluppo, zona industriale Chilivani)`.
  3. `FURTIVO(piazzale)` oppure `SCONFIGGI(2, guardiani)`.
  4. `RUBA(pickup grigio)` → parte l'allarme: 2 stelle.
  5. `FUGGI_STELLE()`.
  6. `CONSEGNA(pickup, Officina Sanna)` con salute veicolo ≥ 60%.
- **Nemici**: 2 guardiani, carabinieri (gazzelle). **Veicoli**: pickup grigio (bersaglio).
- **Dialoghi chiave**:
  - Giommaria: "Un pickup del Commendatore? Eja (sì), quello lo smonto volentieri. Ma me lo porti intero, eh."
  - Giommaria (consegna): "Sessanta per cento. Ho visto di peggio. L'ho fatto io, di peggio."
- **Ricompensa**: 400 €, 80 R. **Garage** all'Officina Sanna (1 posto), il **pickup grigio** riverniciato in regalo, secondaria **Furto su ordinazione**.
- **Fallimento**: pickup distrutto o consegnato sotto il 60% (Giommaria lo rifiuta: si riprova dal passo 2), consegna con stelle attive.

#### M1.4 – Il mercato
- **Dà**: Tonino (telefonata) / Piazza Carlo Alberto.
- **Sinossi**: giorno di mercato. I Corvos passano tra le bancarelle a "raccogliere il contributo". `{nome}` li caccia dalla piazza. Arriva il Maresciallo Satta: per lui sono tutti uguali.
- **Obiettivi**:
  1. `VAI(Piazza Carlo Alberto)`.
  2. `SCONFIGGI(6, Corvos, piazza)` in 2 ondate da 3 (la seconda arriva in berlina).
  3. Cutscene: arriva Satta. 2 stelle.
  4. `FUGGI_STELLE()` a piedi o in auto nel centro storico (vicoli stretti: le gazzelle non entrano).
  5. `VAI(studio)` → `PARLA(Gem)`.
- **Nemici**: 6 Corvos (pugni, bastoni). **Neutrali**: ambulanti (non vanno colpiti). **Veicoli**: 1 berlina Corvos.
- **Dialoghi chiave**:
  - Corvo: "Il Commendatore vi protegge. La protezione si paga."
  - Ambulante: "Bae! (vai!) Prima che tornino!"
  - Satta: "Non m'interessa chi ha cominciato. Finisce qui."
  - Gem: "Satta è uno onesto. È questo che lo rende pericoloso."
- **Ricompensa**: 500 €, 100 R, CZ Ozieri centro +10. Sblocca il negozio di vestiti **Bottega Su Filu** (fantasia) e la secondaria **Protezione negozi**.
- **Fallimento**: 3 ambulanti colpiti dal giocatore (Gem: "Così siamo come loro.").

#### M1.5 – Sotto Pont'Ezzu
- **Dà**: Gem / studio. **Notte**.
- **Sinossi**: Gem riunisce i primi fratelli sotto il ponte vecchio vicino a San Nicola per accogliere `{nome}`. Il giuramento viene interrotto: Su Corvu ha saputo della riunione. Bisogna tenere il ponte finché i fratelli scappano, poi sparire nel bosco.
- **Obiettivi**:
  1. `VAI(Pont'Ezzu)` → cutscene del giuramento (Gem incide con la leppa una tacca sul legno di una trave: "Una tacca per ogni fratello").
  2. Arrivano 2 berline e 1 pickup dei Corvos. `DIFENDI(ponte, 60 s)`: 8 Corvos in ondate.
  3. `BOSS(Su Corvu)` fino al 50% della vita → Su Corvu fugge (scriptato).
  4. `VAI_A_PIEDI(bosco lungo il fiume)` fino al casotto abbandonato (Rifugio 1), `TIMER(120 s)`, 2 Corvos con torcia che pattugliano.
  5. `PARLA(Gem)` nel casotto.
- **Alleati**: Gem e 2 fratelli AI (combattono nel passo 2). **Nemici**: 8 Corvos + Su Corvu.
- **Dialoghi chiave**:
  - Gem: "Qui sotto i nostri nonni si davano appuntamento quando non volevano orecchie in giro. Stanotte le orecchie ci sono."
  - Su Corvu: "Un tatuatore e un ragazzino. Il Commendatore si farà una risata."
  - Gem (casotto): "Benvenuto, fradile (fratello). Da stanotte non sei più solo."
- **Ricompensa**: 600 €, 150 R, grado **Fradile**. **Rifugio 1 – Casotto di Pont'Ezzu** (salvataggio, cura gratuita, cambio vestiti). Sblocca zone Atto 2 e garage a 2 posti.
- **Fallimento**: Gem KO (vita a zero) durante la difesa; visto dalle torce nel bosco per 3 s.

---

### ATTO 2 – SA CUMPANZIA
*Da Fradile a Fradile de Leppa. Reclutare la gente del Logudoro, una persona e un paese alla volta.*
Ordine: **M2.1–M2.4 in ordine libero**; M2.5 si apre dopo tutte e quattro; M2.6 chiude l'atto.
Tra una missione e l'altra Porcu chiama `{nome}` (voce al telefono, numero sconosciuto) per comprarlo: è solo colore, nessuna scelta.

#### M2.1 – Su pastore
- **Dà**: Gem (telefonata) / Ovile Mura, campagna tra Ozieri e Nughedu San Nicolò.
- **Sinossi**: Zio Peppino non vuole vendere i pascoli a Porcu. Stanotte qualcuno gli ha caricato metà gregge su un camion. `{nome}` insegue i ladri, riporta il bestiame e si guadagna un bicchiere di filu 'e ferru. Peppino accenna a "un'arma vecchia, più vecchia di Colt", ma non è ancora il momento.
- **Obiettivi**:
  1. `VAI(Ovile Mura)` → `PARLA(Zio Peppino)`.
  2. `INSEGUI(camion bestiame)` su strade di campagna verso Nughedu (2 pickup Corvos di scorta).
  3. Fermare il camion: speronalo finché si ferma (non può esplodere: ci sono le pecore). `SCONFIGGI(4, Corvos)`.
  4. `RUBA(camion)` → `CONSEGNA(camion, Ovile Mura)` guidando piano: se il camion supera 60 km/h per 5 s, le pecore si spaventano (avviso).
  5. `PARLA(Zio Peppino)`.
- **Nemici**: 4 Corvos, 2 pickup. **Veicoli**: camion bestiame (bersaglio).
- **Dialoghi chiave**:
  - Peppino: "Fizu meu (figlio mio), le pecore non votano e non vendono. Per questo il Commendatore le odia."
  - Peppino: "Piano col camion. Sono pecore, non sacchi di cemento."
  - Peppino: "Un giorno ti racconto di Broccu. Non oggi."
- **Ricompensa**: 700 €, 100 R, CZ Campagne +10. Peppino vende **pane carasau e formaggio** (cura piccola). Sblocca la secondaria **Abigeato da sventare**.
- **Fallimento**: camion perso; più di 5 avvisi "pecore spaventate".

#### M2.2 – Binari
- **Dà**: Tonino (soffiata) / Stazione di Ozieri-Chilivani.
- **Sinossi**: alla stazione di Chilivani il ferroviere Bainzu Cossu si rifiuta di firmare i permessi per lo scalo merci di Porcu. I Corvos sono venuti a "convincerlo" dentro il bar storico della stazione. `{nome}` li stende fra le colonne e insegue chi scappa con la cassa del bar.
- **Obiettivi**:
  1. `VAI(Stazione di Ozieri-Chilivani)` → `ENTRA(stazione, bar storico a volte)`.
  2. `SCONFIGGI(5, Corvos, interno)`: usa le colonne come copertura (i nemici con bastone si incastrano).
  3. Un Corvo fugge su un'Ape con la cassa. `INSEGUI(Ape)` nella zona industriale.
  4. `RACCOGLI(cassa)` → `CONSEGNA(cassa, bar della stazione)`.
  5. `PARLA(Bainzu)`.
- **Nemici**: 5 Corvos + 1 in fuga. **Veicoli**: Ape (bersaglio).
- **Dialoghi chiave**:
  - Bainzu: "Trent'anni di binari. Ho visto passare di tutto. Questi però non li ho visti arrivare."
  - `{nome}`: "Te li sei visti arrivare adesso."
  - Bainzu: "Ogni treno che si ferma per Porcu, lo saprete prima di lui."
- **Ricompensa**: 700 €, 120 R, CZ Chilivani +10. Interno stazione sempre aperto, Bainzu dà soffiate sui carichi (secondaria **Corriere dei binari**, variante di consegne).
- **Fallimento**: cassa persa (Ape oltre 200 m per 15 s).

#### M2.3 – Il ragazzo del kart
- **Dà**: Giommaria / Kartodromo.
- **Sinossi**: al kartodromo c'è un ragazzo che guida come un diavolo: Nanni Deiana. I Corvos hanno messo in pista un loro pilota per umiliarlo davanti a tutti e farlo lavorare per loro. `{nome}` corre al suo fianco, vince, e Nanni entra nella confraternita. Primo indizio: Nanni conosce già Su Corvu di nome.
- **Obiettivi**:
  1. `VAI(Kartodromo)` → `PARLA(Nanni)`.
  2. `GARA(circuito kartodromo, 3 giri, posizione 1)` contro 5 kart (2 dei Corvos speronano).
  3. Dopo la gara 3 Corvos aspettano Nanni al parcheggio: `SCONFIGGI(3)`.
  4. `SCORTA(Nanni in auto, Officina Sanna)`.
- **Nemici**: 2 kart aggressivi, 3 Corvos. **Alleato**: Nanni (in gara, sta 2° se vai bene). **Veicoli**: kart, auto sportiva gialla di Nanni.
- **Dialoghi chiave**:
  - Nanni: "Tu sei quello del pacco? Mi', a Chilivani non si parla d'altro."
  - Nanni: "Bastianu mi deve… cioè, gli devo. Lassa istare (lascia stare), roba vecchia."
  - Nanni: "Se c'è da guidare, ci sono. Per il resto… vediamo."
- **Ricompensa**: 800 €, 120 R. Sblocca secondaria **Gare al kartodromo**. Nanni diventa contatto telefonico (missioni di guida).
- **Fallimento**: arrivi oltre il 2° posto (se arrivi 2° la missione continua ma con −50% soldi); Nanni KO al passo 3.

#### M2.4 – L'acqua di Tula
- **Dà**: Gem (telefonata) / magazzino della cooperativa Terra de Tula, Tula.
- **Sinossi**: Porcu ha "affittato" una vecchia stazione di pompaggio vicino al Lago Coghinas e ha chiuso l'acqua ai campi della cooperativa. Senza acqua il mais muore e la gente vende. `{nome}` entra di notte, riapre le valvole e difende l'impianto finché l'acqua arriva ai campi.
- **Obiettivi**:
  1. `VAI(Tula, magazzino cooperativa)` → `PARLA(Tzia Mariangela)`.
  2. **Notte**. `VAI(stazione di pompaggio, sponda del Coghinas vicino alla diga)`.
  3. `FURTIVO(recinto, 4 guardie)` oppure combattimento (+1 stella).
  4. `RACCOGLI(chiave valvole)` dal casotto guardie → interagisci con 3 valvole (3 punti nella mappa dell'impianto).
  5. `DIFENDI(impianto, 90 s)`: arrivano 2 pickup Corvos.
  6. `PARLA(Tzia Mariangela)` al magazzino.
- **Nemici**: 4 guardie + 6 Corvos. **Veicoli**: 2 pickup.
- **Dialoghi chiave**:
  - Mariangela: "Qui il grano lo seminavano i romani. Non lo lascio seccare per un commendatore."
  - Guardia: "Chi va là? …Sarà stato un cinghiale."
  - Mariangela: "Da domani Tula sa come vi chiamate. E sa da che parte stare."
- **Ricompensa**: 1.000 €, 150 R, CZ Tula +15. Sblocca secondaria **Consegne per la cooperativa** (variante consegne in Ape).
- **Fallimento**: impianto conquistato (barra integrità a zero).

#### M2.5 – Il registro
- **Dà**: Tonino / Bar Sa Funtana.
- **Sinossi**: Tonino ha saputo che il ragionier Piras, il contabile di Porcu, porta ogni giovedì un registro dei prestiti da Ploaghe agli uffici di Ardara. Lì ci sono i nomi di tutti quelli strozzati da Porcu. `{nome}` blocca l'auto, prende il registro e decide come trattare Piras.
- **Obiettivi**:
  1. `ENTRA(Bar Sa Funtana)` → `PARLA(Tonino)`.
  2. `VAI(Ploaghe, punto d'attesa all'uscita del paese)`.
  3. `SEGUI(berlina di Piras + 1 berlina di scorta Corvos, 20 m, 100 m)` fino al tratto di campagna prima di Ardara.
  4. `INSEGUI(berlina di Piras)` → fermala (speronamento). La scorta attacca: `SCONFIGGI(4, Corvos)`.
  5. `RACCOGLI(registro)` → `SCELTA`:
     - **A "Vai a casa, ragioniere."** → Piras scappa a piedi. (Flag `piras_risparmiato = true`.)
     - **B "Prima mi dici dove stanno le altre carte."** → intimidazione verbale, Piras dà un indizio (cassaforte degli uffici di Chilivani, utile in M5.1: un passo furtivo in meno). (Flag `piras_risparmiato = false`.)
  6. `CONSEGNA(registro, studio)`.
- **Nemici**: 4 Corvos. **Veicoli**: berlina Piras, berlina scorta.
- **Dialoghi chiave**:
  - Piras: "Io faccio solo i conti! I conti non hanno colpe!"
  - `{nome}`: "I conti no. Chi li fa quadrare sì."
  - Gem (sfogliando): "Mezzo Logudoro è qui dentro. Anche gente che saluto ogni mattina."
- **Ricompensa**: 1.000 €, 150 R. Oggetto chiave **Dossier – parte 1: il registro dei prestiti**. CZ Ardara +10, Ploaghe +10.
- **Fallimento**: Piras raggiunge gli uffici di Ardara; registro distrutto (auto di Piras esplosa).

#### M2.6 – Sa festa
- **Dà**: Gem / studio. Si svolge allo **stadio comunale** di Ozieri.
- **Sinossi**: Gem organizza una festa popolare con musica e cena allo stadio: in realtà la prima assemblea aperta della confraternita. Porcu manda sabotatori a rovinarla (fumogeni, tagliagomme alle auto, un furgone per bloccare l'uscita). `{nome}` li trova tra la folla e li ferma. Alla fine Porcu chiama Gem in vivavoce: è guerra.
- **Obiettivi**:
  1. `VAI(stadio comunale)` → `PARLA(Gem)`.
  2. `RACCOGLI` 3 indizi (Tonino, Bainzu, Mariangela tra la folla ti indicano i sospetti).
  3. Trova e `SCONFIGGI(3, sabotatori)` prima che agiscano, `TIMER(180 s)`. Ogni sabotatore che agisce = −1 "festa" (3 vite).
  4. `INSEGUI(furgone)` che sta per bloccare l'uscita del parcheggio.
  5. Cutscene: discorso di Gem; telefonata di Porcu.
- **Nemici**: 3 sabotatori (fuggono se scoperti), 1 furgone con 2 Corvos. **Alleati**: tutti i reclutati presenti come NPC.
- **Dialoghi chiave**:
  - Gem (discorso): "Non vi chiedo di odiare nessuno. Vi chiedo di non avere più paura."
  - Porcu (vivavoce): "Bella festa, signor Butcher. Si goda la musica. Da domani si balla a modo mio."
  - Gem a `{nome}`: "Adesso sei Fradile de Leppa. Che vuol dire: quando taglia, sei tu a decidere dove."
- **Ricompensa**: 1.200 €, 200 R, grado **Fradile de Leppa**. Sblocca: **Armeria Sa Pedra** (fantasia, Chilivani), **controllo del territorio**, secondarie **Corse clandestine** e **Recupero crediti**, zone Mores ed Erula.
- **Fallimento**: festa a zero vite; furgone che chiude l'uscita.

---

### ATTO 3 – SOS CORVOS
*Da Fradile de Leppa a Mastru. I potenti rispondono. Arriva la Custodia, arriva il revolver.*
Ordine: **M3.1 e M3.2 in ordine libero**, poi M3.3 → M3.4 → M3.5 → M3.6.
Novità di gameplay: dall'inizio dell'atto i Corvos hanno pistole e partono gli **attacchi di rappresaglia** sulle zone (cap. 7).

#### M3.1 – Fuoco all'ovile
- **Dà**: Zio Peppino (telefonata urgente) / Ovile Mura.
- **Sinossi**: i Corvos hanno dato fuoco al fienile di Peppino. Bisogna aprire i recinti per salvare gli animali, spegnere l'incendio col pickup cisterna della cooperativa e inseguire gli incendiari nei campi.
- **Obiettivi**:
  1. `VAI(Ovile Mura)`, `TIMER(150 s)` dalla chiamata.
  2. Interagisci con 3 recinti (gli animali scappano nel pascolo).
  3. `RUBA(pickup cisterna, Tula)` se non già sul posto: in alternativa è parcheggiato all'ovile se hai fatto M2.4 (sempre vero in Atto 3).
  4. Avvicinati al fienile e tieni premuto "acqua" per 20 s complessivi (3 focolai).
  5. `INSEGUI(2 moto da cross)` nei campi di grano; fermale. `SCONFIGGI(2)`.
  6. `PARLA(Peppino)`.
- **Nemici**: 2 incendiari in moto, 3 Corvos di copertura con pistola. **Veicoli**: pickup cisterna, 2 moto da cross.
- **Dialoghi chiave**:
  - Peppino: "Il fieno si ricompra. Le bestie prima!"
  - Peppino (dopo): "Mio padre diceva che chi brucia il grano non ha mai avuto fame. Avevano ragione loro, i vecchi."
- **Ricompensa**: 1.000 €, 150 R, CZ Campagne +10. Moto da cross acquistabile da Giommaria.
- **Fallimento**: timer scaduto prima dei recinti; fienile distrutto (barra fuoco al 100%).

#### M3.2 – Posti di blocco
- **Dà**: Gem (telefonata) / ingressi di Ozieri.
- **Sinossi**: i Corvos hanno messo finti posti di blocco su tre strade d'accesso a Ozieri (da Chilivani, da San Nicola, dalla strada per Tula) e chiedono "il pedaggio". `{nome}` li smonta tutti e tre prima che arrivino i carabinieri a fare di tutta l'erba un fascio. Satta lo ferma alla fine, ma lo lascia andare.
- **Obiettivi**:
  1. `VAI(blocco A – strada per Chilivani)` → `SCONFIGGI(4)` e sfonda le transenne.
  2. `VAI(blocco B – ingresso San Nicola)` → idem.
  3. `VAI(blocco C – strada per Tula)` → idem. `TIMER(360 s)` complessivo.
  4. Cutscene con Satta (nessuna stella).
- **Nemici**: 12 Corvos (3 con pistola), 3 pickup. **Veicoli**: qualsiasi (consigliato pickup per sfondare).
- **Dialoghi chiave**:
  - Corvo: "Pedaggio, amico. Il Commendatore ha fatto le strade."
  - `{nome}`: "Le strade le ha fatte la Provincia."
  - Satta: "Io non scelgo colori, {nome}. Ma oggi la gente è arrivata a casa senza pagare. Per stavolta, sparisci."
- **Ricompensa**: 1.100 €, 150 R, CZ Ozieri centro +10, San Nicola +10. Satta diventa "ambiguo": le stelle scendono più in fretta del 20% nelle zone controllate dalla confraternita.
- **Fallimento**: timer scaduto.

#### M3.3 – Tonino
- **Dà**: telefonata di uno sconosciuto (un cliente del bar) / Ospedale Antonio Segni.
- **Sinossi**: Tonino è stato pestato dai Corvos per le sue soffiate. È all'Ospedale Antonio Segni, dimesso in fretta perché i Corvos girano nel parcheggio. `{nome}` lo porta via e lo accompagna nella casa sicura di San Nicola, inseguito.
- **Obiettivi**:
  1. `VAI(Ospedale Antonio Segni)`.
  2. `SCONFIGGI(4, Corvos, parcheggio)`.
  3. `PARLA(Tonino)` all'ingresso → sale in auto.
  4. `SCORTA(Tonino, casa sicura di San Nicola)`: 2 berline Corvos inseguono. Guida dolce: ogni urto forte toglie salute a Tonino.
  5. `FUGGI_STELLE()` se attive prima di entrare.
- **Nemici**: 4 Corvos + 2 berline (6 Corvos con pistole). **Alleato**: Tonino (barra salute).
- **Dialoghi chiave**:
  - Tonino: "Mi hanno rotto due costole e il juke-box. Il juke-box non glielo perdono."
  - Tonino: "Piano sulle buche, {nome}! Questa strada era meglio quando c'erano i carri."
- **Ricompensa**: 1.200 €, 180 R. Sblocca **Casa sicura di San Nicola** (punto di cura e salvataggio, senza garage). Durante l'Atto 3 le soffiate di Tonino si prendono lì.
- **Fallimento**: Tonino muore (salute a zero).

#### M3.4 – Il treno della Custodia
- **Dà**: Bainzu (telefonata) / Stazione di Ozieri-Chilivani, scalo merci.
- **Sinossi**: Bainzu avvisa che sta arrivando un treno merci con un carico per Porcu: furgoni e attrezzatura della Custodia Servizi, i mercenari di fuori. Prima scontro con la nuova fazione. `{nome}` ruba il furgone dell'equipaggiamento e lo porta da Giommaria.
- **Obiettivi**:
  1. `VAI(scalo merci Chilivani)` → `PARLA(Bainzu)`.
  2. `FURTIVO(scalo, 60 s)` fino al vagone (6 uomini della Custodia, coni visivi).
  3. `RUBA(furgone nero)` → allarme, 3 stelle (la Custodia chiama anche i carabinieri).
  4. `INSEGUI` inverso: 2 furgoni Custodia ti inseguono. Distruggili o seminali.
  5. `FUGGI_STELLE()` → `CONSEGNA(furgone, Officina Sanna)`.
- **Nemici**: 6 Custodia (resistenti, pistole), 2 furgoni neri. **Veicoli**: furgone nero blindato leggero.
- **Dialoghi chiave**:
  - Bainzu: "Quelli non sono di qui. Non hanno salutato nemmeno il capostazione."
  - Custodia (radio): "Bersaglio sul furgone. Nessuna pietà per i locali."
  - Giommaria: "Furgone blindato. Bello. Lo uso per portare il pane, così almeno non me lo rubano."
- **Ricompensa**: 1.500 €, 200 R. **Furgone blindato** nel garage. Munizioni pistola ×60. Sblocca la **doppietta** in Armeria.
- **Fallimento**: furgone distrutto; visto nel passo 2 prima di raggiungere il vagone (si riparte dal passo 2).

#### M3.5 – Il revolver di Broccu
- **Dà**: Zio Peppino / Ovile Mura.
- **Sinossi**: Peppino decide che è il momento. Racconta di Francesco Antonio Broccu, l'artigiano di Gadoni che nel 1833 fece un revolver prima che Colt lo brevettasse nel 1836, e che non lo brevettò mai; nel 1843 lo mostrò al re Carlo Alberto. La leggenda di famiglia Mura dice che un secondo esemplare passò di mano in mano fino a loro, nascosto in una grotta nel bosco. I Corvos seguono Peppino. Il bosco va attraversato a piedi, tra cinghiali e inseguitori.
- **Obiettivi**:
  1. `PARLA(Peppino)` (cutscene del racconto, 4 schermate con illustrazioni).
  2. `SCORTA(Peppino, a piedi, limitare del bosco)`.
  3. `VAI_A_PIEDI(grotta nel bosco)`: sentiero con 3 attacchi di cinghiale (`SCONFIGGI(3, cinghiali)`).
  4. `RACCOGLI(cassetta di legno)` → cutscene del revolver.
  5. 6 Corvos entrano nel bosco: `SCONFIGGI(6)` col revolver (munizioni infinite per questa sola missione).
  6. `SCORTA(Peppino, Ovile Mura)`.
- **Nemici**: 3 cinghiali, 6 Corvos. **Alleato**: Peppino (lento, barra salute).
- **Dialoghi chiave**:
  - Peppino: "Broccu non l'ha mai brevettato. Diceva che le cose belle non si chiudono in un cassetto. Infatti noi l'abbiamo chiuso in una cassetta."
  - Peppino: "Non è per sparare a tutti. È per ricordarti che anche noi abbiamo inventato qualcosa prima degli altri."
  - Gem (telefono, dopo): "Mastru, adesso. Hai gente da guidare. Usala bene."
- **Ricompensa**: 1.500 €, 250 R, grado **Mastru**. **Revolver di Broccu** (arma leggendaria, cap. 6.2). **Rifugio 2 – Ovile Mura** (salvataggio, cura, garage 2 posti, armadio). Comando fratelli AI (1-2 al seguito).
- **Fallimento**: Peppino KO.

#### M3.6 – La bisca
- **Dà**: Tonino / casa sicura di San Nicola.
- **Sinossi**: a Mores, dietro una finta sala da biliardo, Porcu gestisce il Circolo Sa Mesa, una bisca dove si indebitano ragazzi e padri di famiglia. Lì c'è il secondo registro: i debiti di gioco usati per ricattare. `{nome}` fa irruzione con Nanni alla guida. Indizio del tradimento: Nanni si offre di "mettere al sicuro" il registro e, quando lo riconsegna, manca una pagina.
- **Obiettivi**:
  1. `VAI(Mores, Circolo Sa Mesa)` con Nanni come autista (Nanni guida, tu sei passeggero: sequenza di arrivo).
  2. `ENTRA(circolo)` (interno nuovo: sala biliardo + retro).
  3. `SCONFIGGI(8, Corvos)` nella sala, poi `BOSS(gestore, "Su Mannu")`.
  4. `RACCOGLI(registro dei debiti)` dalla cassaforte del retro (minigioco combinazione: 3 cifre trovate su un biglietto nella sala).
  5. Fuori arrivano 2 furgoni della Custodia: `FUGGI_STELLE()` con Nanni al volante (tu spari dal finestrino col revolver).
  6. `PARLA(Gem)` allo studio. Nanni consegna il registro (dialogo con indizio).
- **Nemici**: 8 Corvos, Su Mannu (boss, pugni pesanti), 2 furgoni Custodia. **Alleato**: Nanni (autista).
- **Dialoghi chiave**:
  - Nanni (in auto, nervoso): "Ci entro io per primo? …No, meglio tu. Io tengo il motore acceso."
  - Su Mannu: "Qui dentro il banco vince sempre."
  - `{nome}`: "Oggi il banco chiude."
  - Gem (sfogliando): "Strano. La pagina 14 è strappata." Nanni: "Sarà stato nella fuga. Mi', che botte, eh?"
- **Ricompensa**: 2.000 €, 200 R. **Dossier – parte 2: il registro della bisca**. CZ Mores +20. Il Circolo Sa Mesa chiude per sempre (diventa luogo vuoto in mappa).
- **Fallimento**: registro non preso prima che la Custodia entri (`TIMER(120 s)` dai passi 3-4).
- **Nota sviluppo**: flag `pagina_strappata = true`. In M4.4 la pagina viene ritrovata nell'auto di Nanni.

---

### ATTO 4 – SU TRAITORE
*Da Mastru a Bratzu Destru. Il colpo arriva da dentro. Gem sparisce, e `{nome}` deve tenere in piedi la confraternita.*
Ordine: lineare.
Durante l'atto: il negozio dei tatuaggi resta chiuso da M4.2 a M4.5 (cartello "Chiuso per lavori – Luca"). Le soffiate arrivano da Tonino e Bainzu.

#### M4.1 – La soffiata
- **Dà**: Nanni (telefonata) / Kartodromo.
- **Sinossi**: Nanni dice di aver saputo che stanotte i Corvos scaricano armi dietro il kartodromo. Gem è in studio con un cliente e manda `{nome}` con due fratelli. È una trappola: nessun carico, solo Corvos e Custodia ad aspettarli.
- **Obiettivi**:
  1. **Notte**. `VAI(Kartodromo, parcheggio)` → incontro con Nanni.
  2. Nanni "va a controllare il retro" e sparisce. Cutscene: fari che si accendono da tutti i lati.
  3. `SCONFIGGI(10, Corvos + Custodia)` con i 2 fratelli AI, in 2 ondate.
  4. `FUGGI_STELLE()` (4 stelle: Porcu ha avvisato anche i carabinieri).
  5. Chiama Gem: non risponde.
- **Nemici**: 6 Corvos, 4 Custodia, 3 auto. **Alleati**: 2 fratelli AI (se ne muore uno: −50 R, non fallimento).
- **Dialoghi chiave**:
  - Nanni: "Tutto tranquillo, {nome}. Aspettate qui, guardo dietro."
  - Fratello AI: "{nome}… qui non c'è nessun carico. Ci siamo solo noi."
  - (Telefono) Segreteria di Gem: "Sono Gem. Se è per un tatuaggio, lascia un messaggio. Se è per altro, sai dove trovarmi."
- **Ricompensa**: 1.500 €, 200 R.
- **Fallimento**: protagonista KO o arrestato.

#### M4.2 – Fumo in piazzetta
- **Dà**: Luca (telefonata) / Podere 173 Tattoo, Piazzetta Mannu.
- **Sinossi**: mentre `{nome}` era al kartodromo, i Corvos hanno attaccato lo studio. Luca ha fatto uscire i clienti dal retro e chiama `{nome}`. In piazzetta c'è fumo e ci sono ancora Corvos. Gem non c'è più: l'hanno portato via.
- **Obiettivi**:
  1. `VAI(Piazzetta F. I. Mannu)`, `TIMER(120 s)`.
  2. `SCONFIGGI(6, Corvos, piazzetta)`.
  3. `ENTRA(studio)` (variante interna: fumo leggero, mobili rovesciati, nessun ferito in scena).
  4. `RACCOGLI(telefono di Gem)` sul pavimento: ultimo messaggio da un numero sconosciuto.
  5. `PARLA(Luca)` all'esterno.
- **Nemici**: 6 Corvos. **Alleato neutrale**: Luca (non combatte, resta all'esterno al sicuro).
- **Dialoghi chiave**:
  - Luca: "{nome}! Ho fatto uscire tutti dal retro. Gem no… lui è rimasto per farci passare."
  - Luca: "Erano in tanti. L'hanno caricato su un furgone grigio."
  - Messaggio sul telefono di Gem: "Il tuo ragazzo è stato puntuale. Il tuo amico pilota anche di più."
  - `{nome}`: "Nanni."
- **Ricompensa**: 0 €, 250 R. Flag `nanni_scoperto = true`. Luca dice che terrà lo studio pronto per quando Gem torna.
- **Fallimento**: timer scaduto.

#### M4.3 – Lo sgombero
- **Dà**: Tonino / casa sicura di San Nicola.
- **Sinossi**: Nanni conosceva il casotto di Pont'Ezzu. Lì dormono quattro fratelli e ci sono le scorte. I Corvos stanno arrivando. `{nome}` li carica sul furgone blindato e li porta all'ovile di Peppino, sotto inseguimento.
- **Obiettivi**:
  1. `VAI(Officina Sanna)` → `RUBA(furgone blindato)` (è il tuo).
  2. `VAI(Rifugio 1, Pont'Ezzu)`, `TIMER(150 s)`.
  3. `DIFENDI(casotto, 45 s)` mentre i 4 fratelli caricano le casse.
  4. `SCORTA(furgone con fratelli, Ovile Mura)`: 3 berline Corvos + 1 furgone Custodia inseguono.
  5. `PARLA(Peppino)`.
- **Nemici**: 8 Corvos, 1 furgone Custodia. **Alleati**: 4 fratelli AI.
- **Dialoghi chiave**:
  - Fratello: "Le casse le portiamo tutte?" `{nome}`: "Le casse no. Voi sì."
  - Peppino: "Qui c'è posto per tutti. Le pecore si stringeranno."
- **Ricompensa**: 1.500 €, 250 R. Il **Rifugio 1 viene perso** (diventa zona Corvos fino a M5.2). L'Ovile Mura diventa sede della confraternita.
- **Fallimento**: furgone distrutto; il timer del passo 2 scade (i fratelli vengono catturati).

#### M4.4 – Sa fuga de Nanni
- **Dà**: Bainzu (telefonata) / vecchia stazione di Ozieri.
- **Sinossi**: Bainzu ha visto l'auto gialla di Nanni nascosta alla vecchia stazione di Ozieri. Nanni scappa appena vede `{nome}`. Lungo inseguimento fino alla diga del Coghinas. Lì Nanni si ferma: non ha più strada. Racconta del debito e del ricatto. Sa dove tengono Gem. `{nome}` decide cosa farne.
- **Obiettivi**:
  1. `VAI(vecchia stazione di Ozieri)`.
  2. `INSEGUI(auto sportiva gialla)` Ozieri → Chilivani → strada per Tula → diga del Lago Coghinas. Nanni guida bene: è lungo e veloce. 2 berline Corvos provano a coprirlo.
  3. Alla diga: `VAI_A_PIEDI(centro della diga)` → `PARLA(Nanni)`.
  4. `RACCOGLI(pagina 14)` dall'auto di Nanni: c'è il suo nome, debito 18.000 €.
  5. `SCELTA`:
     - **A "Perdonalo"**: "Vattene. Ma da oggi i tuoi debiti li paghi con noi, lavorando." → Nanni torna in M5.3 come autista. (Flag `nanni = perdonato`.)
     - **B "Consegnalo a Satta"**: `{nome}` chiama il maresciallo, Nanni testimonierà sul ricatto. → In M5.4 Satta arriva con le prove pronte. (Flag `nanni = consegnato`.)
  6. In entrambi i casi Nanni rivela: Gem è all'Autorimessa Fadda.
- **Nemici**: 2 berline Corvos (4 uomini). **Veicoli**: auto sportiva gialla di Nanni (con scelta A diventa tua nel garage).
- **Dialoghi chiave**:
  - Nanni: "Diciottomila euro, {nome}. Volevano la casa di mia madre."
  - `{nome}`: "Bastava dirlo. A Gem. A me."
  - Nanni: "Lo so. È questo il problema: lo sapevo."
  - (B) Satta: "Una volta tanto, qualcuno mi porta un testimone invece di un incidente."
- **Ricompensa**: 1.500 €, 300 R. A: **auto sportiva gialla**. B: Satta diventa **alleato informale** (stelle −1 automatica una volta per missione nell'Atto 5).
- **Fallimento**: Nanni perso (oltre 300 m per 20 s).

#### M4.5 – Riportare a casa Gem
- **Dà**: automatica dopo M4.4 / Ovile Mura.
- **Sinossi**: assalto all'Autorimessa Fadda nella zona industriale di Chilivani. Con i fratelli e Giommaria al volante di un camion per sfondare il cancello, `{nome}` entra, libera Gem e affronta Su Corvu, che riesce di nuovo a scappare. Gem, ferito ma ironico, nomina `{nome}` suo braccio destro.
- **Obiettivi**:
  1. `PARLA(Peppino, fratelli)` all'ovile: scegli 3 fratelli AI.
  2. `VAI(punto di raccolta, zona industriale Chilivani)`.
  3. Cutscene: Giommaria sfonda il cancello col camion.
  4. `SCONFIGGI(12, Corvos + Custodia, cortile)`.
  5. `ENTRA(Autorimessa Fadda)` (interno nuovo: officina-garage su due livelli).
  6. `BOSS(Su Corvu)`: leppa contro leppa; a 30% di vita fugge da una porta posteriore su un'auto (scriptato).
  7. `PARLA(Gem)` → `SCORTA(Gem, Ovile Mura)` in auto; 2 furgoni Custodia inseguono.
- **Nemici**: 8 Corvos, 4 Custodia, Su Corvu, 2 furgoni. **Alleati**: 3 fratelli AI, Giommaria (cutscene).
- **Dialoghi chiave**:
  - Su Corvu: "Il tatuatore te lo ridò a pezzi, così lo ricuci tu."
  - Gem (legato, a Su Corvu): "Bastianu, hai sempre avuto un pessimo gusto per l'arredamento."
  - Gem (all'ovile): "Mi hai tirato fuori tu. Da oggi sei il mio bratzu destru (braccio destro). Non è un titolo: è un peso. Portiamolo in due."
- **Ricompensa**: 2.500 €, 350 R, grado **Bratzu Destru**. **Rifugio 3 – Magazzino della vecchia stazione di Ozieri** (salvataggio, garage 4 posti, armeria interna con sconto 20%). 3 fratelli AI al seguito. Lo studio riapre (negozio tatuaggi di nuovo attivo, Luca: "Sapevo che tornava. Ho tenuto pronta la sua sedia.").
- **Fallimento**: Gem KO durante la scorta; tutti i fratelli KO nel passo 4.

---

### ATTO 5 – CHIE MÒVET SOS FILOS
*`{nome}` guida al fianco di Gem. Dietro Porcu c'è qualcun altro. La guerra si vince con la verità, non con le pallottole.*
Ordine: M5.1 → M5.2 → M5.3 → M5.4 → M5.5. Requisito aggiuntivo per M5.2: **almeno 5 zone su 9 sotto controllo della confraternita** (cap. 7).
All'inizio dell'atto Giommaria regala il **Pickup de Amsicora** (pickup con piastre saldate, paraurti rinforzato, +60% resistenza).

#### M5.1 – La cassaforte
- **Dà**: Gem / Rifugio 3.
- **Sinossi**: i due registri dicono chi soffre, non chi comanda. Le prove vere sono nella cassaforte degli uffici di Logudoro Sviluppo, a Chilivani. Infiltrazione notturna. Dentro, `{nome}` trova le lettere del Consorzio Tirrenia Futura: Porcu sta comprando il Logudoro per rivenderlo, acqua del Coghinas compresa.
- **Obiettivi**:
  1. **Notte**. `VAI(uffici Logudoro Sviluppo, zona industriale Chilivani)`.
  2. `FURTIVO(perimetro)`: 4 guardie Custodia + 2 telecamere (coni fissi).
  3. `ENTRA(uffici)` (interno: corridoio, 3 stanze, ufficio di Porcu).
  4. `RACCOGLI(chiave)` dalla scrivania del vice (stanza 2). Se `piras_risparmiato = false`, la combinazione è già nota e questo passo si salta.
  5. `RACCOGLI(lettere del Consorzio)` dalla cassaforte.
  6. Allarme all'uscita (scriptato): `FUGGI_STELLE()` (3 stelle) + 2 furgoni Custodia.
  7. `CONSEGNA(lettere, Rifugio 3)`.
- **Nemici**: 4 + 4 Custodia, 2 furgoni.
- **Dialoghi chiave**:
  - Lettera (letta da `{nome}`): "…il territorio sarà consegnato libero da vincoli e da resistenze locali…"
  - Gem: "Libero da resistenze. Siamo noi, le resistenze. Che onore."
  - Gem: "Porcu è il coltello. Chi muove i fili sta molto più lontano. Ma il coltello lo togliamo adesso."
- **Ricompensa**: 3.000 €, 300 R. **Dossier – parte 3: le lettere del Consorzio** (dossier completo).
- **Fallimento**: visto durante il passo 2-5 oltre 3 s (si riparte dal passo 2).

#### M5.2 – Il popolo in piazza
- **Dà**: Tzia Mariangela / Piazza Carlo Alberto.
- **Sinossi**: Gem e Mariangela convocano tutto il Logudoro in Piazza Carlo Alberto per leggere il dossier ad alta voce. Porcu manda la Custodia a disperdere l'assemblea. La gente non se ne va. `{nome}` deve tenere la piazza, liberare il casotto di Pont'Ezzu e riportare i fratelli in centro.
- **Obiettivi**:
  1. `VAI(Piazza Carlo Alberto)` → `PARLA(Gem)`.
  2. `DIFENDI(piazza, 180 s)`: 3 ondate Custodia + Corvos. La folla (NPC) va protetta: barra "coraggio della piazza".
  3. Cutscene: Gem legge il dossier. Tra la folla ci sono, se le loro missioni sono andate bene, Tonino, Bainzu, Peppino, Giommaria, Luca (alla finestra dello studio, non in piazza).
  4. `VAI(Pont'Ezzu)` → `SCONFIGGI(8, Corvos)` → il Rifugio 1 torna alla confraternita.
- **Nemici**: 15 Custodia + 6 Corvos in ondate, poi 8 Corvos a Pont'Ezzu. **Alleati**: 3 fratelli AI + 4 fratelli fissi in piazza.
- **Dialoghi chiave**:
  - Mariangela: "Ventidue secoli fa c'erano i romani. Oggi ci sono i commendatori. Noi siamo ancora qui."
  - Comandante Custodia: "Sgomberate. Ordine del proprietario."
  - Gem: "Questa piazza non ha proprietario."
- **Ricompensa**: 3.000 €, 350 R, +15 CZ in tutte le zone. Rifugio 1 riconquistato.
- **Fallimento**: barra "coraggio della piazza" a zero (la gente scappa).

#### M5.3 – L'ultima corsa de Su Corvu
- **Dà**: Su Corvu stesso (messaggio di sfida) / Ippodromo di Chilivani.
- **Sinossi**: Su Corvu, abbandonato da Porcu dopo il dossier, sfida `{nome}` all'ippodromo di Chilivani: una corsa in auto sulla pista, poi la resa dei conti a piedi. Se Nanni è stato perdonato, corre al fianco di `{nome}` e blocca uno dei piloti dei Corvos.
- **Obiettivi**:
  1. `VAI(Ippodromo di Chilivani)`.
  2. `GARA(pista ippodromo, 3 giri, posizione 1)` contro Su Corvu e 2 Corvos (speronano). Se `nanni = perdonato`: Nanni corre come quarto e blocca uno dei due Corvos.
  3. `BOSS(Su Corvu)` a piedi sulla pista: fasi leppa (100-50%), poi bastone e calci (50-0%).
  4. `SCELTA` (Su Corvu a terra, si arrende):
     - **A "Vattene dal Logudoro."** → esce di scena, non torna. 
     - **B "Aspetta Satta."** → arrestato. Le stelle in tutto il gioco scendono di un altro 10%.
     (Uccidere Su Corvu non è un'opzione: Gem al telefono "Chi si arrende torna a casa. Anche lui. Soprattutto lui.")
- **Nemici**: Su Corvu (boss finale di fazione), 2 Corvos piloti, 6 Corvos a bordo pista.
- **Dialoghi chiave**:
  - Su Corvu: "Il Commendatore mi ha venduto. Almeno io te lo dico in faccia: ti odio."
  - `{nome}`: "Almeno sei onesto. È un inizio."
  - Su Corvu (a terra): "Ite cheres? (che vuoi?) Finiscila."
  - `{nome}`: "No. Noi non siamo voi."
- **Ricompensa**: 4.000 €, 400 R. I **Corvos sono sciolti**: niente più eventi Corvos (restano solo Custodia e, nell'endgame, i "Corvos sciolti"). Giubbotto di Su Corvu come vestito (cosmetico, con la piuma tolta).
- **Fallimento**: oltre il 2° posto in gara; protagonista KO.

#### M5.4 – La diga
- **Dà**: Gem / Rifugio 3.
- **Sinossi**: Porcu, con il dossier ormai in piazza, prova a scappare: un elicottero del Consorzio lo aspetta alla diga del Lago Coghinas. `{nome}` e Gem lo inseguono col Pickup de Amsicora, attraversando la Tenuta Porcu al Lago Lerno dove Porcu cerca di distruggere gli ultimi documenti. Alla diga l'elicottero non atterra: il Consorzio lo ha scaricato. Porcu resta solo. Scelta finale.
- **Obiettivi**:
  1. `VAI(Tenuta Porcu, Lago Lerno)` col Pickup de Amsicora, Gem a bordo.
  2. `SCONFIGGI(10, Custodia, tenuta)` → `RACCOGLI(documenti mezzi bruciati)` (bonus finale, facoltativo).
  3. `INSEGUI(berlina di Porcu)` dalla tenuta alla diga del Coghinas, attraversando Ozieri (lungo, scenografico: passa sotto la Cattedrale e per Piazza Carlo Alberto). 3 furgoni Custodia di scorta.
  4. Alla diga: `VAI_A_PIEDI(Porcu)`; cutscene: l'elicottero gira e se ne va.
  5. `SCELTA FINALE` (vedi cap. 8).
- **Nemici**: 10 + 6 Custodia, 3 furgoni. **Alleato**: Gem (spara dal pickup durante l'inseguimento).
- **Dialoghi chiave**:
  - Porcu: "Io ho dato lavoro a questo paese!"
  - Gem: "Hai dato debiti. Il lavoro ce lo siamo sempre presi da soli."
  - Porcu (guardando l'elicottero andare via): "…Mi hanno lasciato qui. Come un pastore."
  - `{nome}`: "Benvenuto nel Logudoro, Commendatore."
- **Ricompensa**: 5.000 € + bonus finale 10.000 €, 500 R. Esito in base alla scelta (cap. 8).
- **Fallimento**: Porcu raggiunge la diga prima di te con più di 30 s di vantaggio (fugge: si riparte dal passo 3); Gem KO.

#### M5.5 – Sa rinascita *(epilogo)*
- **Dà**: automatica / Piazza Carlo Alberto → Cattedrale dell'Immacolata.
- **Sinossi**: una settimana dopo. Festa in piazza. Il dossier ha fatto il giro dell'isola. `{nome}` cammina libero tra la gente che lo saluta. Ultima scena in studio: Gem prepara la macchinetta e chiede a `{nome}` dove vuole il primo tatuaggio della confraternita. Titoli di coda.
- **Obiettivi**:
  1. `VAI_A_PIEDI(Piazza Carlo Alberto)`: `PARLA` facoltativo con tutti gli alleati (ognuno ha una battuta finale che dipende dai flag).
  2. `VAI_A_PIEDI(Cattedrale dell'Immacolata)`: cutscene panoramica di Ozieri sugli otto colli.
  3. `ENTRA(studio)` → `PARLA(Gem)` → scegli zona del corpo per il tatuaggio **"Sa Leppa de Amsicora"** (gratis, cosmetico unico).
  4. Titoli di coda.
- **Dialoghi chiave**:
  - Tonino: "Il juke-box l'ho ricomprato. La prima canzone la scegli tu."
  - Luca: "Finalmente un cliente che non scappa a metà seduta."
  - Gem: "Amsicora ha perso contro Roma. Noi abbiamo vinto contro un commendatore. È poco? È un inizio."
- **Ricompensa**: tatuaggio esclusivo, titolo "Eroe del Logudoro" nel profilo, apertura **endgame** (cap. 8.3).
- **Fallimento**: nessuno.

---

## 4. Missioni secondarie ripetibili

### 4.1 Regole comuni di generazione
- Ogni tipo ha un **datore** (dove si prende) oppure un **telefono** (arriva come messaggio).
- **Massimo 3 secondarie attive in mappa** contemporaneamente, di tipi diversi. Una nuova ne compare ogni **3-5 minuti di gioco** finché il limite non è pieno.
- **Cooldown per tipo**: dopo il completamento, lo stesso tipo torna disponibile dopo 4 minuti (8 se fallita).
- **Difficoltà** 1-3, calcolata così: `difficoltà = min(3, atto_corrente - 1 + (zona controllata dai Corvos ? 1 : 0))`, minimo 1.
- **Ricompensa** = `base × moltiplicatore difficoltà (1 / 1,6 / 2,4)` + **bonus tempo** (se dentro il tempo "ottimo": +25%).
- **Rispetto**: +10 / +20 / +35 in base alla difficoltà. **Controllo zona**: +2 / +3 / +5 nella zona dove si conclude.
- Fallimento: nessuna perdita di soldi, −5 R, cooldown 8 minuti.
- Le secondarie non partono durante una missione principale.

### 4.2 Tipi

#### S1 – Consegne in Ape
- **Sblocco**: M1.2. **Datore**: Tonino (Bar Sa Funtana) o messaggio.
- **Generazione**: Ape parcheggiata vicino al bar; 1-3 consegne in sequenza verso indirizzi casuali entro 1-6 km (centro storico, San Nicola, Chilivani). Tempo = `distanza / 25 km/h × 1,3`.
- **Regola speciale**: barra "carico" (cassette di frutta, bombole, pane); ogni urto forte −10%. Sotto il 50% = fallita.
- **Base**: 60 € a consegna. **Varianti**: notte (+30%), pioggia (Ape scivola, +20%).

#### S2 – Taxi del Logudoro
- **Sblocco**: M1.1. **Avvio**: in qualsiasi auto a 4 posti, tasto "Taxi".
- **Generazione**: passeggeri con icona nei centri abitati; destinazione in un altro paese o luogo noto (ospedale, stazione, ippodromo, lago). Tempo in base alla distanza.
- **Base**: 8 € per km + mancia (0-30 €) in base a guida pulita. Serie di 5 corse senza errori: bonus 150 €.
- **Battute** dei passeggeri: commenti su Porcu, sulle feste, sulla confraternita (cambiano in base all'atto).

#### S3 – Furto su ordinazione
- **Sblocco**: M1.3. **Datore**: Giommaria (bacheca in officina).
- **Generazione**: lista di 3 veicoli (tipo + colore) da trovare in mappa. Spawn garantito di almeno 1 esemplare per tipo in parcheggi casuali delle zone sbloccate.
- **Regola**: consegna con salute ≥ 70% e senza stelle. Ogni veicolo consegnato paga subito; tutti e 3 = bonus.
- **Base**: Ape 120, Panda 180, berlina 300, furgone 350, pickup 450, gazzella dei carabinieri 900 (3 stelle automatiche). Bonus lista completa: 400 €.

#### S4 – Protezione negozi
- **Sblocco**: M1.4. **Datore**: telefono (Tonino).
- **Generazione**: un negozio di fantasia in una zona non controllata dalla confraternita viene taglieggiato. Nomi da una lista (es. Panificio Su Furru, Ferramenta Logudoro, Fruttivendolo Sa Corte, Macelleria Sos Pastores, Edicola Sa Pinna). Mai nomi reali.
- **Obiettivo**: arrivare entro 120 s, `SCONFIGGI(3-6)`. A difficoltà 3 uno fugge in auto: `INSEGUI`.
- **Base**: 150 €. Il negozio diventa "protetto" per 20 minuti: sconto 10% se ha merce vendibile.

#### S5 – Abigeato da sventare
- **Sblocco**: M2.1. **Datore**: Zio Peppino o messaggio di un pastore.
- **Generazione**: un pascolo casuale (campagne di Ozieri, Nughedu, Ardara, Mores) segnala bestiame caricato su un camion. Il camion parte con 30-60 s di vantaggio.
- **Obiettivo**: `INSEGUI(camion)`, fermalo senza distruggerlo, `SCONFIGGI(2-5)`, riporta il camion al pascolo.
- **Base**: 200 €. Bonus +50 € se nessun animale perso.

#### S6 – Battuta al cinghiale
- **Sblocco**: M3.5 (o doppietta comprata). **Datore**: Zio Peppino.
- **Generazione**: i cinghiali stanno devastando un campo di mais o grano. Area bosco/campo con 3-8 cinghiali. **Solo a piedi** nei boschi.
- **Obiettivo**: abbatterne N entro il tempo; a difficoltà 3 c'è un **Sirbone Mannu** (cinghiale enorme, 3× vita, carica).
- **Base**: 40 € a cinghiale; Sirbone Mannu 300 €. Le zanne del Sirbone Mannu sbloccano un ciondolo (cosmetico).
- **Nota**: nessuna scena di macellazione; i cinghiali "cadono e spariscono".

#### S7 – Corse clandestine
- **Sblocco**: M2.6. **Datore**: Nanni (Atto 2-3); dopo M4.4 un pilota di fantasia, "Efis Chessa".
- **Generazione**: **notte**, percorso punto-punto tra due paesi (es. San Nicola → Tula, Chilivani → Ardara, Ozieri → Mores) con 6-12 checkpoint. 3-5 avversari.
- **Regola**: si **scommette** 100-1.000 € prima della partenza. Vittoria = puntata × 2. Durante la corsa può apparire un posto di blocco dei carabinieri (1 stella a chi ci passa).
- **Base senza puntata**: 250 € al primo posto.

#### S8 – Gare al kartodromo
- **Sblocco**: M2.3. **Datore**: Kartodromo (cartello).
- **Modalità**: Gara (5 avversari, 3-5 giri), Giro secco (contro il record), Eliminazione (ultimo eliminato a ogni giro).
- **Base**: 1° 300 €, 2° 120 €, 3° 50 €. Battere tutti i record: tuta da pilota (vestito) + kart nel garage.

#### S9 – Restituzioni (recupero crediti)
- **Sblocco**: M2.6. **Datore**: Gem / studio (dopo M4.2 al Rifugio 3).
- **Idea**: è il "recupero crediti" al contrario. Un esattore di Porcu ha estorto soldi a una famiglia; `{nome}` li recupera e li **restituisce**.
- **Generazione**: esattore in un luogo casuale (bar di fantasia, parcheggio, campagna). Se ti vede, scappa in auto.
- **Obiettivo**: `INSEGUI` o `SCONFIGGI` → `RACCOGLI(busta)` → `CONSEGNA(busta, casa della famiglia)`.
- **Base**: la confraternita trattiene il 20%: 150-500 € per te; +5 CZ extra nella zona della famiglia.

#### S10 – Corriere dei binari
- **Sblocco**: M2.2. **Datore**: Bainzu (Stazione di Ozieri-Chilivani).
- **Generazione**: un carico per Porcu arriva allo scalo merci. Va dirottato: `RUBA(furgone)` → consegna alla cooperativa di Tula o all'officina. Da Atto 3 il carico è scortato dalla Custodia.
- **Base**: 300 €.

#### S11 – Consegne per la cooperativa
- **Sblocco**: M2.4. **Datore**: Tzia Mariangela (Tula).
- **Generazione**: pickup o furgone carico di prodotti da Tula a un mercato di un altro paese. Su strade di campagna; a difficoltà 2-3 tentativo di furto dei Corvos.
- **Base**: 180 €. CZ +3 sia a Tula sia nella zona di arrivo.

#### S12 – Liberazione di zona
- **Sblocco**: M2.6. **Avvio**: entrare in una zona con CZ tra 60 e 69 fa comparire il "presidio dei Corvos" (o della Custodia).
- **Obiettivo**: `SCONFIGGI` il presidio (6-12 nemici) e resisti a un rinforzo (`DIFENDI(60 s)`).
- **Ricompensa**: 500-1.000 €, la zona passa a **Confraternita** (CZ = 70).

---

## 5. Attività open world ed eventi casuali

### 5.1 Attività sempre disponibili
- **Bar**: caffè (2 €, piccola cura), ascoltare chiacchiere (indizi su secondarie e collezionabili). Bar Sa Funtana a Ozieri, bar storico della stazione di Chilivani, più 2-3 bar generici di fantasia nei paesi (es. Bar Su Nuraghe a Tula, Bar Sa Piatta ad Ardara).
- **Studio di Gem**: tatuaggi (cap. 6.6), salvataggio informale (fino ad Atto 1), chiacchiere con Gem e Luca.
- **Officina Sanna**: garage, acquisto e riparazione, riverniciatura.
- **Rifugi**: salvataggio, cura gratuita, armadio vestiti, garage.
- **Pesca al Lago Coghinas** (facoltativa, minigioco semplice): pesce vendibile 5-40 €.
- **Collezionabili** (vedi cap. 8.3).

### 5.2 Eventi casuali
Uno ogni 2-4 minuti di guida libera, al massimo 1 attivo per volta, entro 300 m dal giocatore.

| Evento | Dove | Cosa succede | Esito |
|---|---|---|---|
| Taglieggiamento | negozio in zona Corvos/contesa | 2-3 Corvos minacciano un commerciante | sconfiggerli: +40 €, +10 R, +3 CZ |
| Cinghiale in strada | strade di campagna, notte | un cinghiale attraversa o carica l'auto | evitarlo; se lo colpisci −15% salute auto |
| Gregge sulla strada | strade vicino ai pascoli | pecore che attraversano, pastore che fa segno | aspettare 10 s o suonare; investire pecore = −20 R |
| Posto di blocco | ingressi dei paesi | 2 gazzelle ferme | se hai stelle: lo superi o cambi strada; senza stelle: passi lento e non succede niente |
| Agguato dei Corvos | zone Corvos, da Atto 2 | berlina che ti affianca e attacca | sconfiggili o seminali: +60 €, +15 R |
| Pattuglia della Custodia | da Atto 3 | furgone nero che controlla le strade | se ti riconoscono: inseguimento (come 2 stelle, ma senza carabinieri) |
| Auto in panne | strade extraurbane | un automobilista chiede aiuto | portalo al paese più vicino (taxi gratuito): +25 R |
| Scippo | centri abitati | un ladro scappa con una borsa | inseguilo a piedi: +20 €, +10 R |
| Trattore lento | strade di campagna | trattore a 15 km/h davanti a te | solo colore; sorpassarlo in curva può causare incidente |
| Incendio di sterpaglie | campagne, estate | fumo e fiamme a bordo strada | col pickup cisterna (se lo hai) spegni: +30 R |
| Sfida al semaforo | Ozieri, Chilivani | un'auto truccata ti sfida | gara breve fino a un punto: +100 € |
| Sagra di paese | piazze dei paesi, sera | musica, bancarelle, strade chiuse | cibo scontato 50%, dialoghi bonus con gli alleati |
| Satta in persona | qualsiasi, raro | gazzella di Satta che ti segue senza sirena | se non fai niente per 60 s se ne va (battuta via radio) |

---

## 6. Economia

### 6.1 Guadagni
| Fonte | Range |
|---|---|
| Missioni principali Atto 1 | 200 – 600 € |
| Missioni principali Atto 2 | 700 – 1.200 € |
| Missioni principali Atto 3 | 1.000 – 2.000 € |
| Missioni principali Atto 4 | 0 – 2.500 € |
| Missioni principali Atto 5 | 3.000 – 5.000 € (+10.000 € bonus finale) |
| Secondarie | 60 – 1.000 € (vedi cap. 4) |
| Eventi casuali | 20 – 100 € |
| Rendita zone (dalla fine dell'Atto 2) | 50 € ogni 10 minuti di gioco per ogni zona controllata, da ritirare nei rifugi |

Totale indicativo dalla storia: circa 47.650 €. Con secondarie e rendita il giocatore medio finisce il gioco con 60-90 mila euro guadagnati.

### 6.2 Armi
Negozio: **Armeria Sa Pedra** (fantasia), zona industriale di Chilivani, apre dopo M2.6. Sconto 20% nell'armeria interna del Rifugio 3.

| Arma | Prezzo | Sblocco | Note |
|---|---|---|---|
| Pugni | – | inizio | – |
| Leppa | regalo | M1.1 | arma bianca base |
| Mazza d'olivastro | 60 € | M2.6 | più lenta, stordisce |
| Resolza artigianale | 350 € | M2.6 | +40% danno rispetto alla leppa, attacco rapido |
| Pistola | 900 € | M3.4 | 12 colpi |
| Doppietta | 1.200 € | M3.4 | 2 colpi, alto danno a corto raggio, utile coi cinghiali |
| **Revolver di Broccu** | non in vendita | M3.5 | 6 colpi, precisione alta, ricarica lenta (percussione), danno alto. All'arresto viene sequestrato: si riprende allo sportello del commissariato con 150 € (cap. 6.4) |
| Gilet imbottito (protezione) | 300 € | M2.6 | assorbe il 30% dei danni, si consuma |

**Munizioni**: pistola 12 colpi = 40 €; doppietta 10 cartucce = 30 €; revolver di Broccu 6 colpi (palle e capsule) = 35 €, solo da Zio Peppino o nei rifugi.

### 6.3 Cure
| Oggetto | Prezzo | Effetto | Dove |
|---|---|---|---|
| Caffè | 2 € | +5 salute | tutti i bar |
| Pane carasau e formaggio | 15 € | +25 | Zio Peppino, alimentari di fantasia |
| Panada | 20 € | +40 | panifici di fantasia, sagre |
| Kit di primo soccorso | 60 € | +100 (pieno) | Farmacia Sa Malva (fantasia, Ozieri) |
| Rifugi e casa sicura | gratis | pieno | rifugi |

### 6.4 Sconfitta e arresto
- **Sconfitta (KO)**: risveglio all'**Ospedale Antonio Segni**. Costo cure = 10% dei soldi in tasca, **minimo 50 €, massimo 1.500 €**. Si perdono le munizioni dell'arma in mano.
- **Arresto** (deciso da Gem, nel gioco dalla 0.14.0): si riparte davanti al **commissariato**. Si perde il **10% dei soldi, massimo 500 €**; a zero soldi non si paga niente. Sequestrano **tutte le armi tranne la leppa** di Gem Butcher; se l'arma in mano sparisce si passa alla leppa, o ai pugni. Le armi uniche si riprendono allo **sportello** pagando **150 €**; quelle normali si ricomprano. Una schermata di verbale dice tutto, poi arriva un messaggio sul cellulare. Se Satta è alleato (scelta B di M4.4), somma trattenuta dimezzata.
- Se i soldi non bastano: si va a zero, nessun debito.

### 6.5 Vestiti
Negozi: **Bottega Su Filu** (Ozieri centro, da M1.4), **Mercatino di Chilivani** (da M2.2, prezzi −20%, scelta ridotta), **Spaccio della cooperativa** (Tula, da M2.4, abiti da campagna).

| Categoria | Esempi | Prezzo |
|---|---|---|
| Magliette | tinta unita, con scritte in sardo ("Ajò", "Eja"), band di fantasia | 15 – 40 € |
| Camicie | quadri, jeans, lino bianco | 30 – 80 € |
| Giacche | velluto da pastore, giubbotto di pelle, giacca da caccia, bomber | 80 – 350 € |
| Pantaloni | jeans, velluto, cargo, tuta | 30 – 120 € |
| Scarpe | scarponi da campagna, sneakers, stivali | 40 – 200 € |
| Cappelli | coppola, berretto, cappello da pescatore | 20 – 60 € |
| Occhiali | da sole, da vista finti | 20 – 90 € |
| Speciali | tuta da pilota (S8), giubbotto di Su Corvu (M5.3), mantello "Amsicora" (100% completamento) | sblocco |

### 6.6 Tatuaggi (studio di Gem e Luca)
- Il personaggio ha 8 zone: braccio sx/dx, avambraccio sx/dx, petto, schiena, collo, gamba.
- Prezzi: piccolo 80 – 150 €, medio 250 – 400 €, grande 600 – 1.200 €. Si possono coprire con un nuovo tatuaggio (prezzo pieno).
- Ogni tatuaggio "di storia" dà un piccolo bonus (massimo 3 bonus attivi, anche se se ne hanno di più):

| Tatuaggio | Sblocco | Bonus |
|---|---|---|
| Sa Cumpanzia (tacca su trave) | M1.5 | +5% rispetto dalle secondarie |
| Nuraghe | M2.4 | +5% salute massima |
| Leppe incrociate | M2.6 | +5% danno con armi bianche |
| Ingranaggio e chiave inglese | M1.3 | −10% costi di riparazione |
| Revolver di Broccu | M3.5 | +10% velocità di ricarica |
| Amsicora (guerriero con scudo) | M4.5 | −10% danno subito durante le missioni principali |
| Corvo spezzato | M5.3 | i nemici a terra si arrendono prima (fine dello scontro più rapida) |
| Sa Leppa de Amsicora | M5.5 | unico, gratis, solo estetico |
| Decorativi (tribali, fiori, scritte, animali sardi: muflone, cervo sardo, cavallino della Giara) | sempre | nessun bonus |

### 6.7 Auto e garage (Officina Sanna)
| Veicolo | Prezzo | Note |
|---|---|---|
| Ape | 900 € | lenta, passa nei vicoli |
| Panda | 1.800 € | agile in centro storico |
| Panda 4x4 | 2.600 € | campagne e sterrati |
| Moto da cross | 2.200 € | da M3.1; sentieri ai margini dei boschi |
| Furgone | 5.500 € | 4 posti di carico |
| Berlina | 6.500 € | veloce su strada |
| Pickup | 7.000 € | robusto, sfonda transenne |
| Auto sportiva | 15.000 € | da M4.4 (gratis con scelta A) |
| Pickup de Amsicora | regalo | inizio Atto 5 |

- **Riparazione**: 50 – 400 € in base al danno.
- **Riverniciatura**: 150 €, azzera le stelle (fino a 3 stelle; non funziona con 4-5).
- **Posti garage**: Officina 1 (da M1.3) +1 da M1.5; Rifugio 2: 2; Rifugio 3: 4. Posto extra all'officina: 2.000 € l'uno (massimo 6).

---

## 7. Controllo del territorio

### 7.1 Zone
| # | Zona | Comprende | CZ iniziale |
|---|---|---|---|
| 1 | Ozieri centro | centro storico, Piazza Carlo Alberto, Comune, Cattedrale, San Francesco, Loreto, stadio, piscina | 20 |
| 2 | San Nicola | frazione, Pont'Ezzu, Officina Sanna | 30 |
| 3 | Chilivani | stazione, ippodromo, kartodromo, zona industriale | 10 |
| 4 | Tula e Coghinas | Tula, lago, diga, cooperativa | 20 |
| 5 | Nughedu San Nicolò | paese e pascoli vicini | 25 |
| 6 | Ardara | paese e campagne | 15 |
| 7 | Ploaghe | paese e campagne | 15 |
| 8 | Mores ed Erula | paesi, Circolo Sa Mesa | 5 |
| 9 | Campagne e Lerno | campagne tra i paesi, boschi, Lago Lerno, Tenuta Porcu, Ovile Mura | 15 |

### 7.2 Stati
- **0-39 Corvos** (rosso sulla minimappa): taglieggiamenti frequenti, agguati, prezzi +10%, nessun alleato NPC per strada.
- **40-69 Contesa** (giallo): eventi misti; a 60-69 può comparire la "Liberazione di zona" (S12).
- **70-100 Confraternita** (verde-ocra, colore della confraternita): niente spawn dei Corvos, sconto 10% nei negozi, rendita (cap. 6.1), stelle −20% più veloci, NPC "fratelli" che ogni tanto ti aiutano in rissa, graffiti con la leppa sui muri (decal).

### 7.3 Come cambia
- **Aumenta**: missioni principali (valori nelle schede), secondarie (+2/+3/+5), eventi casuali (+3), liberazione di zona (porta a 70).
- **Diminuisce**: **rappresaglie** (da Atto 3): ogni 15-20 minuti una zona verde a caso viene attaccata. Avviso sul telefono, 3 minuti per arrivare, poi `DIFENDI(60-90 s)`. Se ignorata: −15 CZ. Essere arrestati in una zona: −3. Ferire passanti: −2.
- Le zone non scendono mai sotto 0 e non salgono oltre 100. Durante le missioni principali le rappresaglie sono sospese.
- **Eventi di storia**: M4.3 porta San Nicola a massimo 50 (Corvos al Rifugio 1) finché non si fa M5.2. M5.3 elimina i Corvos: da lì le zone rosse diventano "Custodia" (stessa logica, nemici più duri e meno numerosi).

### 7.4 Requisito per il finale
M5.2 richiede **almeno 5 zone su 9 in stato Confraternita**.

---

## 8. Finale ed endgame

### 8.1 La scelta alla diga (M5.4)
Porcu è a terra, l'elicottero se n'è andato. Tre opzioni sullo schermo:

- **A – La legge**: "Il dossier lo diamo a Satta. Che lo leggano i giudici."
  Satta arriva con le gazzelle. Porcu viene arrestato. Se `nanni = consegnato` e `piras_risparmiato = true`, Satta ha due testimoni: il caso è chiuso subito e il Consorzio ritira ogni offerta sul Logudoro.
  *Epilogo A*: la confraternita diventa un'associazione alla luce del sole ("Sa Cumpanzia – associazione per il Logudoro"). `{nome}` è un cittadino libero: **stelle massime ridotte a 3** per sempre, Satta lo saluta per strada.

- **B – Il giudizio della piazza**: "Lo portiamo in piazza. Che lo guardino in faccia quelli che ha rovinato."
  `{nome}` carica Porcu sul Pickup de Amsicora e lo porta in Piazza Carlo Alberto (`VAI` con guida dolce, nessun nemico). La gente non lo tocca: gli volta le spalle, uno dopo l'altro. Il dossier esce sui giornali dell'isola. Porcu perde tutto e lascia la Sardegna. Satta lo arresterà settimane dopo (detto nell'epilogo).
  *Epilogo B*: la confraternita resta nell'ombra, vigile. Più eventi di endgame (il Consorzio prova a tornare). `{nome}` resta "ricercabile" a 5 stelle.

- **C – La vendetta**: `{nome}` punta il revolver di Broccu.
  Non è un vero finale: Gem si mette davanti alla canna. "Noi non siamo loro. Se lo fai, Porcu ha vinto lo stesso." Il giocatore torna alla scelta tra A e B. (Momento scriptato che conferma il tema; nessun colpo viene sparato.)

Dopo la scelta: M5.5 (epilogo comune con battute diverse a seconda di A/B e dei flag su Nanni, Piras, Su Corvu).

### 8.2 Varianti delle battute finali (M5.5)
| Flag | Variante |
|---|---|
| `nanni = perdonato` | Nanni in piazza ripara il juke-box di Tonino: "Diciottomila euro di lavori. Mi manca solo il resto." |
| `nanni = consegnato` | Lettera di Nanni letta da Gem: "Ho detto la verità. È stato più facile di quanto pensassi." |
| `piras_risparmiato = true` | Piras saluta `{nome}` da lontano, con una cartella sotto il braccio: lavora per la cooperativa. |
| Su Corvu A (esilio) | Cartolina senza firma dal continente, con una piuma nera. |
| Su Corvu B (arrestato) | Satta: "Bastianu in cella fa le parole crociate. Sbaglia tutte le verticali." |

### 8.3 Endgame dopo i titoli
- **Mondo libero** con tutte le zone, le secondarie e la rendita. Il salvataggio post-finale è separato (si può rigiocare M5.4 per vedere l'altra scelta).
- **Nuovo grado onorario**: **Fradile Mannu** (fratello grande) a 6.000 R: sconto permanente 15% ovunque e 4° fratello AI.
- **Gli emissari del Consorzio** (catena post-game di 3 missioni, data da Gem):
  1. *Il nuovo compratore*: un emissario del Consorzio gira i paesi a offrire soldi per le terre. Seguirlo e fotografare (raccogli 5 foto) gli incontri.
  2. *L'asta truccata*: impedire, a Ploaghe, l'asta di un terreno della cooperativa (difesa + inseguimento).
  3. *Lettera al Consorzio*: consegnare di persona, a Chilivani, al treno dell'emissario, il dossier completo con una sola frase di Gem: "Il Logudoro non è in vendita." Ricompensa: 10.000 €, Panda 4x4 color bronzo "Amsicora".
- **Collezionabili**:
  - **30 Tacche di Amsicora**: incisioni nascoste su alberi, muri a secco, ponti, nuraghi. Ogni 10: +1.000 € e un tatuaggio decorativo.
  - **8 Pagine di Broccu**: la storia dell'artigiano di Gadoni a puntate, nascoste nei boschi. Tutte = revolver di Broccu con canna incisa (+10% danno).
  - **12 Ricette della nonna**: nei bar e alle sagre; ognuna sblocca un cibo di cura migliore.
- **100% completamento**: mantello "Amsicora" (vestito), titolo "Su Logudoro est nostru" (il Logudoro è nostro), finale extra di 30 s con Gem e `{nome}` sulla diga all'alba.

---

## 9. Tabella riassuntiva delle missioni principali

| ID | Titolo | Luogo principale | Ricompensa | Sblocco |
|---|---|---|---|---|
| M1.1 | Il pacco | Comune di Ozieri → studio → Stazione di Ozieri-Chilivani | 200 €, 50 R | grado Amigu, telefono missioni, Taxi |
| M1.2 | Orecchie al bar | Bar Sa Funtana → Autorimessa Fadda (Chilivani) | 250 €, 60 R | soffiate di Tonino, Consegne in Ape |
| M1.3 | Ruote per la causa | Officina Sanna (San Nicola) → deposito Logudoro Sviluppo | 400 €, 80 R | garage, pickup grigio, Furto su ordinazione |
| M1.4 | Il mercato | Piazza Carlo Alberto | 500 €, 100 R | Bottega Su Filu, Protezione negozi |
| M1.5 | Sotto Pont'Ezzu | Pont'Ezzu e bosco sul fiume | 600 €, 150 R | grado Fradile, Rifugio 1, zone Atto 2 |
| M2.1 | Su pastore | Ovile Mura → campagne di Nughedu | 700 €, 100 R | cure di Peppino, Abigeato |
| M2.2 | Binari | Stazione di Ozieri-Chilivani (bar storico) | 700 €, 120 R | soffiate di Bainzu, Corriere dei binari |
| M2.3 | Il ragazzo del kart | Kartodromo | 800 €, 120 R | Nanni, Gare al kartodromo |
| M2.4 | L'acqua di Tula | Tula → stazione di pompaggio sul Coghinas | 1.000 €, 150 R | Consegne per la cooperativa, spaccio di Tula |
| M2.5 | Il registro | Ploaghe → strada per Ardara | 1.000 €, 150 R | Dossier parte 1 |
| M2.6 | Sa festa | Stadio comunale di Ozieri | 1.200 €, 200 R | grado Fradile de Leppa, Armeria, territorio, Corse, Restituzioni, Mores/Erula |
| M3.1 | Fuoco all'ovile | Ovile Mura | 1.000 €, 150 R | moto da cross |
| M3.2 | Posti di blocco | ingressi di Ozieri | 1.100 €, 150 R | stelle −20% nelle zone verdi |
| M3.3 | Tonino | Ospedale Antonio Segni → San Nicola | 1.200 €, 180 R | Casa sicura di San Nicola |
| M3.4 | Il treno della Custodia | Scalo merci di Chilivani | 1.500 €, 200 R | furgone blindato, pistola, doppietta |
| M3.5 | Il revolver di Broccu | Ovile Mura → bosco (a piedi) | 1.500 €, 250 R | grado Mastru, revolver di Broccu, Rifugio 2, fratelli AI, Battuta al cinghiale |
| M3.6 | La bisca | Circolo Sa Mesa, Mores | 2.000 €, 200 R | Dossier parte 2 |
| M4.1 | La soffiata | Kartodromo | 1.500 €, 200 R | – |
| M4.2 | Fumo in piazzetta | Podere 173 Tattoo, Piazzetta Mannu | 0 €, 250 R | – (studio chiuso fino a M4.5) |
| M4.3 | Lo sgombero | Pont'Ezzu → Ovile Mura | 1.500 €, 250 R | Ovile Mura sede (Rifugio 1 perso) |
| M4.4 | Sa fuga de Nanni | vecchia stazione di Ozieri → diga del Coghinas | 1.500 €, 300 R | auto sportiva (A) o Satta alleato (B) |
| M4.5 | Riportare a casa Gem | Autorimessa Fadda, Chilivani | 2.500 €, 350 R | grado Bratzu Destru, Rifugio 3, 3 fratelli AI |
| M5.1 | La cassaforte | Uffici Logudoro Sviluppo, Chilivani | 3.000 €, 300 R | Dossier parte 3 (Pickup de Amsicora regalato a inizio atto) |
| M5.2 | Il popolo in piazza | Piazza Carlo Alberto → Pont'Ezzu | 3.000 €, 350 R | +15 CZ ovunque, Rifugio 1 riconquistato |
| M5.3 | L'ultima corsa de Su Corvu | Ippodromo di Chilivani | 4.000 €, 400 R | Corvos sciolti, giubbotto di Su Corvu |
| M5.4 | La diga | Tenuta Porcu (Lerno) → Ozieri → diga del Coghinas | 5.000 € + 10.000 €, 500 R | finale A o B |
| M5.5 | Sa rinascita | Piazza Carlo Alberto → Cattedrale → studio | tatuaggio Sa Leppa de Amsicora | endgame, grado onorario Fradile Mannu |

**Totale**: 27 missioni principali, circa 47.650 € e 5.310 R dalla sola storia.
