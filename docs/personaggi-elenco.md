# Personaggi con nome o ruolo (G0.10)

Con la città 3D accesa ogni persona del mondo è in 3D:
- i pedoni li gestisce `Citta3D._personaggi`: i 12 più vicini in 3D, gli altri restano disegnati sul suolo;
- tutti gli altri passano da `draw_person`, che li mette in `G.persone_3d` invece di disegnarli. `Citta3D._fissi` li fa in 3D: con la ricetta col nome (`data/personaggi.json → personaggi`) se l'aspetto 2D è uno di quelli dell'elenco, altrimenti dall'aspetto 2D (`da_look`).

Dentro gli edifici la città 3D si spegne, quindi lì restano i disegni finché non ci sono gli interni 3D (parte 5).

I personaggi parlano con la posa "parla" e il 2D li gira già verso il giocatore. Le **persone vere** stanno solo in positivo; Aldo mai con il cognome.

| Personaggio | Chi | Dove | Ricetta | Posa / animazione | Foto di riferimento |
|---|---|---|---|---|---|
| GemButcher | il giocatore (persona vera) | ovunque | `gembutcher` | cammina, corre, pugni, auto | `gembutcher-fronte.jpg` |
| Rai | guardia della sbarra (vera) | sbarra dell'ospedale Segni | `rai`: calvo, pizzetto rossiccio, occhiali a goccia, divisa | braccia conserte, parla | `rai lo sbirro-fronte.jpeg` |
| Dott. Antonio Manunta | nefrologo (vero) | ospedale, 3° piano (interno) | `manunta`: camice bianco | parla, cammina nel reparto | `Dr. Manunta.jpeg` |
| Alessia | pizzeria Supio (vera) | interno della pizzeria | `alessia`: berretto, occhiali tondi, felpa nera | seduta che parla | `Alessia.jpeg` |
| Luca | tatuatore (vero) | studio (interno) | `luca`: maglietta nera, barba curata | lavora (ripara) | `luca tattoer-fronte.jpeg` |
| Vicky (Vittoria) | tatuatrice (vera) | studio (interno); a Oschiri al Rosso 27 | `vicky`: capelli lunghi neri, giaccone nero | telefono, parla | `vicky tattoer-fronte.jpeg` |
| Aldo | reception dello studio (vero), calvo | studio (interno) | `aldo` | seduto | — |
| Luciennn | DJ dell'Hangar 07014 (vero) | Hangar (interno) | `luciennn`: giubbotto rosso | balla | — |
| Carlo | bar Taras sotto i portici (vero, d'accordo) | bar Taras (interno) | `carlo`: tuta rossa e blu | parla (crolla sul tavolo: 2D) | — |
| Bachisia | panadas (inventata) | Oschiri, Rosso 27 | `bachisia`: grembiule | parla | — |
| Tziu Gavinu | anziano (inventato) | Oschiri | `gavinu`: coppola, giacca | fermo | — |
| Tzia Bonaria, Tzia Annetta, Tziu Larentu, Tzia Peppina, Antoni, Tziu Bachis | danno le commissioni (inventati) | per il paese (Tula per Peppina) | dall'aspetto 2D (`da_look`) | fermi, girati verso il giocatore | — |
| Scagnozzi / Corvos, il Commendatore, Su Corvu | cattivi (inventati) | missioni | dall'aspetto 2D | cammina, pugni, colpito, a terra | — |
| Tipo col cappuccio | spacciatore (inventato) | di notte, posti inventati | dall'aspetto 2D | fermo | — |
| Infermiera, agente allo sportello, il furbo della sbarra, clienti | ruoli | ospedale, commissariato, negozi | dall'aspetto 2D | fermi o camminano | — |
| Supio, Marilena, Timpanari | voci (telefono, dialoghi) | — | — | — | — |

**Testarossa** (signore anziano ai portici, persona vera): il prompt lo nomina, ma nel 2D non c'è (niente aspetto, posto o battute), quindi non l'ho inventato. Serve da Gem: dove sta, com'è vestito, cosa dice (o una foto).

Animali: i pacchetti di Quaternius che abbiamo non ne hanno (solo una testa di cavallo per i rig), quindi restano disegnati in 2D sul suolo.
