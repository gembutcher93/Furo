# Modelli 3D veri (città 3D, G0.8)

Qui vanno i modelli glTF (`.glb`) che sostituiscono quelli generati in codice da `scripts/Citta3D.gd`.

1. **Alleggerire** il modello per il telefono, con Blender in automatico:
   ```
   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -P tools/alleggerisci_modelli.py -- kit/lampione.fbx assets/modelli/lampione.glb --triangoli 400 --texture 512 --altezza 4.8
   ```
   Riduce i poligoni, unisce le mesh, mette il pivot al centro della base (appoggia a terra in 0,0,0), porta la scala in metri,
   rimpicciolisce le texture e scrive il `.glb`. Le auto vanno con il muso verso +X (`--ruota 90` se serve) e `--lunghezza`.
2. **Dirlo al gioco** in `data/modelli3d.json`: `"lampione": {"file": "res://assets/modelli/lampione.glb"}` (con `"scala"` se serve).
   Se il file manca o il campo è vuoto, resta il modello generato.
3. Aprire il progetto nell'editor una volta (o `Godot --headless --path . --import`) perché Godot importi il file.

Oggetti previsti: albero, cespuglio, lampione, panchina, tavolino, cassonetto, panda, berlina, pickup, furgone, ape, carabinieri.
I modelli veri usano i loro materiali (niente colori per istanza). Un modello per oggetto = una draw call per blocco da 250 m.

Budget indicativi per il GT2 Pro: alberi 800–1500 triangoli, lampioni e panchine 200–500, auto 2000–4000, personaggi 5000–8000;
texture 512 per gli oggetti piccoli, 1024 per auto e personaggi.

## G0.10: dai kit di Quaternius

- Alberi (CommonTree_1 e _5) e cespuglio (Bush_Common) dello Stylized Nature MegaKit provati e scartati: ridotti, le foglie diventano triangoli marroni; interi, la GPU passa da 2 a 5–8 ms sul PC; il cespuglio ha foglie rossastre. Restano quelli generati.
- Lampioni, panchine, cassonetti, pozzi e fontane **non** ci sono nelle versioni Standard dei kit Downtown City e Medieval Village:
  restano quelli generati. Il catalogo di tutti i pezzi è in `docs/catalogo/` (tavole) e `data/catalogo_pezzi.json`.
