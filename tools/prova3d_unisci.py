# affianca 2D, 3D di giorno e 3D al tramonto con le didascalie (tools/prova3d.sh)
import sys
from PIL import Image, ImageDraw, ImageFont
base, out = sys.argv[1], sys.argv[2]
ims = [Image.open('%s-%d.png' % (base, k)).convert('RGB') for k in (0, 1, 2)]
w, h = ims[0].size
if w > h: ims = [i.resize((960, 432)) for i in ims]
else: ims = [i.resize((450, 1000)) for i in ims]
w, h = ims[0].size
try: f = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)
except OSError: f = None
o = Image.new('RGB', (w * 3 + 20, h + 36), (24, 24, 28)); d = ImageDraw.Draw(o)
for i, (im, t) in enumerate(zip(ims, ['2D (com\'è adesso)', '3D di giorno', '3D al tramonto'])):
    o.paste(im, (i * (w + 10), 36)); d.text((i * (w + 10) + 8, 6), t, fill=(242, 182, 50), font=f)
o.save(out, optimize=True)
