# Grana delle facciate della città 3D (0.13.2)

Due texture da 256 px, ripetibili senza giunture, fatte da noi con `python tools/texture_facciate.py` (seme fisso). CC0, vedi `docs/licenze.md`.

- `intonaco.png` (grigio, media 128 = nessun cambio): grana fine, macchie chiare larghe, colature verticali.
  `c3d_facciata` la usa a 2,6 m (grana) e a 13 m (macchie), e per il bordo irregolare dello zoccolo e l'umidità che sale.
- `sassi.png`: muro di pietra a vista, 8 file di pietre. Grigio = tono della pietra, alfa = malta (255 = malta).
  Circa una casa vecchia su 12 (2–3 piani, non i palazzi moderni) è di pietra a vista; la scelta dipende dal seme della casa.

Coordinate in metri sul muro (campata = 3 m). Mipmap e anisotropia; da lontano (più di 9 cm di muro per pixel) i dettagli
delle finestre sfumano nel muro, così le finestre lontane non sfarfallano nelle viste inclinate.
