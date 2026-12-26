# Prestazioni 0.13.3

Misure sul PC (GTX 1060, 1920×864, qualità media, giorno) con `sh tools/misura.sh release` e `debug`: sei tappe da 4 s, stessi punti.
I ms del telefono li misura Gem con "Prova prestazioni": qui non ce ne sono.
GPU = schermo + suolo 2D (fino alla 0.13.2 il rapporto non contava il suolo).

## Partenza (0.13.3 prova 1, dopo la parte 0)

| Tappa | tipo | CPU totale | logica | mondo 2D | HUD | città 3D | audio | GPU | peggiore |
|---|---|---|---|---|---|---|---|---|---|
| Piazza, Dall'alto | release | 11,6 | 4,04 | 3,82 | 2,02 | 0,68 | 0,60 | 1,6 | 25,0 |
| Piazza, Media | release | 15,6 | 5,01 | 5,75 | 1,98 | 0,99 | 1,27 | 2,1 | 23,6 |
| Piazza, Inclinata | release | 15,8 | 5,09 | 5,86 | 2,01 | 1,04 | 1,29 | 2,2 | 22,3 |
| Auto, Dall'alto | release | 17,8 | 7,54 | 4,91 | 2,23 | 1,65 | 0,84 | 1,8 | 48,9 |
| Auto, Inclinata | release | 20,9 | 9,35 | 6,37 | 2,04 | 1,83 | 0,64 | 2,3 | 26,8 |
| Bar Taras | release | 3,4 | 0,33 | 0,81 | 0,94 | 0,29 | 0,52 | 1,2 | 16,7 |
| Piazza, Dall'alto | debug | 14,5 | 5,51 | 4,43 | 2,43 | 0,95 | 0,67 | 3,8 | 41,8 |
| Piazza, Media | debug | 20,4 | 7,21 | 7,03 | 2,31 | 2,53 | 0,78 | 3,0 | 94,4 |
| Piazza, Inclinata | debug | 20,4 | 7,05 | 7,43 | 2,38 | 2,17 | 0,80 | 3,1 | 116,0 |
| Auto, Dall'alto | debug | 22,0 | 9,43 | 5,72 | 2,48 | 2,67 | 1,01 | 2,5 | 104,3 |
| Auto, Inclinata | debug | 28,4 | 11,35 | 7,58 | 2,37 | 5,00 | 1,42 | 3,4 | 129,5 |
| Bar Taras | debug | 4,0 | 0,38 | 0,96 | 1,11 | 0,34 | 0,60 | 1,6 | 16,7 |

## Parte 7: disegnare solo quello che si vede (release)

Numeri scelti: celle da **62,5 m** (4×4 per blocco da 250 m, `N_CELLE`; arredi e cespugli da 125 m), alberi pieni fino a 26 m, leggeri fino a 170 m,
una palla sola oltre, spariti a 420 m; arredi piccoli fino a 150 m; contorno e ombra dei personaggi fino a 16 m; città fino a 280 m dal bersaglio, chiusa dalla foschia.

| Tappa | triangoli + ombre prima (mila) | dopo | draw call dopo (+ ombre) | città 3D ms prima → dopo |
|---|---|---|---|---|
| Piazza, Dall'alto | 81 + 44 | 29 + 26 | 30 + 29 | 0,68 → 0,74 |
| Piazza, Media | 86 + 54 | 35 + 28 | 39 + 38 | 0,99 → 1,08 |
| Piazza, Inclinata | 86 + 43 | 36 + 27 | 47 + 37 | 1,04 → 1,22 |
| Auto, Dall'alto | 134 + 79 | 35 + 21 | 50 + 78 | 1,65 → 1,75 |
| Auto, Inclinata | 140 + 110 | 44 + 37 | 70 + 86 | 1,83 → 1,91 |
| Bar Taras | 351 + 351 | 96 + 96 | 14 + 11 | 0,29 → 0,31 |

- Il guadagno è di GPU (triangoli) e nei picchi, non nella CPU media. I ms di GPU di due giri diversi non si confrontano (la scheda cambia frequenza da sola: 1556, 980 e 1024 MHz in tre giri).
- Picchi (debug): "blocco messo in scena" sparito dai fotogrammi peggiori; un personaggio nuovo da 80–160 ms a circa 1 ms (il primo di ogni corpo 28–50).
- **Celle da 125 m** (`--celle=2`): 54 + 34 mila triangoli in piazza Inclinata, 98 + 62 in auto, e solo 6–9 draw call in meno: restano quelle da 62,5.
- **Provato e tolto, occlusione** (i muri dei blocchi come `ArrayOccluder3D`): stessi triangoli (36 contro 36, 34 contro 35), +0,35 ms di CPU del motore. Le viste sono dall'alto: i palazzi nascondono poco.

## Parte 5: il suolo dipinto una volta (release)

`scripts/Suolo3D.gd`: due texture ad anello, 160 m a 16 px/m (piastrelle da 16 m) e 400 m a 6,4 px/m (da 40 m); fuori la mappa piccola.
Memoria: **52 MB fissi** (29 in qualità bassa), non crescono mai: la piastrella nuova va al posto di quella più lontana. Di norma si dipinge 1 piastrella per fotogramma, 8 dopo un viaggio.
Quello che si muove sta in un velo da 1024 px disegnato solo se c'è qualcosa.

| Tappa | mondo 2D ms prima → dopo | CPU totale prima → dopo |
|---|---|---|
| Piazza, Dall'alto | 3,82 → 0,79 | 11,6 → 8,7 |
| Piazza, Media | 5,75 → 1,00 | 15,6 → 11,0 |
| Piazza, Inclinata | 5,86 → 1,05 | 15,8 → 12,1 |
| Auto, Dall'alto | 4,91 → 2,03 | 17,8 → 16,2 |
| Auto, Inclinata | 6,37 → 0,86 | 20,9 → 18,9 |

- Suolo sulla GPU: da circa un terzo del totale a quasi zero (0,0 ms misurati a regime; prima 0,2–0,7 a 1556 MHz e 0,4–1,1 a 980 MHz).
- Tolto perché col 3D non serviva: chiome 2D degli alberi dipinte e mai viste, prove "sopra o sotto i tetti" dei pedoni, porte 2D a terra, cerchi di tutte le missioni anche a chilometri (anche in 2D), pista di Chilivani, pullman, muraglioni, ponti e insegne ridisegnati a ogni fotogramma.
- Le fontane di piazza Garibaldi e Cantareddu sono in 3D con l'acqua mossa dallo shader (prima 2,3 ms di GDScript nella vista Media e Inclinata), circa 900 triangoli in tutto.

## Parte 4: la logica (release)

| Tappa | logica ms prima → dopo | auto | pedoni | urti |
|---|---|---|---|---|
| Piazza, Dall'alto | 4,47 → 1,6–1,7 | 1,80 → 0,4–0,5 | 0,99 → 0,30 | 0,90 → 0,20 |
| Piazza, Media | 6,59 → 1,9–2,2 | 3,33 → 0,4–0,9 | 1,56 → 0,60 | 0,93 → 0,24 |
| Piazza, Inclinata | 7,02 → 1,9–2,3 | 3,64 → 0,4–0,9 | 1,74 → 0,65 | 0,92 → 0,24 |
| Auto, Dall'alto | 8,41 → 2,5–3,1 | 3,74 → 0,4–1,0 | 1,88 → 0,61 | 0,90 → 0,26 |
| Auto, Inclinata | 9,42 → 3,0–3,6 | 4,63 → 0,5–1,5 | 2,20 → 0,76 | 0,95 → 0,28 |

Due numeri = due misure: il traffico è a caso e un'auto ferma contro un muro costa più delle altre.

- **Griglia delle collisioni** (`G.cel`, celle da 1 m, riempita quando serve): dice subito "qui non c'è niente". `--bench` la confronta con la prova vera su 90.000 punti (piazza, Cantaro, Cantareddu, ospedale, stazione): 0 errori.
- `drive_core` guarda i pezzi di strada vicini invece di tutte le strade della cella: 32 → 12 µs, 0 differenze su 120.000 prove col vecchio.
- `terr_d` (pendenza ritoccata) costruiva quattro stringhe a ogni chiamata: chiavi intere, 20 → 8 µs ogni due chiamate.
- Turni: fuori vista 10 passi al secondo; col 3D, in vista ma oltre 25 m, 30 al secondo con la posizione delle auto anticipata; vicino al giocatore, la sua auto e chi insegue sempre. Col 2D puro chi è in vista fa ogni passo come prima.
- Auto parcheggiate: niente fisica finché sono ferme; tra loro si provano ogni 30 passi. Pulsante azione cercato 12 volte al secondo finché non c'è niente da fare.

**Sopra 1,5 ms resta** (Inclinata e in auto): fisica delle auto vicine ai muri (`car_hits` → `car_blocked` → `solid_at`, `veg_c`, `forest_at`: fino a 24 prove da 20 µs per auto), pedoni lungo le case, auto del giocatore. In C++ (GDExtension) queste funzioni andrebbero circa 20–50 volte più veloci (stima, non misurata): si risparmierebbero 1–2 ms su PC nei casi peggiori. Non fatto: serve l'ok di Gem.

## Parte 3: l'audio (release)

| Tappa | audio ms prima → dopo |
|---|---|
| Piazza (tre viste) | 0,56–1,07 → 0,02–0,03 |
| Auto | 0,59–0,67 → 0,03 |
| Bar Taras | 0,51 → 0,02 |

- Vento, brusio, motore, aereo, elicottero, vento e launeddas dell'intro, accordo finale: registrazioni in `assets/suoni/` (1,1 MB, circa 0,3 nell'APK) fatte da `tools/suoni.gd`. Motore e vento cambiano con `pitch_scale` e volume; i passa-basso li fanno i bus di Godot.
- Effetti (`tone`, `noise`): resi in un thread la prima volta e riusati; quelli più comuni all'avvio. I passi hanno quattro versioni.
- Confronto vecchio/nuovo registrando l'uscita, 12 suoni: volume entro 0,4 dB (aereo -3 dB), timbro uguale o appena più pulito.
- Tolto il bordone vecchio del menu: non lo usava più nessuno (c'è la musica).

## Parte 8: caricamento

PC, release, dall'apertura del programma a "Tocca per iniziare" (`--boot --tocca --gioca --citta3d=1`). Sul telefono è da misurare.

| Fase | prima | dopo |
|---|---|---|
| motore e script (fino a `_ready`) | 2,8 s | 2,8 s |
| mappa (thread) e aggancio | 9,3 s | 3,6 s |
| mappa piccola | 3,3 s | 0,5 s |
| menu 3D | 3,9 s | 0,1 s |
| personaggi | 2,0 s | 1,6 s |
| materiali | 0,4 s | 0,6 s |
| zona di partenza | 7,3 s | 3,3 s |
| **pronto** | **19,3 s** | **9,6 s** |

Le fasi dopo la mappa vanno insieme, quindi non si sommano.

- **Dati pronti** (`scripts/Pronti.gd`, `tools/prepara.sh`, lanciato da `tools/esporta.sh`): mappa già corretta e decodificata, scale già tagliate, mappa piccola, mappa del paese, colline, case e alberi del menu. Sono in `data/pronti` (26 MB, non su git) e finiscono nell'APK. Ogni file ha l'impronta dei dati da cui nasce: con dati nuovi o con bozze dell'editor si rifà il conto e il risultato resta in `user://pronti` (con le bozze la prima apertura è a 15 s sul PC, poi come le altre).
- **Conti più furbi**, che servono anche quando i dati non sono pronti: scale 3,2 → 0,1 s (solo le strade delle celle vicine), correzioni 1,6 → 0,35 s (si decodifica solo quello che è vicino).
- **Priorità**: i compiti in fila usavano il 30% dei thread; sulla schermata iniziale ora li usano tutti, e il thread principale fa pezzi da 14 ms invece di 3-4.
- **Triangoli del menu**: da 1.222.000 a 345.000 in verticale e circa 400.000 in orizzontale. Un terzo dei triangoli delle chiome aveva area zero; colline e boschi sono a settori e quelli fuori vista non si disegnano. Foto a tempo fermo uguali a occhio.
- **Controlli**: impronta di strade, archi, scale, nodi e case identica a prima (`--bench`); mappa grande uguale pixel per pixel; guida uguale al web; ricarica dell'editor con le bozze, porte, viaggi e arresti a posto.
- Resta il salto subito dopo il tocco (126-148 ms, dentro i primi 3 secondi).

## Parte 6: HUD, risoluzione, fotogrammi al secondo

PC, release (`sh tools/misura.sh release`), HUD con minimappa e pulsanti:

| Tappa | HUD prima → dopo |
|---|---|
| Auto, Dall'alto | 2,21 → 0,47 ms |
| Auto, Inclinata | 2,19 → 0,52 ms |
| Bar Taras | 0,97 → 0,13 ms |

- **HUD a pezzi**: stato, obiettivo, icone, minimappa e pulsanti hanno ognuno il suo disegno e si rifanno solo quando cambia quello che mostrano. La minimappa sposta la texture già pronta, la freccia sta sopra per conto suo. Foto vecchio/nuovo uguali in tutti gli stili, nei due orientamenti.
- **Risoluzione 3D automatica** (Impostazioni → Grafica, accesa): se la scheda grafica non sta nei tempi scende a passi fino al 60%, poi risale (soglie riviste nella 0.13.3.1). L'HUD resta nitido. La logica è provata con `--bench`; sul PC non serve mai, quindi **l'effetto vero si vede solo sul telefono**.
- **Fotogrammi al secondo**: 30, 60 (predefinito), 90, 120 al massimo. Durante la prova dal pannello la risoluzione resta fissa, altrimenti i numeri non si confrontano.
- **Ritmo dei fotogrammi su Android** (Swappy): **scelta sbagliata, corretta nella 0.13.3.1**. Avevo messo `swappy_mode=0` pensando che spegnesse gli fps automatici; in Godot 4.7.2 li accende (0 e 2 sono scambiati), e il telefono restava a 30.
- **Thread di disegno separato**: provato e **scartato**. Stessa CPU, un salto da 57 ms e un errore di Godot sulle immagini.
- **Sessione di 10 minuti** (`--sessione=600`, posti a caso ogni 6 secondi, a piedi e in auto): 58,3–59,9 fps dall'inizio alla fine, nessun calo. Memoria video tra 1430 e 1860 MB senza salire nel tempo, nodi stabili; gli oggetti di Godot crescono del 5% (104 → 109 mila). I fotogrammi oltre 33 ms (0–5 ogni 30 s, fino a 149 ms) capitano con i salti da un posto all'altro, che nel gioco normale sono solo viaggi e risvegli.
- Corretto un blocco nato nella parte 8: entrando in un interno col 3D mentre i personaggi si preparavano, il gioco si fermava.

## Parte 9: ritocchi alla grafica

- Facciate: colore e seme del palazzo passano allo shader senza interpolazione (niente righe sbagliate sui bordi) e i dettagli delle finestre sfumano solo oltre 22 cm di muro per pixel (prima 9).
- Piazza Garibaldi: i due cerchi verdi accanto al gazebo sono due alberi piccoli. Sono i "filari" della mappa: vale per tutti e 25, solo col 3D (il 2D è come prima). Gli alberi nati nella pietra hanno il quadrato di terra di 1 m con la cornice di 10 cm.
- Studio: i clienti hanno la testa sul cuscino in tutte e tre le postazioni.
- Anelli di minimappa e pulsanti chiusi (mancava l'ultimo pezzo di ogni cerchio pieno, in tutto il gioco); "45°" dentro il pulsante anche nello stile rotondo.

## Fine (0.13.3, dopo la parte 9)

| Tappa | tipo | CPU totale | logica | mondo 2D | HUD | città 3D | audio | fps medio | peggiore |
|---|---|---|---|---|---|---|---|---|---|
| Piazza, Dall'alto | release | 5,0 | 1,77 | 0,87 | 0,46 | 1,55 | 0,03 | 60 | 16,7 |
| Piazza, Media | release | 5,2 | 2,39 | 0,95 | 0,32 | 1,10 | 0,02 | 60 | 16,7 |
| Piazza, Inclinata | release | 5,7 | 2,59 | 1,13 | 0,32 | 1,22 | 0,03 | 60 | 16,7 |
| Auto, Dall'alto | release | 6,8 | 3,30 | 1,26 | 0,50 | 1,22 | 0,03 | 60 | 16,7 |
| Auto, Inclinata | release | 7,0 | 3,28 | 0,80 | 0,55 | 1,79 | 0,03 | 60 | 16,7 |
| Bar Taras | release | 2,2 | 0,34 | 0,86 | 0,12 | 0,31 | 0,02 | 60 | 16,7 |
| Piazza, Dall'alto | debug | 5,8 | 1,87 | 1,03 | 0,57 | 1,95 | 0,03 | 60 | 17,1 |
| Piazza, Media | debug | 5,6 | 2,31 | 1,08 | 0,40 | 1,39 | 0,03 | 60 | 16,7 |
| Piazza, Inclinata | debug | 5,9 | 2,33 | 1,09 | 0,39 | 1,60 | 0,03 | 60 | 16,7 |
| Auto, Dall'alto | debug | 9,0 | 3,24 | 2,19 | 0,89 | 2,17 | 0,04 | 58 | 64,6 |
| Auto, Inclinata | debug | 8,8 | 3,69 | 0,95 | 0,56 | 3,03 | 0,04 | 60 | 16,7 |
| Bar Taras | debug | 2,5 | 0,40 | 1,01 | 0,15 | 0,37 | 0,03 | 60 | 16,7 |

La GPU non si confronta: la scheda del PC cambia frequenza da sola (1,2–4,2 ms secondo la prova).

APK release: 84 MB (la prova 1 era 58,6): la differenza sono i dati pronti della parte 8.

## 0.13.3.1: il blocco a 30 fps

Rapporto di Gem dal Realme GT2 Pro (0.13.3 release, qualità media): 33,3 ms fissi in tutte le tappe.

| Tappa | fps | CPU ms | GPU ms |
|---|---|---|---|
| Piazza Garibaldi a piedi | 30 | 15,3 | 13,3 |
| Cantaro a piedi | 30 | 15,1 | 12,1 |
| In auto in centro | 30 | 17,7 | 12,2 |
| Piazza, Inclinata | 30 | 16,1 | 13,7 |
| In auto, Inclinata | 30 | 18,2 | 14,0 |
| Dentro il bar Taras | 30 | 10,0 | 11,7 |

Questi ms non dicono quanto è veloce il gioco: a 30 fissi il telefono probabilmente abbassa le frequenze.

- Tolta `swappy_mode=0`: torna il valore predefinito 2 (il perché in `CLAUDE.md`).
- Risoluzione automatica: scendeva già con la GPU al 60% del tempo, quindi col blocco finiva al minimo senza guadagnare niente. Ora serve l'85%, si ferma dopo due gradini inutili e risale quando la GPU ha margine.
- Rapporto: in testa limite di fps, Swappy e risoluzione automatica; "limite: ritmo dei fotogrammi" quando è fermo a 33,3 ms con CPU e GPU sotto 16,7.
- Due APK per decidere sul telefono: A (questa configurazione) e B (uguale, con `enable_frame_pacing=false`).
