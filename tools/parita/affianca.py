# Mette affiancate le due immagini (web app a sinistra, Godot a destra) con le etichette, per docs/parita/.
# Uso: python tools/parita/affianca.py web.png godot.png uscita.png "titolo"
import sys
from PIL import Image, ImageDraw, ImageFont
a, b, out = sys.argv[1:4]; titolo = sys.argv[4] if len(sys.argv) > 4 else ''
A = Image.open(a).convert('RGB'); B = Image.open(b).convert('RGB').resize(A.size)
W, H = A.size; k = 0.5
A = A.resize((int(W * k), int(H * k))); B = B.resize((int(W * k), int(H * k)))
M = Image.new('RGB', (A.width * 2 + 24, A.height + 70), (20, 24, 29))
M.paste(A, (0, 70)); M.paste(B, (A.width + 24, 70))
d = ImageDraw.Draw(M)
try: f = ImageFont.truetype('assets/fonts/Rubik.ttf', 30)
except Exception: f = ImageFont.load_default()
d.text((10, 18), 'Web app (Resolza 0.22)', fill=(242, 182, 50), font=f)
import re
ver = re.search(r'VERSIONE := "([^"]+)"', open('scripts/Furo.gd', encoding='utf-8').read()).group(1)
lab = 'Godot (FURO ' + ver + ')'
d.text((M.width - 10 - d.textlength(lab, font=f), 18), lab, fill=(242, 182, 50), font=f)
if titolo: d.text((M.width // 2 - len(titolo) * 7, 18), titolo, fill=(246, 241, 228), font=f)
M.save(out); print('scritto', out)
