"""0.13.5: Ozieri a terrazze. Calcolo fatto una volta sola (lo lancia tools/prepara.sh quando cambiano mappa, correzioni o regole).

  python tools/terrazze.py <mappa.json esportata da DebugShot --esporta-terreno> [cartella per le tavole di controllo]

Legge data/quote.bin (quote vere ogni 40 m), la mappa come la vede il gioco e data/terrazze-regole.json (ancore, piazze, tagli: quello che
si decide a mano). Scrive:
  data/terrazze.bin   quello che legge il gioco (scripts/g/gq_terrazze.gd): quota ogni 1,25 m, celle tagliate dai muri, muri
  data/terrazze.json  lo stesso in chiaro, da guardare e correggere punto per punto (0.13.6): strade [x, y, quota], muri [x, y, sotto, sopra]
"""
import json, gzip, struct, math, sys, time
import numpy as np, scipy.sparse as sp, scipy.sparse.linalg as sl
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.draw import polygon as raster

import pickle, io
from PIL import Image
TIENE = 'T taglio tipo casa phi carr asse chi DEM SPEZZA strade X Z piazze PRIMA DOPO aperti'.split()
T0 = time.time()
def log(*a): print('%5.1f s ' % (time.time() - T0), *a, flush=True)

PASSO = 1.25                                   # m tra due punti della griglia (4 per ogni quadrato da 5 m del terreno)
X0, Y0, LATO = 29250.0, 24250.0, 2250.0        # il paese: 9 × 9 blocchi da 250 m
N = int(LATO / PASSO) + 1
BORDO = 120.0                                  # m: verso il bordo si torna alle quote di prima
MINIMO, MASSIMO = .45, 6.0                     # m: salto più piccolo che diventa un muro, muro più alto (oltre c'è la scarpata)
VICINO = 18                                    # passi: fin dove un livello alto spinge il terreno (circa 22 m)
# pendenza massima per tipo di strada
CAP = dict(motorway=.08, trunk=.08, primary=.08, primary_link=.08, secondary=.09, secondary_link=.09, tertiary=.10, tertiary_link=.10,
           unclassified=.14, residential=.16, living_street=.16, service=.18, pedestrian=.14, track=.22, footway=.22, path=.30, cycleway=.18, steps=.60)

J = json.load(open(sys.argv[1], encoding='utf-8'))
TAV = sys.argv[2] if len(sys.argv) > 2 else None
RG = json.load(open('data/terrazze-regole.json', encoding='utf-8'))

# ---------------------------------------------------------------- quote vere (come G.quota0)
b = gzip.decompress(open('data/quote.bin', 'rb').read()); QW, QH, QP, QMN = struct.unpack('<IIff', b[4:20])
QG = QMN + np.frombuffer(b, '<u2', QW * QH, 20).reshape(QH, QW) * .1
def quota0(x, y):
    gx = np.asarray(x) / QP; gy = np.asarray(y) / QP; i = gx.astype(int); j = gy.astype(int); fx = gx - i; fy = gy - j
    return (QG[j, i] * (1 - fx) + QG[j, i + 1] * fx) * (1 - fy) + (QG[j + 1, i] * (1 - fx) + QG[j + 1, i + 1] * fx) * fy
gxx = X0 + np.arange(N) * PASSO; gyy = Y0 + np.arange(N) * PASSO
GX, GY = np.meshgrid(gxx, gyy)
DEM = quota0(GX, GY)

# ---------------------------------------------------------------- 1. la rete delle strade
def pts(p): return [(p[i], p[i + 1]) for i in range(0, len(p), 2)]
def in_box(p, m=0): return any(X0 - m < x < X0 + LATO + m and Y0 - m < y < Y0 + LATO + m for x, y in p)
strade = [dict(s, p=pts(s['p'])) for s in J['strade']]
strade = [s for s in strade if in_box(s['p'], 150) and s['cls'] in CAP]
key, X = {}, []
def nid(a):
    k = (round(a[0] * 2), round(a[1] * 2))
    if k not in key: key[k] = len(X); X.append(a)
    return key[k]
for s in strade:
    P = s['p']; c = [nid(P[0])]
    for a, b2 in zip(P, P[1:]):
        L = math.dist(a, b2); n = max(1, round(L / 4))
        for i in range(1, n + 1): c.append(nid((a[0] + (b2[0] - a[0]) * i / n, a[1] + (b2[1] - a[1]) * i / n)))
    s['c'] = [x for i, x in enumerate(c) if i == 0 or x != c[i - 1]]
    # mezza larghezza "piana": carreggiata e marciapiede; vicoli e scale quella del passaggio pedonale
    s['hw'] = max(s['w'] / 2 + s['m'], s['pw'] + .1 if s['pr'] == 0 else 0, 1.6)
XA = np.array(X); NX = len(X); Zv = quota0(XA[:, 0], XA[:, 1])
# estremità che finiscono sulla strada di un'altra senza un punto in comune: si legano al punto più vicino
albero = cKDTree(XA); di = [set() for _ in range(NX)]; largo = np.zeros(NX)
for k, s in enumerate(strade):
    for i in s['c']: di[i].add(k); largo[i] = max(largo[i], s['w'] / 2)
lega = []
for k, s in enumerate(strade):
    for i in (s['c'][0], s['c'][-1]):
        if len(di[i]) > 1: continue
        best = None
        for j in albero.query_ball_point(XA[i], 7):
            if k in di[j]: continue
            d = math.dist(XA[i], XA[j])
            if d < largo[j] + 2 and (best is None or d < best[0]): best = (d, j)
        if best: lega.append((i, best[1], 8.0))
# due carreggiate che si sovrappongono nel disegno (mappa stretta) stanno alla stessa quota: un muro lì finirebbe in mezzo alla strada
guida = [k for k, s in enumerate(strade) if s['pr'] >= 2]
guida_n = {i for k in guida for i in strade[k]['c']}
for i, j in albero.query_pairs(5.5):
    if i in guida_n and j in guida_n and not di[i] & di[j] and math.dist(XA[i], XA[j]) < (largo[i] + largo[j]) * .85: lega.append((i, j, 1.0))
E, Ecap = [], []
for s in strade:
    for a, b2 in zip(s['c'], s['c'][1:]):
        L = math.dist(X[a], X[b2])
        if L > .4: E.append((a, b2, L, s['w'] if s['pr'] >= 2 else 0)); Ecap.append(CAP[s['cls']])
EA = np.array([e[0] for e in E]); EB = np.array([e[1] for e in E]); EL = np.array([e[2] for e in E]); EC = np.array(Ecap); EDR = np.array([e[3] for e in E]) > 0
rr, cc, vv, nr = [], [], [], 0
for s in strade:
    if s['cls'] == 'steps': continue
    for a, m, b2 in zip(s['c'], s['c'][1:], s['c'][2:]):
        l1 = max(.5, math.dist(X[a], X[m])); l2 = max(.5, math.dist(X[m], X[b2])); k = 2 / (l1 + l2) * (1 if s['pr'] else .3)
        rr += [nr] * 3; cc += [a, m, b2]; vv += [k / l1, -k / l1 - k / l2, k / l2]; nr += 1
D = sp.csr_matrix((vv, (rr, cc)), (nr, NX))
ponte = np.zeros(NX, bool)                      # ponti e sottopassi tengono i loro livelli
for q in J['ponti']:
    dx, dy = XA[:, 0] - q[0], XA[:, 1] - q[1]; ponte |= (abs(dx * q[2] + dy * q[3]) < q[4] + 6) & (abs(dy * q[2] - dx * q[3]) < q[5] + 2)
centro = np.minimum.reduce([XA[:, 0] - X0, X0 + LATO - XA[:, 0], XA[:, 1] - Y0, Y0 + LATO - XA[:, 1]])  # m dal bordo
solo_piede = np.ones(NX, bool)
for k in guida: solo_piede[strade[k]['c']] = False
def risolvi(anc, giri=30):
    W = np.where(solo_piede, .02, .15); W[ponte] = 50; W += np.where(centro < BORDO, 40 * np.clip(1 - centro / BORDO, 0, 1) ** 2, 0); T = Zv.copy()
    for i, z in anc.items(): W[i] = 3000 if i in ferme else 4; T[i] = z
    base = sp.diags(W) + 2e3 * (D.T @ D)
    if lega:
        r = np.arange(len(lega)); la, lb, lw = (np.array(v) for v in zip(*lega)); G = sp.csr_matrix((np.r_[lw, -lw], (np.r_[r, r], np.r_[la, lb])), (len(lega), NX)); base = base + G.T @ G
    z = Zv.copy(); pen = np.zeros(len(E), bool); w = 60 / np.maximum(EL, 1); M = EC * EL
    for _ in range(giri):
        s = z[EB] - z[EA]; pen |= abs(s) > M * .995; q = np.nonzero(pen)[0]; r = np.arange(len(q))
        G = sp.csr_matrix((np.r_[w[q], -w[q]], (np.r_[r, r], np.r_[EB[q], EA[q]])), (len(q), NX))
        z = sl.spsolve((base + G.T @ G).tocsc(), W * T + G.T @ (w[q] * np.clip(s[q], -M[q], M[q])))
    return z
def pend(z):
    d = EDR & (np.minimum(centro[EA], centro[EB]) > BORDO); s = abs(z[EB] - z[EA])[d] / EL[d]; o = np.argsort(s); cum = np.cumsum(EL[d][o]) / EL[d].sum()
    return [round(float(100 * s[o][np.searchsorted(cum, x)]), 1) for x in (.5, .9, .99)] + [round(float(100 * s.max()), 1), round(float(EL[d].sum() / 1000), 1)]
ferme = set(); anc = {int(albero.query([a[0], a[1]])[1]): a[2] for a in RG['ancore']}
ferme |= set(anc); Z = risolvi(anc); log('strade', len(strade), 'punti', NX, 'ponti dentro', sum(X0 < q[0] < X0 + LATO and Y0 < q[1] < Y0 + LATO for q in J['ponti']))

# ---------------------------------------------------------------- 2. piazze, parcheggi, campi: un piano solo
def dentro(P):
    P = np.asarray(P); m = np.zeros((N, N), bool); r, c = raster((P[:, 1] - Y0) / PASSO, (P[:, 0] - X0) / PASSO, (N, N)); m[r, c] = True; return m
piazze = []
for a in J['aree']:
    P = pts(a['p'])
    if a['t'] not in (13, 6, 8, 5) or not in_box(P, -BORDO): continue
    m = dentro(P)
    if m.sum() * PASSO ** 2 < 60: continue
    for q in piazze:                            # la stessa piazza disegnata due volte (piazza e parcheggio)
        if (q['m'] & m).sum() > .3 * min(q['m'].sum(), m.sum()): q['m'] |= m; break
    else: piazze.append(dict(m=m, t=a['t']))
ix = np.clip(np.round((XA - [X0, Y0]) / PASSO).astype(int), 0, N - 1); interno = centro > 0
for q in piazze:
    m = q['m']; q['fissa'] = None
    for r in RG['piazze']:
        if m[round((r['dentro'][1] - Y0) / PASSO), round((r['dentro'][0] - X0) / PASSO)]: q['fissa'] = r['quota']; q['n'] = r['n']
    vic = nd.binary_dilation(m, iterations=4)
    k = np.nonzero(interno & vic[ix[:, 1], ix[:, 0]] & ~solo_piede)[0]; q['nodi'] = np.nonzero(interno & m[ix[:, 1], ix[:, 0]])[0]
    yy, xx = np.nonzero(m); cx, cy = gxx[xx].mean(), gyy[yy].mean(); q['c'] = (cx, cy)
    if q['fissa'] is not None: q['piano'] = (0, 0, q['fissa']); continue
    s = slice(None, None, max(1, len(xx) // 400))
    px = np.r_[XA[k, 0], gxx[xx][s]] - cx; py = np.r_[XA[k, 1], gyy[yy][s]] - cy; pz = np.r_[Z[k], DEM[yy, xx][s]]; w0 = np.r_[np.full(len(k), 3.0), np.full(len(px) - len(k), .15 if len(k) > 3 else 1.0)]
    w = w0.copy(); A = np.c_[px, py, np.ones(len(px))]
    for _ in range(12):                          # minimi scarti (non quadrati): vince la strada che la tocca di più, non la media tra due livelli
        co = np.linalg.solve(A.T @ (A * w[:, None]) + np.diag([30, 30, 1e-9]), A.T @ (w * pz)); w = w0 / np.maximum(abs(A @ co - pz), .15)
    sc = pz.max() - pz.min(); g = math.hypot(co[0], co[1]); lung = math.sqrt(len(xx)) * PASSO
    if g * lung < .5: co[:2] = 0; co[2] = np.average(pz, weights=w)
    elif g > .10: co[:2] *= .10 / g
    q['piano'] = tuple(co)
anc2 = dict(anc)
for q in piazze:
    a, b2, c = q['piano']
    for i in q['nodi']: anc2.setdefault(int(i), a * (XA[i, 0] - q['c'][0]) + b2 * (XA[i, 1] - q['c'][1]) + c)
for q in piazze:
    if q['fissa'] is not None: ferme |= {int(i) for i in q['nodi']}
Zp = Z; Z = risolvi(anc2); PRIMA, DOPO = pend(Zv), pend(Z)
sp_ = abs(Z - Zv)[~solo_piede & (centro > BORDO)]
_s = abs(Z[EB] - Z[EA]) / EL; _i = np.nonzero(EDR & (_s > .22) & (np.minimum(centro[EA], centro[EB]) > BORDO))[0]
_v = {}
for i in _i:
    c = (round(XA[EA[i], 0] / 25) * 25, round(XA[EA[i], 1] / 25) * 25); _v[c] = max(_v.get(c, 0), round(100 * _s[i]))
RIPIDE = sorted(((v, c) for c, v in _v.items()), reverse=True)
log('ripide', RIPIDE[:40])
log('piazze', len(piazze), '· pendenza %% (metà, 90%%, 99%%, massima; km) prima %s dopo %s · spostamento 99%% %.1f max %.1f m' % (PRIMA, DOPO, np.percentile(sp_, 99), sp_.max()))

# ---------------------------------------------------------------- 3. che cosa c'è in ogni punto della griglia
def cross(ax, ay, bx, by): return ax * by - ay * bx
def attraversa(px, py, qx, qy, L):              # il segmento p-q taglia la spezzata L?
    r = np.zeros(np.broadcast(px, qx).shape, bool)
    for (ax, ay), (bx, by) in zip(L, L[1:]):
        d1 = cross(bx - ax, by - ay, px - ax, py - ay); d2 = cross(bx - ax, by - ay, qx - ax, qy - ay)
        d3 = cross(qx - px, qy - py, ax - px, ay - py); d4 = cross(qx - px, qy - py, bx - px, by - py)
        r |= (d1 * d2 < 0) & (d3 * d4 < 0)
    return r
TAGLI = [[(x + .0131, y + .0173) for x, y in t['p']] for t in RG['tagli']]   # mai esattamente su un punto della griglia
phi = np.full((N, N), 1e9); zs = np.full((N, N), np.nan); chi = np.full((N, N), -1, np.int32); carr = np.full((N, N), 1e9); asse = np.full((N, N), 1e9)
for k, s in enumerate(strade):
    for a, b2 in zip(s['c'], s['c'][1:]):
        A, B = XA[a], XA[b2]; R = s['hw'] + 6; lo = np.floor((np.minimum(A, B) - R - [X0, Y0]) / PASSO).astype(int); hi = np.ceil((np.maximum(A, B) + R - [X0, Y0]) / PASSO).astype(int) + 1
        lo = np.clip(lo, 0, N); hi = np.clip(hi, 0, N)
        if (hi <= lo).any(): continue
        sl_ = (slice(lo[1], hi[1]), slice(lo[0], hi[0])); x, y = GX[sl_], GY[sl_]; v = B - A; L2 = v @ v
        if L2 < 1e-6: continue
        t = np.clip(((x - A[0]) * v[0] + (y - A[1]) * v[1]) / L2, 0, 1); qx, qy = A[0] + t * v[0], A[1] + t * v[1]; d = np.hypot(x - qx, y - qy)
        f = d - s['hw']
        if s['pr'] == 0: f = np.maximum(f, -.9) if s['cls'] != 'steps' else np.maximum(f, -1.5)   # sulla carreggiata comanda la strada
        for L in TAGLI:
            if min(math.dist(A, p) for p in L) < 60: f = np.where((d < 14) & attraversa(x, y, qx, qy, L), 1e9, f)
        m = f < phi[sl_]; phi[sl_] = np.where(m, f, phi[sl_]); zs[sl_] = np.where(m, Z[a] + (Z[b2] - Z[a]) * t, zs[sl_]); chi[sl_] = np.where(m, k, chi[sl_])
        if s['pr'] >= 2: carr[sl_] = np.minimum(carr[sl_], d - s['w'] / 2); asse[sl_] = np.minimum(asse[sl_], d)
strada = phi < 0
casa = np.zeros((N, N), bool)
for q in J['case']:
    P = pts(q['p'])
    if in_box(P, 20): casa |= dentro(P) if len(P) > 2 else False
casa_v = casa.copy(); casa &= ~strada
H = np.full((N, N), np.nan); H[strada] = zs[strada]; tipo = np.zeros((N, N), np.int8); tipo[strada] = 1   # 1 strada, 2 piazza, 3 striscia
for q in piazze:
    m = q['m'] & ~strada & ~casa; a, b2, c = q['piano']; H[m] = (a * (GX - q['c'][0]) + b2 * (GY - q['c'][1]) + c)[m]; tipo[m] = 2
# la striscia tra il marciapiede e la facciata (e i passaggi stretti tra due case) sta alla quota della sua strada
disco = np.hypot(*np.mgrid[-2:3, -2:3]) <= 2.3
fonte = tipo > 0; str_ = nd.binary_closing(np.pad(fonte | casa, 4, mode='edge'), disco)[4:-4, 4:-4] & ~casa & ~fonte
VIC4 = [(0, 1), (0, -1), (1, 0), (-1, 0)]; VIC8 = VIC4 + [(1, 1), (1, -1), (-1, 1), (-1, -1)]
def sposta(A, d, vuoto):                        # il valore del vicino in direzione d
    R = np.full_like(A, vuoto); dy, dx = d; a = slice(max(0, dy), N + min(0, dy)); c = slice(max(0, dx), N + min(0, dx)); a2 = slice(max(0, -dy), N + min(0, -dy)); c2 = slice(max(0, -dx), N + min(0, -dx)); R[a2, c2] = A[a, c]; return R
def spezza(d):                                  # il passo verso il vicino d attraversa un taglio fatto a mano
    m = np.zeros((N, N), bool)
    for L in TAGLI:
        xs, ys = zip(*L); i0, i1 = int((min(xs) - X0) / PASSO) - 3, int((max(xs) - X0) / PASSO) + 4; j0, j1 = int((min(ys) - Y0) / PASSO) - 3, int((max(ys) - Y0) / PASSO) + 4; s_ = (slice(j0, j1), slice(i0, i1))
        m[s_] |= attraversa(GX[s_], GY[s_], GX[s_] + d[1] * PASSO, GY[s_] + d[0] * PASSO, L)
    return m
SPEZZA = {d: spezza(d) for d in VIC8}
for giro in range(10):                          # la quota della strada più vicina entra nella striscia; tra due livelli vince quello alto
    S = np.full((N, N), -1e9); da = str_ & np.isnan(H)
    if not da.any(): break
    for d in VIC4:
        v = np.where(SPEZZA[d], np.nan, sposta(H, d, np.nan)); ok = ~np.isnan(v) & ~casa; S[ok] = np.maximum(S[ok], v[ok])
    n = da & (S > -1e8); H[n] = S[n]; tipo[n] = 3
fonte = tipo > 0
dist = nd.distance_transform_edt(~fonte) * PASSO
lontano = ~fonte & ~casa & (dist > 42); H[lontano] = DEM[lontano]; tipo[lontano] = 4; fonte |= lontano   # lontano dalle strade: quote vere
libero = ~fonte & ~casa
log('griglia', N, 'strada %d piazza %d striscia %d case %d libero %d' % tuple((tipo == 1).sum() if i == 0 else (tipo == 2).sum() if i == 1 else (tipo == 3).sum() if i == 2 else casa.sum() if i == 3 else libero.sum() for i in range(5)))

# ---------------------------------------------------------------- 4. dove il terreno si stacca: sotto un livello più alto, sul bordo della strada bassa
alto = np.where(fonte & (tipo < 4), H, -1e9)
for _ in range(VICINO):
    n = alto
    for d in VIC8: n = np.maximum(n, np.where(SPEZZA[d], -1e9, sposta(alto, d, -1e9)) - .2 * PASSO * math.hypot(*d))
    alto = np.where(libero, np.maximum(alto, n), alto)
NOMURO = np.zeros((N, N), bool)                 # varchi: qui il terreno fa una rampa
def varco(x, y, r):
    NOMURO[np.hypot(GX - x, GY - y) < r] = True
for v in RG['varchi']: varco(*v)
bordo_g = np.minimum.reduce([GX - X0, X0 + LATO - GX, GY - Y0, Y0 + LATO - GY])
NOMURO |= bordo_g < BORDO * .6
for q in J['ponti']:
    if X0 < q[0] < X0 + LATO and Y0 < q[1] < Y0 + LATO: NOMURO |= (abs((GX - q[0]) * q[2] + (GY - q[1]) * q[3]) < q[4] + 8) & (abs((GY - q[1]) * q[2] - (GX - q[0]) * q[3]) < q[5] + 8)
SU = {(0, 1): 0, (1, 0): 1}
ULT = DEM.copy()
def terreno(giri=3):
    """quota dei punti liberi: una pelle tesa tra le strade, staccata sui bordi 'tagliati', che lontano torna alle quote vere"""
    taglio = {}
    for d in SU:                                # taglio[d][p]: tra p e il suo vicino d c'è un muro
        Hv, fv, lv, av, nv = sposta(H, d, np.nan), sposta(fonte, d, False), sposta(libero, d, False), sposta(alto, d, -1e9), sposta(NOMURO, d, True)
        no = NOMURO | nv; strad = np.minimum(carr, sposta(carr, d, 1e9)) < -.2; strad |= np.minimum(asse, sposta(asse, d, 1e9)) < 1.9  # un'auto ci passa sempre
        t = fonte & fv & (tipo < 4) & (sposta(tipo, d, 4) < 4) & (abs(H - Hv) > MINIMO) & ~strad
        t |= fonte & lv & (av - H > MINIMO); t |= libero & fv & (alto - Hv > MINIMO)
        taglio[d] = (t & ~no) | (SPEZZA[d] & ~casa & ~sposta(casa, d, True))
    num = -np.ones((N, N), np.int64); num[libero] = np.arange(libero.sum()); n = int(libero.sum())
    peso = (np.clip((dist - 5) / 30, 0, 1) ** 2 * .06 + 4e-4 + np.clip(1 - bordo_g / BORDO, 0, 1) ** 2 * 2)[libero]
    global ULT
    sol = ULT; fisso = np.full((N, N), np.nan)
    for giro in range(giri):
        dia = peso.copy(); rhs = peso * DEM[libero]; ri, ci = [], []
        for d in SU:
            nv, tg = sposta(num, d, -1), taglio[d]; fv, Hv = sposta(fonte, d, False), sposta(H, d, np.nan)
            q = libero & (nv >= 0); a, b2 = num[q], nv[q]; ri.append(a); ci.append(b2); np.add.at(dia, a, 1); np.add.at(dia, b2, 1)
            q = libero & fv & ~tg; np.add.at(dia, num[q], 1); np.add.at(rhs, num[q], Hv[q])
            q = fonte & (nv >= 0) & ~tg; np.add.at(dia, nv[q], 1); np.add.at(rhs, nv[q], H[q])
        q = libero & ~np.isnan(fisso); dia[num[q]] += 1e3; rhs[num[q]] += 1e3 * fisso[q]
        ri, ci = np.concatenate(ri), np.concatenate(ci); A = sp.csr_matrix((np.full(2 * len(ri), -1.0), (np.r_[ri, ci], np.r_[ci, ri])), (n, n)) + sp.diags(dia)
        Mi = sp.diags(1 / dia); x0 = sol[libero]; res = rhs - A @ x0
        dx, _ = sl.cg(A, res, atol=.003 * math.sqrt(n), rtol=1e-9, maxiter=400, M=Mi); sol[libero] = x0 + dx
        T = np.where(fonte, H, sol); cambiato = 0
        for d in SU:                            # muri troppo bassi: si attaccano; troppo alti: in cima parte la scarpata
            Tv = sposta(T, d, np.nan); s = Tv - T; tg = taglio[d]; mano = SPEZZA[d]; lv = sposta(libero, d, False); fv = sposta(fonte, d, False)
            su, giu = fonte & lv, libero & fv
            via = tg & ~mano & ((su & (s < MINIMO)) | (giu & (-s < MINIMO))); taglio[d] = tg & ~via; cambiato += int(via.sum())
            q = tg & su & ~mano & (s > MASSIMO); f2 = sposta(np.where(q, H + MASSIMO, np.nan), (-d[0], -d[1]), np.nan); m = ~np.isnan(f2); fisso[m] = f2[m]; cambiato += int(q.sum())
            q = tg & giu & ~mano & (-s > MASSIMO); fisso[q] = (Tv + MASSIMO)[q]; cambiato += int(q.sum())
        if cambiato < 20: break
    ULT = sol; return T, taglio
def pulisci(T, taglio):
    """via i muretti isolati: più corti di 3 m o mai più alti di 60 cm"""
    tocca = np.zeros((N, N), bool); sal = np.zeros((N, N))
    for d in SU:
        s = np.where(taglio[d], abs(np.nan_to_num(sposta(T, d, np.nan) - T)), 0); op = (-d[0], -d[1]); tocca |= taglio[d] | sposta(taglio[d], op, False); sal = np.maximum(sal, np.maximum(s, sposta(s, op, 0)))
    lab, n = nd.label(tocca, np.ones((3, 3))); i = range(1, n + 1); via = np.r_[False, (nd.maximum(sal, lab, i) < .6) | (nd.sum_labels(tocca, lab, i) < 5)][lab]
    for d in SU: taglio[d] &= ~via | SPEZZA[d]
def smussa(T, taglio, giri=5):
    """i cambi di quota sotto il minimo (incroci, imbocchi) diventano raccordi; non passa attraverso i muri"""
    T = T.copy(); T[casa] = np.nan
    for g in range(giri + 14):
        S = np.zeros((N, N)); C = np.zeros((N, N))
        for d, k in SU.items():
            tg = taglio[d]; v = np.where(tg, np.nan, sposta(T, d, np.nan)); ok = ~np.isnan(v); S[ok] += v[ok]; C[ok] += 1
            op = (-d[0], -d[1]); v = np.where(sposta(tg, op, False), np.nan, sposta(T, op, np.nan)); ok = ~np.isnan(v); S[ok] += v[ok]; C[ok] += 1
        M_ = S / np.maximum(C, 1); vuoti = np.isnan(T) & (C > 0)
        if g < giri: forte = np.isfinite(T) & (C > 0); T[forte] += .5 * (M_ - T)[forte]
        else: larg = NOMURO & np.isfinite(T) & (C > 0) & (bordo_g > BORDO); T[larg] += .5 * (M_ - T)[larg]
        T[vuoti] = M_[vuoti]                    # sotto le case: la quota di fuori entra dai due lati
    f = np.isnan(T)
    if f.any(): i = nd.distance_transform_edt(f, return_distances=False, return_indices=True); T = T[tuple(i)]
    return T

# ---------------------------------------------------------------- 5. ci si arriva a piedi? dove no, il muro diventa una rampa
muri_v = np.zeros((N, N), bool)
for q in J['muri']:
    P = pts(q['p'])
    if q['alt'] > .3 and in_box(P): muri_v |= dentro(P)
def zone(taglio, passa):
    """componenti dei punti dove si può camminare; una coppia divisa da un muro non è collegata"""
    # una persona è larga: conta solo dove c'è un quadretto di 2 x 2 punti liberi, senza muri dentro
    q = passa & sposta(passa, (0, 1), False) & sposta(passa, (1, 0), False) & sposta(passa, (1, 1), False)
    if taglio is not None: a, b = taglio[(0, 1)], taglio[(1, 0)]; q &= ~(a | sposta(a, (1, 0), False) | b | sposta(b, (0, 1), False))
    lab = nd.label(q)[0] - 1; R = lab.copy()
    for d in ((0, -1), (-1, 0), (-1, -1)): R = np.maximum(R, sposta(lab, d, -1))
    return R
passa = ~casa & ~muri_v; senza = zone(None, passa); aperti = []
for giro in range(6):
    T, taglio = terreno(3 if giro == 0 else 2); log('giro', giro, 'terreno, muri', sum(int(t.sum()) for t in taglio.values()))
    # vicino a un muro (70 cm) non ci sta una persona: si guarda con i passaggi larghi il giusto
    pulisci(T, taglio); R = zone(taglio, passa); princ = np.bincount(R[R >= 0]).argmax(); ps = np.bincount(senza[senza >= 0]).argmax()
    chiuse = passa & (R != princ) & (senza == ps); lab, n = nd.label(chiuse); gr = nd.sum_labels(chiuse, lab, range(1, n + 1)); da_fare = [i + 1 for i in range(n) if gr[i] * PASSO ** 2 >= 4]
    log('   zone chiuse', len(da_fare), 'su', n)
    if not da_fare: break
    og = nd.find_objects(lab)
    for i in da_fare:                           # il punto del muro col salto più piccolo verso l'esterno
        s_ = tuple(slice(max(0, q.start - 2), q.stop + 2) for q in og[i - 1]); best = None
        for d in VIC4:
            dd = d if d in SU else (-d[0], -d[1]); tg = taglio[dd] if d in SU else sposta(taglio[dd], d, False)
            m = (lab[s_] == i) & tg[s_] & (sposta(R, d, -1)[s_] != R[s_]) & (sposta(R, d, -1)[s_] >= 0)
            if not m.any(): continue
            sa = np.where(m, abs(sposta(T, d, np.nan) - T)[s_] + (0 if giro < 3 else .001) , 1e9); j = np.unravel_index(sa.argmin(), sa.shape)
            if best is None or sa[j] < best[0]: best = (sa[j], j[0] + s_[0].start, j[1] + s_[1].start)
        if best: h, y, x = best; r = 2.6 + min(5.0, h * 1.2); varco(gxx[x], gyy[y], r); aperti.append([round(float(gxx[x]), 1), round(float(gyy[y]), 1), round(float(h), 1)])
T = smussa(T, taglio)
for d in SU:                                    # dopo il raccordo: i muri rimasti senza salto spariscono
    s = abs(sposta(T, d, np.nan) - T); mano = SPEZZA[d]; taglio[d] &= (s > MINIMO * .6) | mano; taglio[d] &= ~(casa | sposta(casa, d, True)) | mano
log('varchi aperti', len(aperti))
if TAV: pickle.dump({k: v for k, v in globals().items() if k in TIENE}, open(TAV + '/terrazze_5.pkl', 'wb'))

# ---------------------------------------------------------------- 6. i muri: linee tra i punti della griglia, lisciate restando sui lati delle celle
# un taglio = un lato (d, j, i) della griglia con il muro a t (0..1) e due quote, dal lato del primo punto e dal lato del secondo
tg, LIM = {}, {}
for d, k in SU.items():
    dy, dx = d
    for j, i in zip(*np.nonzero(taglio[d])):
        j2, i2 = j + dy, i + dx; t, mobile = .5, 1
        a, b2 = phi[j, i], phi[j2, i2]
        if (a < 0) != (b2 < 0) and max(a, b2) < 50 and tipo[j2 if a < 0 else j, i2 if a < 0 else i] != 1: t = min(.95, max(.05, a / (a - b2))); mobile = 0
        if SPEZZA[d][j, i]:
            for L in TAGLI:
                for (ax, ay), (bx, by) in zip(L, L[1:]):
                    x, y = gxx[i], gyy[j]; ex, ey = dx * PASSO, dy * PASSO; den = ex * (by - ay) - ey * (bx - ax)
                    if den:
                        u = ((ax - x) * (by - ay) - (ay - y) * (bx - ax)) / den; w = ((ax - x) * ey - (ay - y) * ex) / den
                        if -1e-6 <= u <= 1 and -1e-6 <= w <= 1: t = min(.97, max(.03, u)); mobile = -1
        lo, hi = .05, .95                       # dove può scivolare il muro: fuori dalla carreggiata e ad almeno 2,15 m dalla mezzeria
        if mobile >= 0:
            for A_, v in ((carr, 0.0), (asse, 2.15)):
                a, b2 = float(A_[j, i]), float(A_[j2, i2])
                if a < v < b2: lo = max(lo, min(.95, (v - a) / (b2 - a)))
                elif b2 < v < a: hi = min(hi, max(.05, (a - v) / (a - b2)))
            if lo > hi: lo = hi = (lo + hi) / 2
            t = min(hi, max(lo, t))
        tg[(k, int(j), int(i))] = [t, mobile, 0.0, 0.0]; LIM[(k, int(j), int(i))] = (lo, hi)
def lati(j, i): return [(0, j, i), (1, j, i + 1), (0, j + 1, i), (1, j, i)]       # ab, bc, dc, ad
celle = {}
for (k, j, i) in tg:
    for q in ([(j, i), (j - 1, i)] if k == 0 else [(j, i), (j, i - 1)]):
        if q not in celle: celle[q] = [e for e in lati(*q) if e in tg]
def pos(e): t = tg[e][0]; return (gxx[e[2]] + (t * PASSO if e[0] == 0 else 0), gyy[e[1]] + (t * PASSO if e[0] == 1 else 0))
vicini = {e: [] for e in tg}
for q, l in celle.items():
    if len(l) == 2: vicini[l[0]].append(l[1]); vicini[l[1]].append(l[0])
for g in range(14):
    P_ = {e: pos(e) for e in tg}
    for e, v in vicini.items():
        m = tg[e][1]
        if m < 0 or (m == 0 and g >= 4) or len(v) < 2: continue
        c = (P_[v[0]][e[0]] + P_[v[1]][e[0]]) / 2; o = gxx[e[2]] if e[0] == 0 else gyy[e[1]]
        tg[e][0] = min(LIM[e][1], max(LIM[e][0], tg[e][0] + .6 * ((c - o) / PASSO - tg[e][0])))
for e, q in tg.items():                         # quota ai due lati del muro: quella del punto più la pendenza che arriva fin lì
    k, j, i = e; dy, dx = (0, 1) if k == 0 else (1, 0); h1, h2 = T[j, i], T[j + dy, i + dx]; g1 = g2 = 0.0
    if (k, j - dy, i - dx) not in tg and min(j - dy, i - dx) >= 0: g1 = T[j, i] - T[j - dy, i - dx]
    if (k, j + dy, i + dx) not in tg and max(j + 2 * dy, i + 2 * dx) < N: g2 = T[j + dy, i + dx] - T[j + 2 * dy, i + 2 * dx]
    q[2] = h1 + max(-.3, min(.3, g1)) * q[0]; q[3] = h2 + max(-.3, min(.3, g2)) * (1 - q[0])
def verso(e, q):                                # le due quote del lato e viste girando in senso orario attorno alla cella q: (prima, dopo)
    k, j, i = e; _, _, h1, h2 = tg[e]; n = lati(*q).index(e); return (h1, h2) if n in (0, 1) else (h2, h1)
# catene: da un lato all'altro attraverso le celle; dove finisce o si incrocia un muro si passa dal centro della cella
def centro_c(q, l):
    if len(l) == 1: return (gxx[q[1]] + PASSO / 2, gyy[q[0]] + PASSO / 2)
    P2 = [pos(e) for e in l]; return (sum(p[0] for p in P2) / len(l), sum(p[1] for p in P2) / len(l))
def quota_c(q, l):
    """quote al centro, una per zona: la zona n va dal taglio n al taglio n+1 (in senso orario)"""
    if len(l) == 1: j, i = q; return [float(T[j:j + 2, i:i + 2].mean())]
    v = [verso(e, q) for e in l]; return [(v[n][1] + v[(n + 1) % len(l)][0]) / 2 for n in range(len(l))]
arch = {}                                       # nodo -> [(altro nodo)]; nodo = lato o ('c', cella)
for q, l in celle.items():
    if len(l) == 2: arch.setdefault(l[0], []).append((l[1], q)); arch.setdefault(l[1], []).append((l[0], q))
    else:
        for e in l: arch.setdefault(e, []).append((('c', q), q)); arch.setdefault(('c', q), []).append((e, q))
def vertice(n, q, prima):
    """x, y, quota a sinistra e a destra di chi cammina lungo la catena passando nella cella q; prima = si entra da questo nodo"""
    if n[0] == 'c': return centro_c(q, celle[q]) + (None, None)
    a, b2 = verso(n, q); return pos(n) + ((a, b2) if prima else (b2, a))
fatti, CAT = set(), []
def segui(n0, n1, q):
    ch = [(n0, q, True)]; a, b2 = n0, n1; fatti.add(frozenset((a, b2)) | {q})
    while True:
        ch.append((b2, q, False))
        if b2[0] == 'c': break
        nx = [(m, q2) for m, q2 in arch[b2] if q2 != q]
        if not nx: break
        m, q2 = nx[0]; kk = frozenset((b2, m)) | {q2}
        if kk in fatti: break
        fatti.add(kk); a, b2, q = b2, m, q2
    return ch
for soglia in (0, 1):                           # prima dalle estremità, poi gli anelli
    for n in list(arch):
        if soglia == 0 and n[0] != 'c' and len(arch[n]) == 2: continue
        for m, q in arch[n]:
            if frozenset((n, m)) | {q} not in fatti: CAT.append(segui(n, m, q))
GAR = (30342, 25262)
def rdp(P, tol):
    if len(P) < 3: return P
    A, B = np.array(P[0]), np.array(P[-1]); M = np.array(P); v = B[:2] - A[:2]; L = v @ v; t = np.clip(((M[:, :2] - A[:2]) @ v) / L, 0, 1) if L > 1e-9 else np.zeros(len(M))
    d = np.max(abs(M[:, :4] - (A[:4] + (B[:4] - A[:4]) * t[:, None])) * [1, 1, .5, .5], axis=1); k = int(d.argmax())
    return [P[0], P[-1]] if d[k] < tol else rdp(P[:k + 1], tol)[:-1] + rdp(P[k:], tol)
MURI = []
def quota_g(x, y):
    fx, fy = (x - X0) / PASSO, (y - Y0) / PASSO; return min(N - 1, max(0, round(fy))), min(N - 1, max(0, round(fx)))
sys.setrecursionlimit(5000)
for ch in CAT:
    V = [vertice(*c) for c in ch]
    for i in (0, -1):                           # alle estremità il muro si azzera
        if V[i][2] is None: q = ch[i][1]; h = quota_c(q, celle[q]); z = h[0] if len(h) == 1 else None; V[i] = V[i][:2] + ((z, z) if z is not None else V[1 if i == 0 else -2][2:])
    sin = sum((v[2] or 0) - (v[3] or 0) for v in V) > 0   # il lato alto sempre dalla parte (-dy, dx)
    if not sin: V = [(v[0], v[1], v[3], v[2]) for v in V][::-1]
    P = [(v[0], v[1], min(v[2], v[3]), max(v[2], v[3])) for v in V]; lun = sum(math.dist(a[:2], b2[:2]) for a, b2 in zip(P, P[1:])); alt = max(p[3] - p[2] for p in P)
    if len(P) < 2 or lun < .05: continue
    m = len(P) // 2; mano = any(n[0] != 'c' and tg[n][1] < 0 for n, _, _ in ch); W = []
    for i, p in enumerate(P):                   # ringhiera: più di 1 m di salto e sopra ci si passa (strada, piazza, marciapiede entro 2,5 m)
        a, c = P[max(0, i - 1)], P[min(len(P) - 1, i + 1)]; dx, dy = c[0] - a[0], c[1] - a[1]; l = math.hypot(dx, dy) or 1; su = [quota_g(p[0] - dy / l * r, p[1] + dx / l * r) for r in (1.2, 2.5)]
        W.append(p + (1 if p[3] - p[2] > 1 and any(tipo[u] in (1, 2, 3) for u in su) else 0,))
    med = P[m]; asp = None
    if mano: t = min(RG['tagli'], key=lambda t: min(math.dist(med[:2], q) for q in t['p'])); asp = t['aspetto']; solido = t.get('solido', True)
    else:
        solido = True
        for x, y, ra, a in RG['aspetti']:
            if math.dist(med[:2], (x, y)) < ra: asp = a; break
        if asp is None: asp = 0 if math.dist(med[:2], GAR) < 330 else [1, 2, 3, 1, 1][(int(med[0] / 60) * 7 + int(med[1] / 60) * 3) % 5]
    r_ = [W[0]]; 
    # si semplifica a tratti con la stessa ringhiera
    out = []; i0 = 0
    for i in range(1, len(W) + 1):
        if i == len(W) or W[i][4] != W[i0][4]: out += rdp(W[i0:i], .10); i0 = i
    MURI.append(dict(p=[[round(float(c), 2) for c in v[:4]] + [int(v[4])] for v in out], a=asp, s=solido, l=round(lun, 1), h=round(float(alt), 1)))
log('muri', len(MURI), 'km %.1f' % (sum(m['l'] for m in MURI) / 1000), 'vertici', sum(len(m['p']) for m in MURI), 'tagli', len(tg), 'celle', len(celle), 'più alti', sorted(((m['h'], m['p'][len(m['p']) // 2][:2]) for m in MURI), reverse=True)[:12])
_fit, _mz = [], []
for s in strade:
    if s['pr'] < 2: continue
    for a, b2 in zip(s['c'], s['c'][1:]):
        for t in np.linspace(0, 1, 9): _fit.append((X[a][0] + (X[b2][0] - X[a][0]) * t, X[a][1] + (X[b2][1] - X[a][1]) * t)); _mz.append(s['w'] / 2)
_alb = cKDTree(_fit); _mz = np.array(_mz); stretti = []
for m in MURI:
    for p in m['p']:
        d, i = _alb.query(p[:2], k=12, distance_upper_bound=8); v = min((a - _mz[j] for a, j in zip(d, i) if j < len(_mz)), default=9)
        if v < -.4: stretti.append((round(float(v), 1), p[:2], round(p[3] - p[2], 1)))
log('muri dentro una carreggiata', len(stretti), sorted(stretti)[:12])

# ---------------------------------------------------------------- 7. quanto è fitta la mesh: 0 = un quadrato da 5 m, 1 = 2,5 m, 2 = 1,25 m
NQ = (N - 1) // 4; liv = np.zeros((NQ, NQ), np.uint8)
def errore(p):                                  # scarto massimo dalla bilineare sui quadrati di lato p passi
    A = T[::p, ::p]; e = np.zeros((N - 1, N - 1)); r = np.arange(N - 1); f = (r % p) / p; i = r // p; F, G_ = np.meshgrid(f, f)
    a, b2, c, d = A[np.ix_(i, i)], A[np.ix_(i, i + 1)], A[np.ix_(i + 1, i)], A[np.ix_(i + 1, i + 1)]
    return abs((a * (1 - F) + b2 * F) * (1 - G_) + (c * (1 - F) + d * F) * G_ - T[:-1, :-1]).reshape(NQ, 4, NQ, 4).max(axis=(1, 3))
strd = (tipo[:-1, :-1] < 4).reshape(NQ, 4, NQ, 4).any(axis=(1, 3)); tol = np.where(strd, .10, .35)
cas_q = (casa[:-1, :-1] & casa[1:, :-1] & casa[:-1, 1:] & casa[1:, 1:]).reshape(NQ, 4, NQ, 4).all(axis=(1, 3))
liv[(errore(4) > tol)] = 1; liv[(errore(2) > tol) & ~cas_q] = 2; liv[cas_q] = 0
for j, i in celle: liv[min(NQ - 1, max(0, j // 4)), min(NQ - 1, max(0, i // 4))] = 2
log('quadrati fitti', [round(float((liv == k).mean()) * 100, 1) for k in range(3)], '%')

# ---------------------------------------------------------------- 8. si scrive
BASE = float(math.floor(T.min()))
u = lambda v: max(0, min(65535, round((float(v) - BASE) * 100)))
B = bytearray(b'FT01') + struct.pack('<fffIfI', X0, Y0, PASSO, N, BASE, NQ)
_q = np.clip(np.round((T - BASE) * 100), 0, 65535).astype('<u2'); _f = io.BytesIO(); Image.frombytes('LA', (N, N), _q.tobytes()).save(_f, 'PNG', optimize=True)  # in PNG (byte basso, byte alto): un terzo dello spazio
B += struct.pack('<I', len(_f.getvalue())) + _f.getvalue() + liv.tobytes()
B += struct.pack('<I', len(tg))
for (k, j, i), q in sorted(tg.items()): B += struct.pack('<IBBHHH', (j * N + i) * 2 + k, round(q[0] * 255), 0, u(q[2]), u(q[3]), 0)
B += struct.pack('<I', len(MURI))
for m in MURI:
    B += struct.pack('<BBH', m['a'], int(m['s']), len(m['p']))
    for x, y, lo, hi, r in m['p']: B += struct.pack('<ffHHf', x, y, u(lo), u(hi), r)
open('data/terrazze.bin', 'wb').write(gzip.compress(bytes(B), 9, mtime=0)); import os
json.dump(dict(nota='Scritto da tools/terrazze.py: non si corregge qui ma in terrazze-regole.json (ancore: [x, y, quota]).', pendenze=dict(prima=PRIMA, dopo=DOPO),
    strade=[dict(id=s['id'], n=s['n'], p=[[round(X[i][0], 1), round(X[i][1], 1), round(float(Z[i]), 2)] for i in s['c']]) for s in strade if s['pr'] >= 2],
    piazze=[dict(c=[round(float(v), 1) for v in q['c']], piano=[round(float(v), 4) for v in q['piano']]) for q in piazze],
    muri=[dict(aspetto=m['a'], alto=m['h'], lungo=m['l'], p=m['p']) for m in MURI], varchi=aperti), open('data/terrazze.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
log('scritti', os.path.getsize('data/terrazze.bin'), os.path.getsize('data/terrazze.json'))
if TAV: np.savez_compressed(TAV + '/terrazze_tmp.npz', T=T, tipo=tipo, casa=casa, phi=phi, carr=carr, DEM=DEM, chi=chi, liv=liv)
