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
