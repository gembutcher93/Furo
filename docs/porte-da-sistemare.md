# Porte 3D da controllare (0.13.2)

Le porte 3D dei locali si calcolano da sole (`Citta3D._prepara_porte`): la porta va sul muro disegnato più vicino al punto 2D
della porta (`door_of`), sotto i portici sul muro del palazzo in fondo al portico. Su 210 ingressi, 210 hanno la porta 3D.
Elenco aggiornato: `--porte` in DebugShot (stampa `PORTE dubbia`). Per guardarne una: `--porta="Nome" --citta3d=1 --vista=1 --zoom=2.4`.
Per spostarne una basta spostare la porta del locale con l'editor (strumento dei locali, `porta`): la porta 3D la segue.

| Locale | Muro a | Coordinate (`--at`) | Com'è |
|---|---|---|---|
| Piz Stop | 6,7 m | 30399,25383 | Sul muro dietro la scalinata della piazzetta: si entra, ma il punto 2D era in mezzo alla piazzetta. Da guardare sul telefono. |
| Bar Il Cantaro | 4,9 m | 30155,25348 | Fila di negozi davanti al Cantaro: porta giusta (foto `docs/prova132/porte-dubbie.jpg`). |
| Pizzeria Sanna | 4,8 m | 30164,25346 | Come sopra: giusta. |
| Tabaccheria Il Mago di Oz | 4,8 m | 30173,25345 | Come sopra: giusta. |
| Kòrte | 4,9 m | 7309,26531 | Fuori paese, non provata. |
| Domo Mia da Gabriele Campus | 8,7 m | 10533,7507 | Fuori paese, non provata. |

Caffè Torino: la porta c'è, sul muro in fondo, ma è sotto la veranda e dall'alto si vede poco.
