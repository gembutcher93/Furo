#!/bin/sh
# G0.11/G0.12: tavola di controllo dei vestiti in 4 pose (fermo, braccia su, pugno, corsa), uomo e donna, nei tre livelli
# di dettaglio: grande il livello pieno, sotto in piccolo (come da lontano) il medio e quello dei passanti lontani
# → docs/prova12/vestiti-pose.png
cd "$(dirname "$0")/.."
for r in 0 1 2 3 4 5 6 7 8 9 10; do for l in 0 1 2; do
  C:/Godot/Godot.exe --path . --resolution 1800x620 --script res://scripts/Vetrina3D.gd -- --vetrina=vestiti --riga=$r --livello=$l --foto=$(pwd)/tools/shots/vr$r-$l.png >/dev/null 2>&1
done; done
python - <<'PY'
from PIL import Image, ImageDraw
H = 530 + 265
W = Image.new('RGB', (1800, H * 11), '#ffffff'); d = ImageDraw.Draw(W)
for r in range(11):
    im = lambda l: Image.open(f'tools/shots/vr{r}-{l}.png').convert('RGB').crop((0, 90, 1800, 620))
    W.paste(im(0), (0, H * r)); W.paste(im(1).resize((900, 265)), (0, H * r + 530)); W.paste(im(2).resize((900, 265)), (900, H * r + 530))
    d.text((10, H * r + 540), 'dettaglio medio', fill='#c00'); d.text((910, H * r + 540), 'passanti lontani (< 3.000 triangoli)', fill='#c00')
W.resize((1200, H * 11 * 1200 // 1800)).quantize(128).save('docs/prova12/vestiti-pose.png', optimize=True)
PY
