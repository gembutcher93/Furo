# Pareggio con la web app (G0.9)

Godot era la traduzione della web app **0.22**; il web adesso è alla **0.31**. Questa tabella confronta le due versioni, funzione per funzione.
Colonne: c'è nel web / c'era in Godot prima della G0.9 / com'è adesso in Godot.
I dati si copiano con `node tools/sincronizza_web.mjs`, poi `node tools/derivati.mjs`.

| Funzione (versione web) | Web | Godot prima | Godot G0.9 |
|---|---|---|---|
| Missione 1, schermata "Fine della prova", 20 codici a barre, bus ARST (0.20) | sì | sì | sì |
| Secondarie della demo: Su pane de s'ora, S'Ape de tziu Bachis, Su postale, Sos manifestos con notte e ronde (0.20) | sì | sì | sì |
| Ospedale a 4 piani, Rai, Sas copuletas, Su furbu de sa sbarra, Su moscone, Origas longas, ritratti (0.21–0.22) | sì | sì | sì |
| Battute in `battute.json`, ritratti in `ritratti.json` | sì | sì (0.22) | da portare |
| Terreno morbido e alberi per specie (0.23) | sì | in parte | da portare |
| Oschiri, Vicky, panadas di Bachisia: Su furgone furadu, Sas consegnas, Su magasinu (0.23) | sì | no | da portare |
| 10 codici dal vero (impronte SHA-256, Pausa → Codici → Dal vero, ricompense) (0.23) | sì | no | da portare |
| Bus Ozieri – Oschiri, treno Chilivani – Oschiri, timer per tratta in Sas consegnas (0.24) | sì | no | da portare |
| Impostazioni "Mostra fps", Crediti "Cumpanzos de traballu" (0.24, 0.26) | sì | in parte | da portare |
| Secondarie aperte dopo la missione 1, Sos imbriagos (0.25) | sì | no | da portare |
| Strade vere dell'ospedale: muraglione, sbarra, 10 posti, piazzetta, parcheggio a pagamento, senso unico a ovest (0.25–0.26) | sì | no | da portare |
| Tetto piatto con l'eliporto, chiavi del moscone nel laboratorio (0.25) | sì | in parte | da portare |
| Soldi per strada da chi va KO (0.25) | sì | no | da portare |
| Alcol in tutti i bar: sbronza a 4 livelli, comandi in ritardo, gente aggressiva, posti di blocco, svenimento (0.25) | sì | no | da portare |
| Fumo: 5 spacciatori inventati, allucinazioni, scia, musica ovattata (0.25) | sì | no | da portare |
| Hangar 07014 a Pontezzi: fila, pista, DJ, ballo a tempo (0.25) | sì | no | da portare |
| Il 46 e Pattada sulla mappa grande (0.25) | sì | no | da portare |
| Audio diviso in Musica, Effetti e Voci; radio in macchina con 6 stazioni (0.26) | sì | no | da portare |
| Luciennn e la missione "Sa consolle" (0.26) | sì | no | da portare |
| Spacciatori sulla minimappa e sulla mappa grande (0.26) | sì | no | da portare |
| Tutte le strade carrabili percorribili (corridoio `driveCore`) (0.26) | sì | no | da portare |
| Aviosuperficie di Chilivani con due aerei ed elicottero (0.26–0.27) | sì | no | da portare |
| L'elicottero in volo non investe nessuno (0.26) | sì | no | da portare |
| Pedoni sulle scale come il giocatore, mai sui tetti (0.26–0.27) | sì | no | da portare |
| Manunta Sport Calzature, Armeria, Tabacchi 46 (0.26) | sì | no | da portare |
| Testarossa ai portici (0.26) | sì | no | da portare |
| Camera degli interni che segue il personaggio; risvegli sicuri in sala d'attesa (0.27) | sì | no | da portare |
| Parco del Cantaro com'è davvero (0.27) | sì | no | da portare |
| Panorama di Ozieri nel menu (0.27–0.29.1) | sì | no (menu 3D) | resta il menu 3D della G0.7 |
| Menu di creazione del personaggio con anteprima, capelli lunghi sopra i vestiti, cappuccio (0.28) | sì | no | G0.11 (da prompt) |
| Interni generati dal contorno vero (113 a Ozieri) con controllo automatico (0.28–0.29) | sì | no | da portare |
| Stazione di Chilivani visitabile (0.29) | sì | no | da portare |
| Piazza Carlo Alberto (Cantareddu) su tre livelli col parcheggio sotto (0.29) | sì | no | da portare |
| Editor della mappa e correzioni in `data/correzioni.json` (0.30) | sì | no | si leggono le correzioni; l'editor resta nel web |
| Carlo al bar Taras (0.30) | sì | no | da portare |
| Oggetti della mappa da `oggetti.json`, pendenze regolabili, terreno ritoccato, Hangar spostato (0.31) | sì | no | da portare |
