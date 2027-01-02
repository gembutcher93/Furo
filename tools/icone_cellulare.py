"""Icone e sfondo del cellulare (0.14.0): python tools/icone_cellulare.py [cartella]
Disegnate a mano in un solo stile: quadrato ad angoli tondi con sfumatura, figura chiara piatta. Nessun marchio.
Gem può mettere i suoi PNG in assets/cellulare/ con lo stesso nome (o cambiare nome e colori in data/cellulare.json).
ATTENZIONE: rilanciandolo si riscrivono i PNG, anche quelli messi da Gem."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter
Q = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(Q, "assets", "cellulare")
S, K = 160, 4; N = S * K
C = "#fbf6ea"

def esa(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
def fondo(a, b):
    a, b = esa(a), esa(b); g = Image.new("RGB", (1, N))
    for y in range(N): g.putpixel((0, y), tuple(round(a[i] + (b[i] - a[i]) * y / N) for i in range(3)))
    m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, N - 1, N - 1), N * .235, fill=255)
    im = Image.new("RGBA", (N, N)); im.paste(g.resize((N, N)), (0, 0), m); return im
def p(*v): return [x * N for x in v]

def telefono(d, sc):  # cornetta: arco con due estremità
    d.arc(p(.26, .10, .94, .78), 100, 170, fill=C, width=int(.115 * N))
    for x, y in ((.335, .365), (.635, .665)):
        q = Image.new("RGBA", (N, N)); ImageDraw.Draw(q).rounded_rectangle(p(x - .115, y - .085, x + .115, y + .085), .05 * N, fill=C)
        sc.alpha_composite(q.rotate(-45, center=(x * N, y * N), resample=Image.BICUBIC))
def messaggi(d, sc):
    d.rounded_rectangle(p(.2, .24, .8, .66), .12 * N, fill=C); d.polygon(p(.3, .6, .3, .8, .5, .62), fill=C)
    for x in (.36, .5, .64): d.ellipse(p(x - .042, .408, x + .042, .492), fill=sc.col)
def missioni(d, sc):  # bandierina su un'asta
    d.rounded_rectangle(p(.29, .2, .355, .82), .03 * N, fill=C); d.polygon(p(.355, .24, .77, .24, .67, .395, .77, .55, .355, .55), fill=C)
def mappa(d, sc):  # segnaposto
    d.ellipse(p(.29, .17, .71, .59), fill=C); d.polygon(p(.322, .49, .678, .49, .5, .84), fill=C); d.ellipse(p(.41, .29, .59, .47), fill=sc.col)
def zaino(d, sc):
    d.arc(p(.38, .13, .62, .37), 180, 360, fill=C, width=int(.05 * N)); d.rounded_rectangle(p(.25, .25, .75, .82), .14 * N, fill=C)
    d.rounded_rectangle(p(.33, .54, .67, .73), .05 * N, fill=sc.col); d.rounded_rectangle(p(.36, .37, .64, .42), .025 * N, fill=sc.col); d.rounded_rectangle(p(.47, .54, .53, .61), .02 * N, fill=C)
def soldi(d, sc):  # moneta con €
    d.ellipse(p(.2, .2, .8, .8), fill=C); d.arc(p(.36, .33, .7, .67), 50, 310, fill=sc.col, width=int(.062 * N))
    for y in (.445, .525): d.rounded_rectangle(p(.3, y, .55, y + .042), .015 * N, fill=sc.col)
def eventi(d, sc):
    d.rounded_rectangle(p(.22, .26, .78, .8), .08 * N, fill=C); d.rectangle(p(.22, .4, .78, .445), fill=sc.col)
    for x in (.36, .64): d.rounded_rectangle(p(x - .032, .18, x + .032, .33), .03 * N, fill=C)
    a = [(.5 + (.125 if i % 2 == 0 else .055) * math.sin(i * math.pi / 5), .62 - (.125 if i % 2 == 0 else .055) * math.cos(i * math.pi / 5)) for i in range(10)]
    d.polygon([(x * N, y * N) for x, y in a], fill=sc.col)
def giochi(d, sc):  # comando da gioco
    d.rounded_rectangle(p(.16, .33, .84, .68), .17 * N, fill=C); d.ellipse(p(.16, .42, .40, .78), fill=C); d.ellipse(p(.60, .42, .84, .78), fill=C)
    d.rounded_rectangle(p(.25, .465, .43, .525), .02 * N, fill=sc.col); d.rounded_rectangle(p(.31, .405, .37, .585), .02 * N, fill=sc.col)
    for x, y in ((.63, .54), (.71, .45)): d.ellipse(p(x - .04, y - .04, x + .04, y + .04), fill=sc.col)
def impostazioni(d, sc):  # ingranaggio
    a = []
    for i in range(8):
        for off, r in ((-.27, .235), (-.17, .32), (.17, .32), (.27, .235)):
            t = i * math.pi / 4 + off; a.append(((.5 + r * math.cos(t)) * N, (.5 + r * math.sin(t)) * N))
    d.polygon(a, fill=C); d.ellipse(p(.26, .26, .74, .74), fill=C); d.ellipse(p(.395, .395, .605, .605), fill=sc.col)

ICONE = [(telefono, "#3fa56b", "#1f6f45"), (messaggi, "#e2743f", "#a83c1e"), (missioni, "#d2493c", "#8a1f1d"), (mappa, "#4f8fae", "#285a78"),
         (zaino, "#a9713f", "#6d4422"), (soldi, "#e0a92e", "#a06c10"), (eventi, "#8a63b0", "#553678"), (giochi, "#3f9aa0", "#1f5f68"), (impostazioni, "#7d838c", "#454a52")]
os.makedirs(OUT, exist_ok=True); tutte = []
for f, a, b in ICONE:
    im = fondo(a, b); m = tuple((x + y) // 2 for x, y in zip(esa(a), esa(b)))
    fig = Image.new("RGBA", (N, N)); fig.col = m; f(ImageDraw.Draw(fig), fig)
    om = Image.new("RGBA", (N, N), (0, 0, 0, 0)); om.putalpha(fig.getchannel("A").point(lambda v: v * 70 // 255))
    om2 = Image.new("RGBA", (N, N)); om2.paste(om, (0, int(.02 * N))); im.alpha_composite(om2.filter(ImageFilter.GaussianBlur(.012 * N))); im.alpha_composite(fig)
    im = im.resize((S, S), Image.LANCZOS); im.save(os.path.join(OUT, f.__name__ + ".png")); tutte.append(im)
# sfondo 540x1000: fondo scuro caldo, stemma di FURO tenue al centro
W, H = 540, 1000; sf = Image.new("RGB", (W, H)); px = sf.load()
for y in range(H):
    for x in range(W):
        r = min(1, math.hypot((x - W / 2) / W, (y - H * .45) / H) * 1.5); a, b = (66, 30, 20), (13, 12, 15)
        px[x, y] = tuple(round(a[i] + (b[i] - a[i]) * r ** .8) for i in range(3))
st = Image.open(os.path.join(Q, "assets", "logo", "furo-stemma-menu.png")).convert("RGBA"); w = 470; st = st.resize((w, w * st.height // st.width), Image.LANCZOS)
st.putalpha(st.getchannel("A").point(lambda v: int(v * .5))); sf.paste(st, ((W - w) // 2, int(H * .45 - st.height / 2)), st)
sf.save(os.path.join(OUT, "sfondo.png"))
if len(sys.argv) > 1:  # tavola di controllo
    t = Image.new("RGB", (S * 4 + 270, S * 2 + 20), "#222")
    for i, im in enumerate(tutte): t.paste(im, (i % 4 * S, i // 4 * (S + 10)), im)
    t.paste(sf.resize((184, 340)), (S * 4 + 40, 0)); t.save(os.path.join(OUT, "tavola.png"))
