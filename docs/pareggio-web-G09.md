# Pareggio con la web app (G0.9)

Godot era la traduzione della web app **0.22**; il web adesso è alla **0.31**. Questa tabella confronta le due versioni, funzione per funzione.
Colonne: c'è nel web / c'era in Godot prima della G0.9 / com'è adesso in Godot.
I dati si copiano con `node tools/sincronizza_web.mjs`, poi `node tools/derivati.mjs`.

| Funzione (versione web) | Web | Godot prima | Godot G0.9 |
|---|---|---|---|
| Missione 1, schermata "Fine della prova", 20 codici a barre, bus ARST (0.20) | sì | sì | sì |
| Secondarie della demo: Su pane de s'ora, S'Ape de tziu Bachis, Su postale, Sos manifestos con notte e ronde (0.20) | sì | sì | sì |
| Ospedale a 4 piani, Rai, Sas copuletas, Su furbu de sa sbarra, Su moscone, Origas longas, ritratti (0.21–0.22) | sì | sì | sì |
| Battute in `battute.json`, ritratti in `ritratti.json` | sì | sì (0.22) | sì |
| Terreno morbido e alberi per specie (0.23) | sì | in parte | no: restano terreno e alberi della 0.22 (alberi più grandi e tondi) |
| Oschiri, Vicky, panadas di Bachisia: Su furgone furadu, Sas consegnas, Su magasinu (0.23) | sì | no | sì |
| 10 codici dal vero (impronte SHA-256, Pausa → Codici → Dal vero, ricompense) (0.23) | sì | no | sì; il link `?c=CODICE` è solo del web, in Godot il codice si scrive nel campo |
| Bus Ozieri – Oschiri, treno Chilivani – Oschiri, timer per tratta in Sas consegnas (0.24) | sì | no | sì |
| Impostazioni "Mostra fps", Crediti "Cumpanzos de traballu" (0.24, 0.26) | sì | in parte | sì |
| Secondarie aperte dopo la missione 1, Sos imbriagos (0.25) | sì | no | sì |
| Strade vere dell'ospedale: muraglione, sbarra, 10 posti, piazzetta, parcheggio a pagamento, senso unico a ovest (0.25–0.26) | sì | no | sì |
| Tetto piatto con l'eliporto, chiavi del moscone nel laboratorio (0.25) | sì | in parte | sì |
| Soldi per strada da chi va KO (0.25) | sì | no | sì |
| Alcol in tutti i bar: sbronza a 4 livelli, comandi in ritardo, gente aggressiva, posti di blocco, svenimento (0.25) | sì | no | sì |
| Fumo: 5 spacciatori inventati, allucinazioni, scia, musica ovattata (0.25) | sì | no | sì, tranne la scia (Godot non rilegge il fotogramma di prima) |
| Hangar 07014 a Pontezzi: fila, pista, DJ, ballo a tempo (0.25) | sì | no | sì |
| Il 46 e Pattada sulla mappa grande (0.25) | sì | no | sì |
| Audio diviso in Musica, Effetti e Voci; radio in macchina con 6 stazioni (0.26) | sì | no | sì |
| Luciennn e la missione "Sa consolle" (0.26) | sì | no | sì |
| Spacciatori sulla minimappa e sulla mappa grande (0.26) | sì | no | sì |
| Tutte le strade carrabili percorribili (corridoio `driveCore`) (0.26) | sì | no | sì |
| Aviosuperficie di Chilivani con due aerei ed elicottero (0.26–0.27) | sì | no | sì |
| L'elicottero in volo non investe nessuno (0.26) | sì | no | sì |
| Pedoni sulle scale come il giocatore, mai sui tetti (0.26–0.27) | sì | no | sì |
| Manunta Sport Calzature, Armeria, Tabacchi 46 (0.26) | sì | no | sì |
| Testarossa ai portici (0.26) | sì | no | no: persona reale, aspetta il via di Gem (regola del CLAUDE.md) |
| Camera degli interni che segue il personaggio; risvegli sicuri in sala d'attesa (0.27) | sì | no | sì |
| Parco del Cantaro com'è davvero (0.27) | sì | no | sì |
| Panorama di Ozieri nel menu (0.27–0.29.1) | sì | no (menu 3D) | resta il menu 3D della G0.7 |
| Menu di creazione del personaggio con anteprima, capelli lunghi sopra i vestiti, cappuccio (0.28) | sì | no | G0.11 (da prompt); il cappuccio e i capelli lunghi in gioco sì |
| Interni generati dal contorno vero (113 a Ozieri) con controllo automatico (0.28–0.29) | sì | no | sì |
| Stazione di Chilivani visitabile (0.29) | sì | no | sì |
| Piazza Carlo Alberto (Cantareddu) su tre livelli col parcheggio sotto (0.29) | sì | no | sì |
| Editor della mappa e correzioni in `data/correzioni.json` (0.30) | sì | no | si leggono le correzioni (muri, livelli, porte, attività, oggetti); editor e "Prova nel gioco" = G0.10 |
| Carlo al bar Taras (0.30) | sì | no | sì |
| Oggetti della mappa da `oggetti.json`, pendenze regolabili, terreno ritoccato, Hangar spostato (0.31) | sì | no | sì |

## Cose fatte in modo diverso

- **Musica**: il web la sintetizza nota per nota; Godot suona gli stessi stili resi una volta in file (`scripts/Musica.gd` → `assets/musica/`, 16 battute in loop). Il volume e il passa-basso dei locali visti da fuori sono quelli del web.
- **Radio**: tasto N per cambiare stazione; M resta alla mappa grande (nel web M fa tutte e due le cose insieme).
- **Pulsanti radio** in orizzontale toccano lo zoom (−), come nel web.
- **Sfumature** di Ctx con le texture native (stessa resa, molto più veloci).
- **Città 3D**: ospedale, eliporto, elicottero e aerei generati dai dati (vedi CLAUDE.md).
