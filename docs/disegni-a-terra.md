# Disegni a terra col 3D acceso (inventario, 0.14.1)

Col 2D non cambia niente. Con la **città 3D accesa** un oggetto disegnato a terra si vede solo se è davvero piatto; tutto il resto o è un modello 3D o non si disegna.

Nel codice: `solo2d = true` su una voce di `DECOR` (o sull'oggetto passato a `statico()`) = col 3D non si disegna; `misto = true` = il pavimento resta e gli oggetti no (il disegno controlla `senza_ogg`). I modelli sono in `scripts/Arredi3D.gd`.

## Restano a terra (sono piatti davvero)

| Cosa | Dove |
|---|---|
| Strisce, stalli, frecce, scritte sull'asfalto, pezze dei tetti coperti | strade, parcheggi, ospedale, Curva del Gobbo |
| Pavimenti, ciottoli, porfido, cotto, vialetti, aiuole piatte | piazza Garibaldi, Cantareddu, Cantaro, San Sebastiano |
| Pista, numeri e cerchio dell'elicottero | Chilivani |
| Binari e traversine | stazione |
| Fila di segnali gialli e neri in cima alla rampa | Cantareddu: le auto ci passano sopra |
| Acqua delle fontane | è animata nello shader, il bordo è in 3D |

## Avevano già il 3D: tolto il doppione

Sbarra di Rai, sbarra del parcheggio, pullman e pensilina, panchine e statua di piazza Garibaldi, veranda e gazebo, palco (ora una pedana di legno che segue il terreno: da un lato finiva sotto terra), giochi, tavolini e siepi del Cantaro, muretti, oggetti messi con l'editor, scalinate (sotto i gradini resta pietra liscia, non un buco; una scala senza gradini 3D tiene il disegno).

## Non avevano il 3D: fatti in questa versione

| Cosa | Note |
|---|---|
| Cabina di Rai | ci si entra; anche nel catalogo dell'editor |
| Palina BUS, cartello STAZIONE | scritti da due lati, fuori dalla strada |
| Cancello, transenne e cartello del pronto soccorso | ospedale |
| Recinto del parcheggio con la catena, cartello "P 2 €" | ospedale |
| Bollardi del pedonale, paletti a scomparsa, senso vietato | i paletti si alzano e si abbassano |
| Insegna sulla porta e recinzione dei binari | Chilivani |
| Hangarino in lamiera | aeroporto |
| Scale, chiosco, cartelli P, soletta della rampa, gazebo, tavolini, fioriera, bordo della fontanella, paletti | Cantareddu |
| Sbarra e paletti messi con l'editor | prima erano solo disegnati |
| Porte, canestri, reti da tennis e pallavolo di tutti i campi (0.16.1) | le righe restano a terra |
| Distributori: pensiline, pompe, chioschi e totem (0.16.2) | nel 3D le pompe dipinte non ci sono più; a terra il piazzale con le strisce gialle |

## Restano disegnati, e perché

| Cosa | Perché |
|---|---|
| Cinghiali, pecore e mucche | arrivano in 3D con la caccia (0.15) |
| Adesivi coi codici e il loro paletto, graffito | si devono leggere e inquadrare: da vedere con Gem |
| Oggetti delle missioni (cassa, manifesti, panada, segni delle gomme) e soldi a terra | si rifanno insieme alle missioni |
| Aiuola del Bar Italia (Cantareddu) | è bassa, con la siepe dipinta: si può alzare più avanti |
| Mobili dei negozi col disegno sopra | 0.14.2, negozi e bar veri |
| Passanti lontani | sono piatti di proposito, per la fluidità |
| Palazzi, tetti, tettoie, alberi | col 3D hanno già i loro strati spenti |
