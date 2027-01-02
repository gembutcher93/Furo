# FURO – lavoro da fare (versione 0.12 in poi)

## Decisioni di Gem in vigore (24 dicembre 2026, dopo la G0.13)

- **Web app in pausa.** Niente 0.34 e niente push sul repo di Resolza finché Gem non lo dice; la web resta online come demo. Le decisioni più vecchie che parlavano di "pubblicare la 0.34" non valgono più.
- **Il 2D resta com'è**: niente "palazzi in rilievo" né "scale in rilievo" in 2D (proposte tolte). Nella G0.13 l'unico cambio del 2D è l'icona del coltello sul pulsante dell'arma.
- **Interfaccia personalizzabile** (G0.13, parte 11 del vecchio piano): approvata, non va rifatta.
- **0.13.1** (25 dicembre 2026): camera alle spalle, scorrimento dei menu, palazzi trasparenti solo vicino alla linea della camera, ritocchi (alberi del menu, pulsanti in orizzontale, canotta, ciuffi). Guida e fps rifatti nella 0.13.2.
- **0.13.2** (25 dicembre 2026): porte 3D, alberi a carte di foglie, facciate, sfondo del menu, caricamento col logo. Guida e fps rifatti a PC libero (guida OK). Da provare sul telefono: caricamento, alberi, porte.
- **0.13.3** (26 dicembre 2026): prestazioni (CPU sul PC da 12–21 a 5–7 ms), caricamento dimezzato, HUD a pezzi, risoluzione 3D automatica, alberi e lettini. **Da provare sul telefono**: "Prova prestazioni" e tempo di caricamento.
- **Da decidere con Gem**: portare in C++ (GDExtension) le collisioni delle auto e dei pedoni, solo se dal rapporto del telefono il limite è ancora la CPU. Stima: 1–2 ms in meno sul PC nei casi peggiori.
- **0.13.4** (26 dicembre 2026): salto, scavalca e arrampica; piedi che non pattinano; scatti segnati; Prova automatica. **Da provare sul telefono**: salto, "Prova automatica", "Prova prestazioni" (casi nuovi "città 3D nascosta" e "solo sfondo vuoto").
- **0.13.5** (27 dicembre 2026): Ozieri a terrazze (quote delle strade, muraglioni, Curva del Gobbo, ospedale, piazza San Francesco), piastrelle del suolo più leggere, prova automatica di muri e strade. **Da provare sul telefono**: i tre posti a piedi e in auto, "Prova automatica" due volte (ognuna fa metà delle porte), "Prova prestazioni". **Da guardare con Gem**: i muri più alti, lista in `docs/RESOCONTO.md`.
- **0.13.6** (27 dicembre 2026): editor delle terrazze (muri, piani, pendenze, strade, varchi, scale), codice completo da mandare con "Condividi file", palazzi che non cambiano più aspetto. **Da provare sul telefono**: l'editor col dito (tempi compresi), "Condividi file", Import.
- **0.13.7** (30 dicembre 2026): editor usabile (camera dritta attorno al mirino, palazzi trasparenti, pulsanti rifatti), mappa grande su un'immagine, Prova prestazioni che chiude le schermate, terreno più leggero. **Da provare sul telefono**: i gesti a due dita, la mappa grande, la Prova prestazioni intera (il rapporto dice i numeri veri).
- **0.13.8** (31 dicembre 2026): editor: Togli muro nel pannello, Togli terrazza, Piano che copre il pennello, Gomma, forma della piazza, Pareggia al bordo più alto. **Da provare sul telefono**: tutti e sei col dito. **Piazza San Sebastiano la alza Gem**; i parcheggi sotto arrivano dopo.
- **Da guardare**: a 30395,6 / 25355,7 (cima di una scaletta tra due muretti) la prova automatica del salto una volta è rimasta incastrata dopo l'arrivo; in tre ripetizioni no (i punti sono a caso).
- **0.14.0** (1 gennaio 2027): cellulare, arresto col verbale, carabinieri a piedi, risse. **Da provare sul telefono**: chiamata e messaggi, arresto con le armi e ritiro allo sportello, fuga a piedi, una rissa in piazza e una in un locale, "Prova automatica" (fasi Arresto e Risse) e "Prova prestazioni" (tappa "Rissa con 10 persone").
- **0.14.1** (1 gennaio 2027): via i disegni piatti col 3D acceso (`docs/disegni-a-terra.md`), cabina di Rai in cui si entra, paline BUS e cartelli veri, pullman e pensilina che seguono il terreno e si spostano con l'editor, risse anche coi gruppi fermi davanti alla Centrale. **Da provare sul telefono**: cabina (SIEDITI, Rai che esce e rientra), San Sebastiano, l'editor con un pullman, "Prova prestazioni" (tappa nuova "San Sebastiano a piedi": i 24 fps della foto si capiscono da lì).
- **0.14.2** (1 gennaio 2027): posti e corsie calcolati al caricamento, traffico e urti più leggeri; negozi e bar con mobili e merce veri in 3D. **Da provare sul telefono**: Prova prestazioni intera (mandare il rapporto), entrare in supermercato, bar Taras, abbigliamento, scarpe, forno.
- **0.14.3** (1 gennaio 2027): piazza San Sebastiano com'è davvero, col parcheggio sotto; piani e pendenze dell'editor che lasciano aperte le strade; Fontana Grixoni; muri doppi tolti (bug dalla 0.13.6), suolo a pezzi più piccoli, "Prestazioni costanti". **Da provare sul telefono**: Prova prestazioni intera (ultime tappe "Prestazioni costanti: no / sì", mandare il rapporto), la piazza a piedi e in auto, la fontana.
- **0.14.4** (1 gennaio 2027): piazza Satta col palazzo del passaggio, Duomo, piazza Cantareddu e Cantaro rifatti dalle foto; siepi e muretti che seguono il terreno; "Prestazioni costanti" nascosta sui telefoni che non le hanno (il GT2 Pro non le ha). **Da provare sul telefono**: i quattro posti a piedi e in auto, l'ingresso nel parcheggio di Cantareddu in auto, Prova prestazioni (tappa nuova "Duomo").
- **Dopo la 0.15.2, dal video del drone**: elenco in fondo a `docs/ozieri-dall-alto.md`.
- **Da guardare**: nella prova Muri, una volta su 15, "Salto giù: arrivo dentro un ostacolo" (30341, 24359; punti a caso). Ipotesi da verificare: `SOLID_H` scritto anche dai thread della città.
- **Da guardare**: entrando nei locali, sul PC, circa uno scatto isolato da 90–110 ms per avvio (attesa dello schermo o della GPU). C'era già nella 0.14.1.

- **0.15.0** (2 gennaio 2027): armi da fuoco (mira, munizioni, armeria), caccia coi cacciatori dei bar, animali in 3D. **Da provare sul telefono**: mirare col pollice, una battuta intera, quanto si guadagna, "Prova prestazioni" (tappa "Battuta di caccia").
- **0.15.1** (2 gennaio 2027): mira alle spalle, tre poste di caccia.
- **0.15.2** (2 gennaio 2027): case strette come dal drone, terrazza sui portici, dal Logudoro alla Curva del Gobbo, Santa Lucia. **Da provare sul telefono**: partita nuova, scala e terrazza, Teatro, bar Polo, Prova prestazioni (tappa nuova "Partenza, davanti al Comune"). La casetta sul parcheggio dei condomini è stata tolta nella 0.16.1.
- **0.16.0** (2 gennaio 2027): torneo di Grodde. **Da provare sul telefono**: una partita per arena, i tre pulsanti delle abilità col pollice, "Guarda la fine", interrompere a metà, Prova prestazioni (tappa "Torneo, 8 in vista").
- **0.16.1** (2 gennaio 2027): via la casetta, acciottolato solo in via San Francesco, chiesa di Gesù Bambino di Praga, scuole medie, palazzetto (fuori), stadio, porte e canestri veri, campetti e giardini di San Gavino, scuola Deledda. **Da provare sul telefono**: girare nei posti nuovi, tappe "Campetti di San Gavino, sera" e "Palazzetto e stadio". **Da chiedere a Gem**: ingresso della chiesa verso il sagrato (est), quota del campo da basket (362), dove finisce l'acciottolato; quali campi mettere in piano (`docs/campi-dislivelli.md`); un disegno suo per il pannello della scuola (misure in `assets/murali/LEGGIMI.md`).
- **0.16.2** (2 gennaio 2027): tredici distributori veri con quattro marche inventate, benzina nelle auto (35 km, riserva a 8, tanica, soccorso stradale). **Da provare sul telefono**: fare il pieno tenendo premuto e con un tocco, arrivare in riserva e toccare il messaggio, restare a secco e chiamare il soccorso, tappa "Distributore di San Sebastiano". **Da chiedere a Gem**: prezzi e consumo vanno bene? In via Umberto si rifornisce da un lato solo dell'isola (dall'altro c'è una ringhiera).
- **0.17.0** (2 gennaio 2027): palazzetto da dentro e pallavolo 6 contro 6 (torneo, amichevole, lezione). **Da provare sul telefono**: la lezione, un set intero in orizzontale e in verticale (tempi di BAGHER e COLPISCI, pallonetto col tocco leggero o col pulsante), quanto è difficile la finale, Prova prestazioni (tappa "Pallavolo, scambio"), interrompere a metà.

## Prossimi lavori, in quest'ordine (Gem, gennaio 2027)

1. Altre zone del paese dal video del drone (`docs/ozieri-dall-alto.md`).
2. Estetica della mappa.
3. Missioni 1.2–1.5.

Da decidere con Gem sul torneo: l'ultima fase in cui la zona si chiude del tutto (aggiunta per non far durare all'infinito i duelli finali) e la durata (media 3,9 minuti).

**Ordine deciso dopo la 0.14.1** (0.14.2 e 0.15 sono fatte):

3. **Missioni 1.2–1.5**, avviate dal cellulare.
4. **Battle Royale**, che usa le armi della 0.15.

- **Battle Royale**: regole prese da Nexus Royale, ma con i premi in euro del gioco. Niente crediti Nexus né collegamenti all'altro universo.
- **Risse, da vedere con Gem**: le sedie non cadono (solo bicchieri a terra), perché rifare la stanza 3D a ogni sedia costerebbe uno scatto. Per farle cadere servono sedie 3D separate dalla stanza.
- **Dopo la G0.14**: la web app.
- **Risse (fatte nella 0.14.0)**: partono in **ogni posto con tanta gente**, sia nei locali veri sia in quelli inventati, così non si favorisce e non si prende di mira nessuno. Anche **in strada** e **agli eventi** (concertino in piazza, mercatini). I testi **non danno mai la colpa al locale**: la rissa nasce tra la gente, il posto è solo dove capita.

> **Dalla 0.20 la web app è congelata come versione di prova.** Qui sotto resta la lista storica (scritta per la web app): le fasi non ancora fatte passano al gioco in Godot. Alcune cose sono già fatte in Godot (studio con Vicky, armi e resolza, pullman e San Sebastiano, Armeria…): prima di lavorarci controlla `CLAUDE.md` e il codice.

Fai le fasi in ordine. Alla fine di ogni fase: build, smoke test, screenshot guardati, commit, e un riassunto breve a Gem di cosa è cambiato e cosa provare sul telefono. Se una posizione non è chiara dagli screenshot, chiedi a Gem invece di indovinare.

## Fase 1 – Mappa: posizioni, locali mancanti, grafica

### Correzioni di posizione (screenshot `docs/riferimenti/studio-farmacia-bar-nazionale.jpg`)
Lo screenshot è del gioco, con i segni di Gem.
- **Porta dello studio Podere 173** (segno azzurro): sulla parete ovest del palazzo in fondo al braccio sinistro del vicolo a T, non sulla testata del vicolo dove è ora (`D.MS[0]`, `STUDIO` in story.js).
- **Farmacia** (segno verde): spostala sull'altro lato dell'angolo, sul fronte della strada principale a destra (est) dell'imbocco del vicolo. Ora è proprio sull'angolo.
- **Bar Nazionale** (segno viola, nuovo): bar gelateria storico, sul fronte della strada principale a sinistra (ovest) dell'imbocco del vicolo. Interno da bar-gelateria vecchio stile (bancone con vetrina dei gelati, tavolini).

### Locali mancanti da aggiungere (con l'IIFE in cima a shops.js come modello)
- **La Centrale** (`via-roma-la-centrale.jpg`, il bicchiere arancione): bar su via Roma, lato sud, poco dopo Manunta Sport Abbigliamento. È il ritrovo dei giovani di Ozieri: dentro e davanti all'ingresso tanti ragazzi (pedoni fermi a gruppi, musica). Ci vanno agganciati incontri e lavoretti, e sarà un luogo di missioni.
- **Manunta Sport Abbigliamento** e **L'Isola fiorita di Pietro Amati** (fioraio) su via Roma, se mancano.
- Piazza Garibaldi (`piazza-garibaldi-cardinale-torino-armeria.jpg`, segni di Gem):
  - arancione = ingresso del **Cardinale caffè** (bar). Attenzione: l'etichetta di Google sta più in alto, l'ingresso vero è il segno arancione;
  - viola = **Caffè Torino**: il quadrato bianco è il suo **gazebo aperto**, con tavolini all'esterno. Quando il giocatore ci passa sotto il tetto del gazebo diventa trasparente e si vedono i tavoli (stesso trucco della chioma degli alberi). L'ingresso del bar è nel palazzo, nell'angolo segnato;
  - verde = **Armeria**: negozio dove si comprano le armi (vedi fase 4);
  - rosso = **Manunta Sport Calzature** (negozio di scarpe).

### Ponte dei Manunta (`ponte-dei-manunta.jpg`)
Via Roma (linea verde) in quel punto è un **ponte**. La strada rossa sale da sud, passa **sotto** il ponte, fa un tornante a U secco in salita e si ricollega a via Roma più a est. Nel punto d'incrocio le due strade **non sono collegate**: sul marciapiede del ponte c'è una ringhiera/griglia.
Serve un sistema a livelli:
- tratti di strada marcati come "ponte" (livello 1) e "sotto" (livello 0); il livello di giocatore, auto, pedoni e polizia dipende da dove sono entrati;
- chi è sul ponte non può scendere sulla strada rossa (ringhiera) e viceversa; collisioni e A* della polizia rispettano i livelli;
- disegno: la strada di sotto è disegnata prima, il ponte dopo, con ombra; chi passa sotto è coperto dal ponte (o il ponte si fa trasparente sopra di lui).
Fallo generico: se Gem segnala altri ponti o sottopassi, si riusa.

### Grafica delle aree
Le aree speciali oggi sono rettangoli pieni. Disegnale come sono davvero, con cache su canvas:
- campi da calcio: erba a strisce, linee bianche (perimetro, metà campo, cerchio, aree, dischetti), porte con rete;
- campi da tennis, basket, pallavolo con le loro linee e reti;
- parcheggi con gli stalli; piscine con acqua e bordo; cimiteri con viali e tombe; piazze con pavimentazione; giardini con aiuole e panchine; distributori di benzina con pensilina e pompe.
Usa i tag OSM che hai in `D` (guarda come sono codificate le aree in core.js); dove il tag non basta, chiedi a Gem.

## Fase 2 – Lo studio Podere 173

Nello studio lavorano in tre: **Gem** (la sua postazione è quella più in alto, lasciala così), **Luca** e **Vittoria** (nuova, va aggiunta).
- Ognuno alla sua postazione, con più vita: lavorano sul cliente, si alzano, vanno al lavandino o alla reception, chiacchierano, battute diverse quando il protagonista passa vicino.
- Ufficialmente "non c'entrano" con la rivolta (devono restare anonimi), ma in realtà sono tutti dello stesso gruppo: lascialo trasparire con battute e sguardi, e più avanti con la storia.
- Chiedi a Gem com'è Vittoria (aspetto) e dove sta la sua postazione prima di disegnarla. Luca oggi è troppo neutro: dagli personalità (sempre positiva).

## Fase 3 – Pullman e viaggio rapido

Dati: `data/fermate.json` (111 fermate ARST vere, con linee). Screenshot delle fermate principali di Ozieri in `docs/riferimenti/fermata-*.jpg`.
- Fermate visibili sulla mappa (palina, pensilina dove c'è), sulla minimappa e sulla mappa grande. Le più importanti: Ozieri Piazza San Sebastiano (capolinea), Guardia di Finanza (la "fermata del 46"), Via Roma – Le Grazie, Bivio Stazione, Chilivani FS, San Nicola, Tula Municipio, Nughedu San Nicolò, Ardara, Mores, Ploaghe.
- Viaggio rapido: vai alla fermata, paghi il biglietto (1,30–3 € secondo la distanza), scegli la destinazione **solo tra le fermate raggiungibili con le linee reali** (es. 9216 Ozieri–Fraigas–Tula–Erula, 761 Sassari–Mores–Ozieri–Nughedu, 9218 Ozieri–Ardara, 9207 Chilivani–Bono, 9213 Ozieri–Pattada, 754/712 Ploaghe), arriva il pullman, sali, breve viaggio accelerato lungo la strada vera (5 secondi circa), scendi a destinazione.
- Con stelle della polizia attive il pullman non ti fa salire.
- Pullman blu generici (senza marchi) che girano nel traffico sulle strade principali e si fermano alle fermate.

## Fase 4 – Armi e combattimento

- **Balentes**: alcuni pedoni "ambigui" (un nuovo temperamento) in rissa tirano fuori il coltello. I tranquilli scappano come ora.
- Armi nuove in `WEAPONS`, nello zaino e nella ruota delle armi:
  - **catena**: più lunga della leppa, colpo a frusta ad arco, può prendere due persone. È l'arma "da Ozieri" (si diceva che gli ozieresi nelle risse picchiassero con le catene);
  - **spranga** e **mazza da baseball**: lente ma pesanti;
  - **resolza**: il coltello pattadese, più forte della leppa;
  - **guanto del pugilatore** (leggendaria, dalle missioni arcane): pugno che manda a terra con un colpo, colpo caricato che spinge via chi è intorno;
  - il revolver Broccu resta bloccato finché la storia non lo dà.
- **Armeria** di piazza Garibaldi: interno da armeria, vende catena, spranga, mazza, resolza (prezzi da gioco). La ruota delle armi diventa a più spicchi.
- Ogni arma ha un'animazione di attacco sua in `drawPerson`.

## Fase 5 – Missioni della storia

Dalla bibbia (`docs/bibbia.md`). Oggi esiste solo la missione 1 (`M1` in story.js). Generalizza il sistema delle missioni (tabella di passi, obiettivi, dialoghi, condizioni) e implementa gli atti uno alla volta, chiedendo conferma a Gem a fine di ogni atto.

## Fase 6 – Missioni arcane, prima parte

Dal documento `docs/missioni-arcane.md`:
- ciclo giorno e notte (luce, lampioni, fari delle auto);
- lo "sguardo antico" (tasto vicino ai siti: schermo scuro, segni a semicerchi concentrici che brillano);
- il diario nello zaino;
- Tziu Bainzu (personaggio inventato) e la Grotta di San Michele (in mappa a lat 40.5806, lon 9.0042, tra via San Michele e via Altana) come interno esplorabile: sale e cunicoli, stalattiti, una domus de janas, il vaso rotto da ricomporre.
