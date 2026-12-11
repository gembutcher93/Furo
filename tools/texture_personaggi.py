# Texture dei personaggi 3D (G0.9): la stampa della maglia e i tatuaggi di GemButcher, disegnati in codice.
#   python tools/texture_personaggi.py
# Stessa proiezione frontale dei pezzi di tools/genera_personaggi.py: x da -0,5 a 0,5 m sulla larghezza,
# z da 1,8 m (in alto) a 0 (in basso). Davanti visto da davanti: la destra dell'immagine è la sinistra del personaggio.
# La stampa è un disegno inventato (rombi sardi, due coltelli incrociati, "07014"): niente marchi.
from PIL import Image, ImageDraw, ImageFilter
import os, random, math

W, H = 512, 922
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'personaggi')
def px(x, z): return (int((x + .5) * W), int((1.8 - z) / 1.8 * H))

# ---- stampa sul petto (solo dove la maglia lo permette): rosso su bianco, in mezzo al petto
st = Image.new('RGBA', (W * 4, H * 4), (0, 0, 0, 0)); d = ImageDraw.Draw(st)
S = lambda x, z: tuple(v * 4 for v in px(x, z))
ROSSO = (178, 24, 36, 255); BORD = (110, 20, 36, 255)
cx, cz = 0.0, 1.20
# rombo grande a doppio bordo con i rombi piccoli dentro (motivo dei tappeti sardi)
for r, w in ((.125, 9), (.103, 5)):
    d.polygon([S(cx, cz + r * 1.25), S(cx + r, cz), S(cx, cz - r * 1.25), S(cx - r, cz)], outline=ROSSO, width=w * 4 // 2)
for dx, dz in ((0, .06), (.045, 0), (0, -.06), (-.045, 0)):
    r = .022; d.polygon([S(cx + dx, cz + dz + r * 1.25), S(cx + dx + r, cz + dz), S(cx + dx, cz + dz - r * 1.25), S(cx + dx - r, cz + dz)], fill=ROSSO)
# due coltelli incrociati sopra il rombo
for s in (1, -1):
    a = S(cx - .09 * s, cz + .2); b = S(cx + .05 * s, cz + .12)
    d.line([a, b], fill=BORD, width=14); d.line([S(cx + .05 * s, cz + .12), S(cx + .085 * s, cz + .1)], fill=(40, 30, 30, 255), width=18)
# scritta 07014 sotto, a blocchi (niente font: lettere a segmenti)
SEG = {'0': 'abcdef', '7': 'abc', '1': 'bc', '4': 'fgbc'}
def cifra(ch, x0, z0, w=.016, h=.028, t=10):
    p = {'a': ((0, h), (w, h)), 'b': ((w, h), (w, h / 2)), 'c': ((w, h / 2), (w, 0)), 'd': ((0, 0), (w, 0)), 'e': ((0, 0), (0, h / 2)), 'f': ((0, h / 2), (0, h)), 'g': ((0, h / 2), (w, h / 2))}
    for sgm in SEG[ch]:
        (x1, z1), (x2, z2) = p[sgm]; d.line([S(x0 + x1, z0 + z1), S(x0 + x2, z0 + z2)], fill=ROSSO, width=t)
for i, ch in enumerate('07014'): cifra(ch, -.06 + i * .026, cz - .2)
st = st.resize((W, H), Image.LANCZOS); st.save(os.path.join(OUT, 'stampa_gem.png'))

# ---- tatuaggi: macchie scure (inchiostro nero un po' verdognolo) sulle braccia e su una gamba, come la foto di riferimento
tt = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0)); d = ImageDraw.Draw(tt)
T = lambda x, z: tuple(v * 2 for v in px(x, z))
INK = (34, 38, 40)
random.seed(7)
def macchie(x0, x1, z0, z1, n, rmin, rmax, a0=150, a1=230):
    for _ in range(n):
        x = random.uniform(x0, x1); z = random.uniform(z0, z1); r = random.uniform(rmin, rmax) * W * 2
        cx_, cy_ = T(x, z); d.ellipse([cx_ - r, cy_ - r * random.uniform(.6, 1.3), cx_ + r, cy_ + r * random.uniform(.6, 1.3)], fill=INK + (random.randint(a0, a1),))
# braccio sinistro (+x): manica piena dalla spalla al polso
macchie(.17, .46, .86, 1.42, 120, .012, .03)
# braccio destro (-x): pezzi sparsi sull'avambraccio
macchie(-.44, -.29, .9, 1.16, 22, .01, .022, 120, 200)
# gamba destra (-x): sul ginocchio
macchie(-.13, -.06, .4, .52, 14, .012, .022, 140, 210)
tt = tt.filter(ImageFilter.GaussianBlur(1.2)).resize((W, H), Image.LANCZOS); tt.save(os.path.join(OUT, 'tatuaggi_gem.png'))
print('scritte stampa_gem.png e tatuaggi_gem.png')
