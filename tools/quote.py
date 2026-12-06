# Griglia delle quote del gioco da TINITALY 1.1 (INGV, DEM a 10 m, CC BY 4.0, https://tinitaly.pi.ingv.it/).
# Uso: python tools/quote.py <cartella con i .tif TINITALY>
#   riquadri che servono: w44545 w44550 w45045 w45050 (UTM 32N WGS84), da Download_Area1_1.html
# Coordinate del gioco come data.json della web app (tools/prep/prep2.py): x = (lon-LON0)*KX, y = (LAT1-lat)*KY, in metri.
# Uscite:
#   data/quote.bin: intestazione "FQ01", w, h (uint32), passo m, quota minima m (float32), poi w*h uint16 in decimetri
#     sopra la minima, tutto compresso gzip; passo 40 m. Il punto (i, j) sta a x = i*passo, y = j*passo (come HG).
#   data/ombre.rilievo: ombreggiatura dei rilievi a 20 m, PNG grigio+alfa (nero = pendio in ombra, bianco = verso la luce),
#     luce da in alto a sinistra come tutto il gioco. Estensione non da immagine: Godot non la importa, si legge com'è.
import sys, glob, gzip, math, struct, numpy as np, tifffile
from scipy import ndimage

LON0, LON1, LAT0, LAT1 = 8.642, 9.290, 40.492, 40.814
KX = math.cos(math.radians(40.65)) * 111320; KY = 110540
W = (LON1 - LON0) * KX; H = (LAT1 - LAT0) * KY
cart = sys.argv[1]; C = 20.0  # passo di lavoro; quote.bin si salva a 2*C

def utm32(lon, lat):
    """WGS84 → UTM zona 32 nord (formule di Snyder), array numpy in gradi."""
    a = 6378137.0; f = 1 / 298.257223563; k0 = 0.9996; e2 = f * (2 - f); ep2 = e2 / (1 - e2)
    phi = np.radians(lat); lam = np.radians(lon - 9.0)
    N = a / np.sqrt(1 - e2 * np.sin(phi) ** 2); T = np.tan(phi) ** 2; Cc = ep2 * np.cos(phi) ** 2; A = np.cos(phi) * lam
    M = a * ((1 - e2 / 4 - 3 * e2 ** 2 / 64 - 5 * e2 ** 3 / 256) * phi - (3 * e2 / 8 + 3 * e2 ** 2 / 32 + 45 * e2 ** 3 / 1024) * np.sin(2 * phi)
             + (15 * e2 ** 2 / 256 + 45 * e2 ** 3 / 1024) * np.sin(4 * phi) - (35 * e2 ** 3 / 3072) * np.sin(6 * phi))
    E = 500000 + k0 * N * (A + (1 - T + Cc) * A ** 3 / 6 + (5 - 18 * T + T ** 2 + 72 * Cc - 58 * ep2) * A ** 5 / 120)
    Nn = k0 * (M + N * np.tan(phi) * (A ** 2 / 2 + (5 - T + 9 * Cc + 4 * Cc ** 2) * A ** 4 / 24 + (61 - 58 * T + T ** 2 + 600 * Cc - 330 * ep2) * A ** 6 / 720))
    return E, Nn

# mosaico dei riquadri (centri dei pixel: E = e0 + 10*(c+0.5)... TINITALY dà l'angolo in alto a sinistra in ModelTiepoint)
tiles = []
for f in glob.glob(cart + '/**/*.tif', recursive=True):
    t = tifffile.TiffFile(f); g = t.pages[0].geotiff_tags
    s = g['ModelPixelScale'][0]; e0, n0 = g['ModelTiepoint'][3], g['ModelTiepoint'][4]
    tiles.append((e0, n0, s, t.pages[0].asarray().astype(np.float32)))
s = tiles[0][2]
E0 = min(t[0] for t in tiles); N1 = max(t[1] for t in tiles)
E1 = max(t[0] + t[3].shape[1] * s for t in tiles); N0 = min(t[1] - t[3].shape[0] * s for t in tiles)
mos = np.full((int(round((N1 - N0) / s)), int(round((E1 - E0) / s))), np.nan, np.float32)
for e0, n0, _, a in tiles:
    r = int(round((N1 - n0) / s)); c = int(round((e0 - E0) / s))
    v = np.where(a < -1000, np.nan, a)
    sub = mos[r:r + a.shape[0], c:c + a.shape[1]]
    mos[r:r + a.shape[0], c:c + a.shape[1]] = np.where(np.isnan(sub), v, sub)
buchi = np.isnan(mos)
if buchi.any():  # nodata (mare, bordi): il valore valido più vicino
    idx = ndimage.distance_transform_edt(buchi, return_distances=False, return_indices=True); mos = mos[idx[0], idx[1]]

nx = int(W // C) + 2; ny = int(H // C) + 2
X, Y = np.meshgrid(np.arange(nx) * C, np.arange(ny) * C)
lon = LON0 + X / KX; lat = LAT1 - Y / KY
E, N = utm32(lon, lat)
col = (E - E0) / s - 0.5; row = (N1 - N) / s - 0.5
fuori = (col < 0) | (row < 0) | (col > mos.shape[1] - 1) | (row > mos.shape[0] - 1)
print('area %.1f×%.1f km, griglia %d×%d a %.0f m, punti fuori dal mosaico: %d' % (W / 1000, H / 1000, nx, ny, C, fuori.sum()))
# a passi più larghi di 10 m si media prima (niente scalettature)
src = ndimage.uniform_filter(mos, size=max(1, int(round(C / s)))) if C > s else mos
h = ndimage.map_coordinates(src, [row, col], order=1, mode='nearest')
mn = float(np.floor(h.min())); h2 = h[::2, ::2]; q = np.clip(np.round((h2 - mn) * 10), 0, 65535).astype('<u2')
out = gzip.compress(b'FQ01' + struct.pack('<IIff', h2.shape[1], h2.shape[0], 2 * C, mn) + q.tobytes(), 9)
open('data/quote.bin', 'wb').write(out)

# ombreggiatura: stessa formula di shadeCv della web app (luce da in alto a sinistra, piano = 0), più leggera
Lx, Ly, Lz, EX = -0.5, -0.5, 0.7071, 1.6
gy, gx = np.gradient(h, C); dx = gx * EX; dy = gy * EX; n = np.sqrt(dx * dx + dy * dy + 1)
v = (-dx * Lx - dy * Ly + Lz) / n - Lz
a = np.where(v < 0, np.minimum(0.42, -v * 1.6), np.minimum(0.26, v * 1.3))
la = np.dstack([np.where(v < 0, 0, 255), np.round(a * 255 / 3) * 3]).astype(np.uint8)  # 3 livelli di alfa per passo: file più piccolo, differenza invisibile
from PIL import Image
Image.fromarray(la, 'LA').save('data/ombre.rilievo', format='PNG', optimize=True)
import os
print('ombre %d×%d, %.2f MB' % (la.shape[1], la.shape[0], os.path.getsize('data/ombre.rilievo') / 1e6))

def at(lo, la):
    i = (lo - LON0) * KX / C; j = (LAT1 - la) * KY / C
    return float(ndimage.map_coordinates(h, [[j], [i]], order=1)[0])
print('quota minima %.1f m, massima %.1f m, file %.2f MB' % (h.min(), h.max(), len(out) / 1e6))
for nome, lo, la in [('Ozieri, piazza Garibaldi', 9.0012, 40.5856), ('Ozieri, centro (TOWNS)', 9.0010, 40.5880), ('Cattedrale', 8.9983, 40.5866),
                     ('San Nicola', 8.9905, 40.6100), ('Chilivani', 8.9310, 40.6125), ('Tula', 8.9826, 40.7322), ('Oschiri', 9.1018, 40.7190)]:
    print('  %-26s %6.1f m' % (nome, at(lo, la)))
# conca: quote nei dintorni del centro
cx, cy = (9.0012 - LON0) * KX, (LAT1 - 40.5856) * KY
for r in (500, 1000, 1500, 2500):
    vals = [at(LON0 + (cx + r * math.cos(a)) / KX, LAT1 - (cy + r * math.sin(a)) / KY) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)]
    print('  anello a %4d m dal centro: min %.0f, media %.0f, max %.0f' % (r, min(vals), sum(vals) / len(vals), max(vals)))
