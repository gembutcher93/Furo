"""G0.13: grana dipinta del suolo della città 3D (erba, terra, asfalto, pietra).
Fatte da noi (rumore e pennellate casuali, seme fisso), CC0. Ripetibili senza giunture (tutto è periodico).
python tools/texture_terreno.py  ->  assets/terreno/<nome>.png (grigi a 256 px, media 128)."""
import numpy as np
from PIL import Image
N = 256
OUT = 'assets/terreno/'

def rumore(rng, scala):
    """rumore periodico: rumore bianco filtrato in frequenza (passa basso a 'scala' cicli)"""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    k = np.fft.fftfreq(N) * N
    kk = np.sqrt(k[:, None] ** 2 + k[None, :] ** 2)
    f *= np.exp(-(kk / scala) ** 2)
    r = np.real(np.fft.ifft2(f))
    return (r - r.mean()) / (r.std() + 1e-9)

def pennellate(rng, n, lung, larg, ang, ang_sd, val_sd):
    """pennellate corte dipinte una sopra l'altra (si avvolgono ai bordi)"""
    im = np.zeros((N, N)); peso = np.zeros((N, N))
    yy, xx = np.mgrid[-12:13, -12:13]
    for _ in range(n):
        cx, cy = rng.uniform(0, N, 2); a = rng.normal(ang, ang_sd); v = rng.normal(0, val_sd)
        L = lung * rng.uniform(.6, 1.3); ca, sa = np.cos(a), np.sin(a)
        u = xx * ca + yy * sa; w = -xx * sa + yy * ca
        m = np.clip(1 - (u / L) ** 2 - (w / larg) ** 2, 0, 1) ** .7
        ix = (np.arange(-12, 13) + int(cx)) % N; iy = (np.arange(-12, 13) + int(cy)) % N
        im[np.ix_(iy, ix)] = im[np.ix_(iy, ix)] * (1 - m) + v * m
        peso[np.ix_(iy, ix)] = np.maximum(peso[np.ix_(iy, ix)], m)
    return im

def salva(nome, g, forza):
    g = (g - g.mean()) / (g.std() + 1e-9)
    a = np.clip(128 + g * forza, 0, 255).astype(np.uint8)
    Image.fromarray(a, 'L').save(OUT + nome + '.png', optimize=True)
    print(nome, int(a.mean()), int(a.std()))

rng = np.random.default_rng(13)
# erba: ciuffi a pennellate quasi verticali su macchie larghe
salva('erba', pennellate(rng, 2600, 7, 1.6, -1.35, .35, 1) + .8 * rumore(rng, 6), 34)
# terra: macchie morbide e sassolini
t = rumore(rng, 5) + .5 * rumore(rng, 22)
sas = (rng.random((N, N)) > .996).astype(float); sas = np.real(np.fft.ifft2(np.fft.fft2(sas) * np.fft.fft2(np.pad(np.ones((3, 3)) / 9, ((0, N - 3), (0, N - 3))))))
salva('terra', t + 5 * sas, 30)
# asfalto: grana fine, qualche chiazza e qualche inerte chiaro
a = .5 * rumore(rng, 60) + .6 * rumore(rng, 4) + 2.5 * (rng.random((N, N)) > .985)
salva('asfalto', a, 22)
# pietra: lastre irregolari (Voronoi periodico) con fughe scure e superficie a macchie
pts = rng.uniform(0, N, (70, 2)); yy, xx = np.mgrid[0:N, 0:N]
d1 = np.full((N, N), 1e9); d2 = np.full((N, N), 1e9); idx = np.zeros((N, N), int)
for i, (px, py) in enumerate(pts):
    dx = np.abs(xx - px); dx = np.minimum(dx, N - dx); dy = np.abs(yy - py); dy = np.minimum(dy, N - dy)
    d = np.sqrt(dx * dx + dy * dy)
    m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); idx = np.where(m, i, idx); d1 = np.where(m, d, d1)
fuga = np.clip((d2 - d1) / 3.0, 0, 1)
tono = rng.normal(0, .6, len(pts))[idx]
salva('pietra', tono + 2.2 * fuga + .5 * rumore(rng, 20), 26)
