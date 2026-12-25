"""0.13.2: grana delle facciate della città 3D. Fatte da noi (rumore, seme fisso), CC0, ripetibili senza giunture.
python tools/texture_facciate.py  ->  assets/facciate/<nome>.png (grigi a 256 px, media 128 = nessun cambio)
- intonaco: grana fine, macchie chiare larghe e colature verticali (pioggia sotto i davanzali)
- sassi: muro di pietra a vista, file di pietre irregolari con la malta chiara (alfa = malta)"""
import numpy as np
from PIL import Image
N = 256
OUT = 'assets/facciate/'
rng = np.random.default_rng(29)

def rumore(scala, sx=1.0, sy=1.0):
    f = np.fft.fft2(rng.standard_normal((N, N)))
    k = np.fft.fftfreq(N) * N
    kk = np.sqrt((k[:, None] * sy) ** 2 + (k[None, :] * sx) ** 2)
    r = np.real(np.fft.ifft2(f * np.exp(-(kk / scala) ** 2)))
    return (r - r.mean()) / (r.std() + 1e-9)

def grigio(g, forza):
    g = (g - g.mean()) / (g.std() + 1e-9)
    return np.clip(128 + g * forza, 0, 255).astype(np.uint8)

# intonaco: grana fine + macchie larghe + colature (rumore stirato in verticale)
it = .55 * rumore(90) + .8 * rumore(5) + .6 * np.clip(rumore(30, 1, 9), 0, None)
Image.fromarray(grigio(it, 26), 'L').save(OUT + 'intonaco.png', optimize=True)

# sassi: 8 file di pietre, larghezze a caso, fughe chiare; grigio = tono della pietra, alfa = malta (255 = malta)
tono = np.zeros((N, N)); malta = np.zeros((N, N))
yy, xx = np.mgrid[0:N, 0:N]
righe = 8; h = N // righe
for r in range(righe):
    x = rng.uniform(0, 30); larg = []
    while x < N + 30:
        w = rng.uniform(18, 46); larg.append((x, w)); x += w
    scala = N / (x - larg[0][0]) if False else 1.0
    for (x0, w) in larg:
        v = rng.normal(0, .7)
        cx = x0 + w / 2; cy = r * h + h / 2 + rng.uniform(-2, 2)
        dx = (xx - cx + N / 2) % N - N / 2; dy = (yy - cy + N / 2) % N - N / 2
        d = np.maximum(np.abs(dx) / (w / 2), np.abs(dy) / (h / 2)) ** 1.0 * .7 + np.sqrt((dx / (w / 2)) ** 2 + (dy / (h / 2)) ** 2) * .3
        m = d < 1
        tono = np.where(m, v + .25 * (1 - d), tono)
        malta = np.where(m, np.maximum(malta, np.clip((1 - d) * 7, 0, 1)), malta)
g = grigio(tono + .35 * rumore(40), 30)
a = (255 - malta * 255).astype(np.uint8)
Image.fromarray(np.dstack([g, g, g, a]), 'RGBA').save(OUT + 'sassi.png', optimize=True)
print('ok', int(g.mean()), int(a.mean()))
