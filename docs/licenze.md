# Licenze delle risorse di terzi (G0.10)

Tutto quello che il gioco usa e non abbiamo fatto noi. Le licenze originali stanno accanto ai file, in `assets/terzi/<autore>/<pacchetto>/License.txt`.
I pacchetti interi (zip, progetti Unity/Unreal/Godot, file .blend) restano in `scaricati/` sul PC di Gem e **non vanno su git**.

| Pacchetto | Autore | Licenza | Cosa usiamo | Dove |
|---|---|---|---|---|
| Universal Base Characters (Source) | Quaternius | CC0 1.0 | corpi Regular uomo e donna, capelli, barbe, sopracciglia, texture di pelle, occhi e capelli | `assets/terzi/quaternius/universal_base_characters/` (texture); i corpi sono dentro `assets/personaggi/uomo.glb` e `donna.glb` |
| Animali: mucca, pecora, maiale (base del cinghiale), husky (base del cane) | Quaternius, da poly.pizza | CC0 1.0 | forme e movimenti degli animali, ritoccati da `tools/animali.py`; lepre e pernice sono fatte da noi | `data/animali.bin` |
| Universal Animation Library | Quaternius | CC0 1.0 | 23 animazioni (fermo, cammina, corsa, pugni, colpito, morte, seduto, spinge, guida, parla, salto, atterraggio, arrampicata…) | dentro `assets/personaggi/animazioni.glb` |
| Universal Animation Library 2 | Quaternius | CC0 1.0 | gancio, spinto via, rialzati, braccia conserte, telefono, no, sì, beve… | dentro `assets/personaggi/animazioni.glb` |

Fatte da noi (G0.13), CC0 1.0 come il resto del progetto: grana del suolo della città 3D (`assets/terreno/erba.png`, `terra.png`, `asfalto.png`, `pietra.png`), generate da `tools/texture_terreno.py` con rumore e pennellate casuali, senza foto né texture di altri. Vedi `assets/terreno/LEGGIMI.md`.

Fatte da noi (0.13.2), CC0 1.0: grana delle facciate (`assets/facciate/intonaco.png`, `sassi.png`), generate da `tools/texture_facciate.py` con rumore casuale, senza foto né texture di altri. Vedi `assets/facciate/LEGGIMI.md`. Le foglie degli alberi a carte (0.13.2) usano `assets/pezzi/natura/tex/Leaves_NormalTree_C.png` dello Stylized Nature MegaKit di Quaternius (CC0), già nel progetto.

Catalogo di tutti i pezzi dei kit (anche quelli non usati, gli stile vecchio e quelli che stonano): `data/catalogo_pezzi.json`, tavole in `docs/catalogo/`.

CC0 vuol dire dominio pubblico: niente obbligo di citare, ma Quaternius sta comunque nei crediti (Impostazioni → Crediti → Risorse).

Come si rifanno i file del gioco dai pacchetti: `docs/personaggi-3d.md`.

Pacchetti scaricati e **non usati** (scelta di Gem): Modular Men/Women, Fantasy Races, Bestiary (stile vecchio a facce piatte e un altro scheletro).
