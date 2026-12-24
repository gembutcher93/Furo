# Grana del suolo della città 3D (G0.13)

Quattro texture grigie da 256 px, ripetibili senza giunture, media 128 (cioè "nessun cambio"):
`erba.png` (pennellate quasi verticali su macchie), `terra.png` (macchie morbide, qualche sassolino),
`asfalto.png` (grana fine e inerti chiari), `pietra.png` (lastre irregolari con le fughe).

- Fatte da noi con `python tools/texture_terreno.py` (seme fisso, si rifanno uguali). CC0, vedi `docs/licenze.md`.
- Le usa `shaders/c3d_suolo.gdshader`: il materiale di ogni punto si riconosce dal colore del 2D lì sotto
  (`materiale()`: verde o salvia = erba, caldo e saturo = terra, grigio scuro = asfalto, chiaro poco saturo = pietra),
  quindi segue sempre quello che si vede, anche dopo le correzioni dell'editor. Il colore viene moltiplicato per
  `1 + (grana - 0,5) × forza`: in media resta quello del 2D. Il 2D non le usa.
- Fissate al suolo in metri (erba 2,2 m e 17 m per le macchie larghe, terra 4, asfalto 2,5, pietra 3), mipmap e
  anisotropia: niente sfarfallio. Spente negli interni.
- I ciuffi d'erba 3D (`shaders/c3d_ciuffi.gdshader`, `Citta3D._ciuffi_agg`, qualità media e alta) usano lo stesso conto
  sul colore per decidere se un ciuffo sta sull'erba, e saltano i punti dentro gli edifici.
