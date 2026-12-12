#!/bin/sh
# G0.11: tavola di controllo dei vestiti in 4 pose (fermo, braccia su, pugno, corsa), uomo e donna → docs/prova11/vestiti-pose.png
cd "$(dirname "$0")/.."
for r in 0 1 2 3 4 5 6 7 8 9 10; do
  C:/Godot/Godot.exe --path . --resolution 1800x620 --script res://scripts/Vetrina3D.gd -- --vetrina=vestiti --riga=$r --foto=$(pwd)/tools/shots/vr$r.png >/dev/null 2>&1
done
python - <<'PY'
from PIL import Image
ims = [Image.open(f'tools/shots/vr{r}.png').convert('RGB').crop((0, 90, 1800, 620)) for r in range(11)]
W = Image.new('RGB', (1800, 530 * 11))
for i, im in enumerate(ims): W.paste(im, (0, 530 * i))
W.resize((1200, int(530 * 11 * 1200 / 1800))).save('docs/prova11/vestiti-pose.png', optimize=True)
PY
