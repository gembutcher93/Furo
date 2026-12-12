# G0.10: texture dei personaggi 3D dipinte sulla mappa UV del corpo Quaternius (vestiti e pelle hanno le stesse UV).
#   python tools/texture_personaggi.py
# Prima va girato tools/genera_vestiti.py (scrive scaricati/uv_uomo.json e uv_donna.json). Scrive:
#   assets/personaggi/stampa_gem.png     la maglia di GemButcher ritagliata da docs/riferimenti/personaggi/gembutcher-fronte.jpg
#                                        (davanti e dietro; le maniche bordeaux sono il colore maglia2)
#   assets/personaggi/tatuaggi_gem.png   tatuaggi PROVVISORI a linee nere: manica intera sull'avambraccio sinistro,
#                                        sparsi sul braccio destro, uno sulla gamba destra. Si cambia il PNG e basta.
#   docs/modelli-uv/*.png                le mappe piatte (2048, trasparenti, contorni e nomi delle zone) per disegnarci sopra
import json, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
N = 2048
FONT = R + 'assets/fonts/Rubik.ttf'


def carica(nome):
    d = json.load(open(R + 'scaricati/uv_%s.json' % nome))
    return d['misure'], d['triangoli']


def raster(tris, pezzi=None):
    """mappe N×N: posizione, normale, zona, coordinata lungo l'osso, indice del pezzo (-1 vuoto)"""
    P = np.zeros((N, N, 3), np.float32); NR = np.zeros((N, N, 3), np.float32)
    S = np.zeros((N, N), np.float32); REG = np.full((N, N), -1, np.int8); PZ = np.full((N, N), -1, np.int16)
    regs = ['busto', 'braccio_l', 'braccio_r', 'gamba_l', 'gamba_r']; nomi = []
    for nome, uv, pos, nor, reg, s in tris:
        if pezzi and nome not in pezzi: continue
        if nome not in nomi: nomi.append(nome)
        u = np.array(uv).reshape(3, 2) * N; u[:, 1] = N - u[:, 1]
        p = np.array(pos).reshape(3, 3)
        x0, y0 = np.floor(u.min(0)).astype(int); x1, y1 = np.ceil(u.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, N - 1), min(y1, N - 1)
        if x1 < x0 or y1 < y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        (ax, ay), (bx, by), (cx, cy) = u
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9: continue
        l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        l2 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / den
        l3 = 1 - l1 - l2
        m = (l1 >= -.002) & (l2 >= -.002) & (l3 >= -.002)
        if not m.any(): continue
        yy, xx = np.nonzero(m); yy += y0; xx += x0
        P[yy, xx] = l1[m, None] * p[0] + l2[m, None] * p[1] + l3[m, None] * p[2]
        NR[yy, xx] = nor; S[yy, xx] = s; REG[yy, xx] = regs.index(reg); PZ[yy, xx] = nomi.index(nome)
    return dict(P=P, N=NR, S=S, REG=REG, PZ=PZ, nomi=nomi, regs=regs)


def allarga(img, k):
    """allarga le isole di k pixel (niente filo chiaro sulle cuciture con le mipmap)"""
    a = img[..., 3] > 0
    if not a.any(): return img
    d, idx = ndimage.distance_transform_edt(~a, return_indices=True)
    out = img[idx[0], idx[1]].copy()
    out[..., 3] = np.where(d <= k, out[..., 3], 0)
    return out


# ------------------------------------------------------------------ stampa della maglia
def stampa(mis, M):
    ref = Image.open(R + 'docs/riferimenti/personaggi/gembutcher-fronte.jpg').convert('RGB')
    # busto della maglia nel disegno (senza maniche): spalle a y 300, orlo a 748
    crop = ref.crop((236, 300, 522, 748)).resize((572, 896), Image.LANCZOS).filter(ImageFilter.MedianFilter(3))
    A = np.asarray(crop).astype(np.float32) / 255
    h, w = A.shape[:2]
    P, NR = M['P'], M['N']
    busto = (M['REG'] == 0) & (M['PZ'] >= 0)
    zt, zb = mis['z_collo'] - .005, mis['z_orlo'] - .02
    xs = P[busto & (P[..., 2] > zb + .15) & (P[..., 2] < zt - .1)][:, 0]
    xm = max(abs(xs.min()), abs(xs.max())) * .98
    out = np.zeros((N, N, 4), np.float32)
    yy, xx = np.nonzero(busto)
    p = P[yy, xx]; n = NR[yy, xx]
    davanti = n[:, 1] < 0  # il personaggio guarda verso -Y in Blender
    u = np.where(davanti, (p[:, 0] + xm) / (2 * xm), (xm - p[:, 0]) / (2 * xm))  # dietro: si legge da dietro, non a specchio
    v = (zt - p[:, 2]) / (zt - zb)
    ok = (u >= 0) & (u <= 1) & (v >= 0) & (v <= 1)
    ix = np.clip((u * (w - 1)).astype(int), 0, w - 1); iy = np.clip((v * (h - 1)).astype(int), 0, h - 1)
    col = A[iy[ok], ix[ok]]
    r, g, b = col[:, 0], col[:, 1], col[:, 2]
    pelle = (iy[ok] < h * .2) & (r > .55) & (g > .35) & (r - b > .14) & (r - g < .3)  # il collo nella V del disegno: resta il colore della maglia
    out[yy[ok], xx[ok], :3] = col; out[yy[ok], xx[ok], 3] = np.where(pelle, 0, 1)
    out = allarga(out, 6)
    Image.fromarray((out * 255).astype(np.uint8), 'RGBA').save(R + 'assets/personaggi/stampa_gem.png', optimize=True)


# ------------------------------------------------------------------ tatuaggi provvisori
def tela_manica(W=1024, H=512):
    """manica intera: in x l'angolo intorno al braccio, in y dal gomito (0) al polso (H)"""
    im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
    for y0 in (10, H - 90):  # fasce di triangoli
        for i in range(0, W, 48): d.polygon([(i, y0 + 40), (i + 24, y0), (i + 48, y0 + 40)], outline=255, width=9)
        d.line([(0, y0 + 46), (W, y0 + 46)], fill=255, width=9)
    for k in range(4):  # onde in mezzo
        d.line([(x, 140 + k * 55 + 22 * math.sin(x / 70 + k)) for x in range(0, W + 8, 8)], fill=255, width=12 if k % 2 == 0 else 7)
    for i in range(0, W, 128):
        d.ellipse((i + 40, 120, i + 88, 168), outline=255, width=9); d.ellipse((i + 56, 136, i + 72, 152), fill=255)
    for j in range(5):  # puntinato verso il polso
        for i in range(0, W, 22): d.ellipse((i + (j % 2) * 11, H - 70 + j * 7, i + 6 + (j % 2) * 11, H - 64 + j * 7), fill=255)
    return im


def motivo(d, cx, cy, tipo, r):
    if tipo == 'stella':
        d.polygon([(cx + r * math.cos(a * math.pi / 5 - math.pi / 2) * (1 if a % 2 == 0 else .42),
                    cy + r * math.sin(a * math.pi / 5 - math.pi / 2) * (1 if a % 2 == 0 else .42)) for a in range(10)], outline=255, width=9)
    elif tipo == 'rosa':
        for k in range(4): d.arc((cx - r + k * r / 4, cy - r + k * r / 4, cx + r - k * r / 4, cy + r - k * r / 4), 20 + k * 60, 300 + k * 60, fill=255, width=9)
        d.line([(cx, cy + r), (cx - r * .3, cy + r * 1.8)], fill=255, width=9)
    elif tipo == 'rondine':
        d.line([(cx - r, cy), (cx, cy + r * .4), (cx + r, cy), (cx + r * .3, cy + r * .5), (cx, cy + r * 1.1), (cx - r * .3, cy + r * .5), (cx - r, cy)], fill=255, width=9)
    elif tipo == 'luna':
        d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=255, width=9); d.ellipse((cx - r * .4, cy - r * 1.05, cx + r * 1.3, cy + r * .7), fill=0)
    elif tipo == 'rombo':
        d.polygon([(cx, cy - r), (cx + r * .7, cy), (cx, cy + r), (cx - r * .7, cy)], outline=255, width=9)
        d.polygon([(cx, cy - r * .5), (cx + r * .35, cy), (cx, cy + r * .5), (cx - r * .35, cy)], fill=255)
    elif tipo == 'mandala':
        for k in (1, .7, .4): d.ellipse((cx - r * k, cy - r * k, cx + r * k, cy + r * k), outline=255, width=9)
        for a in range(12):
            t = a * math.pi / 6; d.line([(cx + r * .4 * math.cos(t), cy + r * .4 * math.sin(t)), (cx + r * math.cos(t), cy + r * math.sin(t))], fill=255, width=7)


def tela_motivi(lista, W=1024, H=512):
    im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
    for m in lista: motivo(d, *m)
    return im


SPARSI = [(170, 90, 'stella', 40), (560, 120, 'rosa', 46), (860, 300, 'rondine', 52), (300, 330, 'luna', 40), (700, 420, 'rombo', 34), (80, 440, 'stella', 26)]
# G0.11: i tatuaggi a scelta nella creazione del personaggio (provvisori come quelli di Gem): manica, sparsi, tanti
SCELTE = {'manica': ['manica'], 'sparsi': ['sparsi'], 'tanti': ['manica', 'sparsi', 'gamba']}


def tatuaggi(M, quali=('manica', 'sparsi', 'gamba'), file='tatuaggi_gem.png'):
    P, S, REG = M['P'], M['S'], M['REG']
    out = np.zeros((N, N), np.float32)
    tutti = {'manica': (1, 1.05, 1.97, tela_manica()), 'sparsi': (2, .35, 1.92, tela_motivi(SPARSI)), 'gamba': (4, .78, 1.22, tela_motivi([(512, 256, 'mandala', 120)]))}
    lavori = [tutti[q] for q in quali]
    for reg, s0, s1, tela in lavori:
        T = np.asarray(tela.filter(ImageFilter.GaussianBlur(.8))).astype(np.float32) / 255
        h, w = T.shape
        yy, xx = np.nonzero((REG == reg) & (S >= s0) & (S <= s1)); p = P[yy, xx]
        # posizione continua lungo l'arto (S vale una per triangolo): braccia in T-pose lungo x, gambe lungo z
        q = np.abs(p[:, 0]) if reg in (1, 2) else -p[:, 2]
        v = (q - q.min()) / max(q.max() - q.min(), 1e-6)
        fasce = np.clip((v * 20).astype(int), 0, 19)  # asse: centro della sezione per fasce
        c = np.zeros((20, 3))
        for f in range(20):
            r_ = p[fasce == f]
            if len(r_): c[f] = r_.mean(0)
        d = p - c[fasce]
        # braccia lungo x (angolo nel piano y-z), gambe lungo z (angolo nel piano x-y, 0.5 = davanti)
        ang = np.arctan2(d[:, 2], d[:, 1]) if reg in (1, 2) else np.arctan2(d[:, 0], -d[:, 1])
        u = (ang / (2 * math.pi) + .5) % 1
        val = T[np.clip((v * (h - 1)).astype(int), 0, h - 1), np.clip((u * (w - 1)).astype(int), 0, w - 1)]
        out[yy, xx] = np.maximum(out[yy, xx], val)
    img = np.zeros((N, N, 4), np.uint8); img[..., :3] = 18; img[..., 3] = (np.clip(out * 1.2, 0, 1) * 230).astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(R + 'assets/personaggi/' + file, optimize=True)


# ------------------------------------------------------------------ mappe UV per disegnare
ZONE = {'busto': 'busto', 'braccio_l': 'braccio sinistro', 'braccio_r': 'braccio destro', 'gamba_l': 'gamba sinistra', 'gamba_r': 'gamba destra'}
COLORI = [(230, 120, 110), (120, 170, 230), (140, 210, 140), (230, 200, 110), (190, 140, 220), (110, 210, 210), (230, 160, 200), (170, 170, 170),
          (240, 150, 80), (120, 120, 230), (200, 230, 120), (230, 110, 170), (150, 200, 180)]


def mappa(M, file, titolo, per_pezzo):
    PZ, REG, NR = M['PZ'], M['REG'], M['N']
    if per_pezzo:
        chiave = PZ.astype(np.int32); nomi = [n.replace('pelle_', '').replace('_', ' ') for n in M['nomi']]
    else:  # vestiti: zona + davanti/dietro
        chiave = np.where(REG >= 0, REG.astype(np.int32) * 2 + np.where(NR[..., 1] < 0, 0, 1), -1)
        nomi = [ZONE[r] + (' davanti' if k == 0 else ' dietro') for r in M['regs'] for k in (0, 1)]
    img = np.zeros((N, N, 4), np.uint8)
    chiavi = [k for k in np.unique(chiave) if k >= 0]
    for k in chiavi: img[chiave == k] = COLORI[k % len(COLORI)] + (70,)
    pieno = chiave >= 0
    for k in chiavi:  # confini tra zone
        img[(chiave == k) & ndimage.binary_dilation(pieno & (chiave != k))] = (80, 80, 80, 200)
    img[pieno & ~ndimage.binary_erosion(pieno, iterations=2)] = (20, 20, 20, 255)  # contorni delle isole
    im = Image.fromarray(img, 'RGBA'); d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, 26); ft = ImageFont.truetype(FONT, 36)
    for k in chiavi:
        lab, n = ndimage.label(chiave == k)
        dims = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        for i in np.argsort(dims)[::-1][:2]:  # il nome sulle due isole più grandi della zona
            if dims[i] < 3000: continue
            yy, xx = np.nonzero(lab == i + 1)
            d.text((xx.mean(), yy.mean()), nomi[k], font=f, fill=(0, 0, 0, 255), anchor='mm', stroke_width=3, stroke_fill=(255, 255, 255, 255))
    d.text((24, N - 24), titolo + ' · 2048×2048 · UV del corpo Regular (Quaternius, CC0) · FURO G0.10', font=ft, fill=(0, 0, 0, 255), anchor='ls',
           stroke_width=3, stroke_fill=(255, 255, 255, 255))
    im.save(R + 'docs/modelli-uv/' + file, optimize=True)


os.makedirs(R + 'docs/modelli-uv', exist_ok=True)
for corpo in ('uomo', 'donna'):
    mis, tris = carica(corpo)
    pelle = raster(tris, set(t[0] for t in tris if t[0].startswith('pelle_')))
    mappa(pelle, 'pelle_%s.png' % corpo, 'Pelle %s (tatuaggi)' % corpo, True)
    for k, q in SCELTE.items(): tatuaggi(pelle, q, 'tatuaggi_%s_%s.png' % (k, corpo))
    if corpo == 'uomo':
        tatuaggi(pelle)
        for v, nome in (('v_maglietta', 'maglietta'), ('v_maglia_calcio', 'maglia a V'), ('v_felpa', 'felpa'), ('v_cargo', 'pantaloncini cargo')):
            M = raster(tris, {v})
            mappa(M, nome.replace(' ', '_') + '.png', nome[0].upper() + nome[1:] + ' (stampa)', False)
            if v == 'v_maglia_calcio': stampa(mis, M)
print('scritte stampa_gem.png, tatuaggi_gem.png e', len(os.listdir(R + 'docs/modelli-uv')), 'mappe in docs/modelli-uv/')
