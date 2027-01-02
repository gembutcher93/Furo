# Ozieri dall'alto: appunti dal video del drone

Fonte: video pubblico di un volo FPV (3 min 33 s, 1270×714), dato da Gem. Si guarda e basta: niente fotogrammi, ritagli o texture nella repo o nel gioco. Il file e i fotogrammi stanno solo sul PC (`scaricati/drone/`, fuori da git; `f/NNN.png` = il più nitido di ogni secondo).

## Cosa si vede, secondo per secondo
| Secondi | Zona | Serve per |
|---|---|---|
| 0–28 | centro storico verso il colle; a sinistra un campanile a punta | tetti, altezze a gradoni, palazzi lunghi in cima |
| 28–36, 120–172 | chiesa bianca con campanile, orologio e statua con la croce (Santa Lucia, detto da Gem) | chiesa e case attorno |
| 36–68, 176–196 | fila di case verso la valle; campanile a cupola (Cattedrale) sullo sfondo; palazzi arancioni di 4–5 piani | colori, altezze, file strette |
| 80, 196–208 | campanile con la cupola, edifici lunghi coi tetti rossi vicino | Cattedrale e dintorni |
| 92–96, 108–116 | vicoli dritti visti da sopra | larghezza delle case (4–8 m), muri ciechi sui fianchi |
| 100–104 | piazza Cantareddu dall'alto | palazzo rosa lungo, fasce chiare a terra, aiuole, alberi grandi e auto |

## Cosa non torna nel gioco (0.15.0)
- Un isolato è una sagoma sola: un tetto enorme e ondulato, una sola altezza. Nella realtà sono case strette, ognuna col suo tetto e la sua altezza (sbalzi di 1–3 m).
- Tetti: rosa salmone, mattone spento, marroncino, qualcuno grigio. Nel gioco arancione acceso e uniforme.
- Facciate: soprattutto bianco, crema, giallino e grigio caldo; rosa, ocra e arancio sono poche.
- Finestre: piccole, rade, irregolari; i fianchi sono spesso muri ciechi. Nel gioco una griglia fitta.
- Terrazze e coperture piane grigie in mezzo ai tetti, circa una casa su dieci.

## Chiesa di Santa Lucia
Corpo bianco con fasce grigie sotto i tetti; navata alta a due falde, ali più basse con tetti a una falda, finestre a lunetta. Il campanile è staccato verso la strada: fusto chiaro quadrato, orologio, cornicione con balaustra, guglia di pietra a punta, in cima la statua con la croce.

## Non chiaro
- Il punto esatto da cui è ripreso ogni fotogramma (il drone gira in fretta): la divisione delle case è verosimile, non rilevata.
- Le altezze in metri: si leggono solo i piani e i confronti tra vicini.

## Fatto nella 0.15.2
- Gli isolati sono divisi in case strette (4–8 m), ognuna con la sua altezza, il suo colore e il suo tetto a due falde; una su dieci ha la terrazza; fianchi ciechi, meno finestre, colori più chiari. Vale per tutto il paese, tranne i palazzi moderni e quelli col loro modello.
- Santa Lucia: navata, ali, transetto, campanile con orologio, balaustra, guglia e statua.
- Piazza Garibaldi coi portici, e la zona dal Logudoro alla Curva del Gobbo (dalle foto di Gem).

## Differenze tra le fonti
- **Casetta a 30219,25142** (davanti al commissariato, sul parcheggio dei condomini): nelle foto non c'è, ma l'ha messa Gem con l'editor il 14 dicembre. È rimasta. Se non serve si toglie dall'editor.
- **Santa Lucia**: dal video si vede che il campanile sta nel rientro a sud-ovest; che la facciata col portone sia a sud è la lettura più probabile, non certa.
- **Logudoro**: nei dati è una sagoma sola a L; le due torri più indietro sono messe dalle foto.
- **Comune**: nei dati è un contorno unico; l'altezza diversa dei due corpi viene dalle foto.
- **Parcheggi dei portici**: nei dati erano in fila lungo la strada, nelle foto sono in diagonale. Valgono le foto (solo nella città 3D).

## Cosa si potrebbe sistemare dopo, dal più visibile
1. Cattedrale: cupole del campanile e tetti attorno, da confrontare col video (secondi 80 e 196–208).
2. I palazzi lunghi in cima al colle (secondi 0–28): oggi sono case divise, nel video sono edifici unici.
3. Altezze a gradoni nel centro: i palazzi arancioni di 4–5 piani (secondi 36–68) sono più alti dei vicini.
4. Vicoli dritti (secondi 92–96, 108–116): larghezza e selciato.
5. Antenne, parabole e panni stesi sulle terrazze: si vedono ovunque, costano poco.
6. Le altre chiese: oggi hanno muri lisci e tetto, senza un modello loro.
