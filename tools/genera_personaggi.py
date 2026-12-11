# Personaggi 3D a pezzi per FURO (G0.9), fatti in codice senza Meshy. Gira dentro Blender 5.2 in modalità automatica:
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -P tools/genera_personaggi.py
# Scrive assets/personaggi/uomo.glb e donna.glb: uno scheletro con i nomi di Mixamo (mixamorig:Hips, ...),
# il corpo (1500–3000 triangoli) e tutti i pezzi come mesh separate (il gioco accende solo quelli della ricetta),
# e le animazioni (idle, cammina, corre, pugno, colpito, a_terra, sali_auto, scendi_auto).
# Colori: ogni faccia porta nel colore del vertice il numero del suo "posto" della tavolozza (R = posto/16),
# G = 1 dove può stare la stampa della maglia; UV = proiezione frontale (u = 0,5 + x, v = 1 - z/1,8) per stampa e tatuaggi.
# Le ricette (pezzi e colori) stanno in data/personaggi.json; lo shader è shaders/personaggio.gdshader.
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix, Euler

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
USCITA = os.path.join(RADICE, 'assets', 'personaggi')
os.makedirs(USCITA, exist_ok=True)
FPS = 24

# posti della tavolozza (uguali in shaders/personaggio.gdshader e data/personaggi.json)
PELLE, CAPELLI, MAGLIA1, MAGLIA2, PANTALONI, SCARPE, SUOLA, ACCESSORI, CALZINI, OCCHI, LABBRA, RASATI, CAPPELLO, BARBA = range(14)

def V(x, y, z): return Vector((x, y, z))

# ------------------------------------------------------------------ proporzioni dei due corpi (metri; davanti = -Y, sinistra del personaggio = +X)
def proporzioni(donna):
    k = 0.943 if donna else 1.0
    P = {'k': k, 'donna': donna}
    # busto: (z, mezza larghezza, mezza profondità, spostamento avanti)
    if donna:
        P['busto'] = [(.88, .150, .110, 0), (.95, .185, .125, 0), (1.03, .165, .110, 0), (1.10, .135, .095, 0), (1.20, .145, .100, -.005),
                      (1.28, .155, .135, -.02), (1.35, .160, .115, -.01), (1.42, .165, .095, 0), (1.47, .085, .065, 0)]
        P['spalla_x'] = .155
    else:
        P['busto'] = [(.88, .150, .105, 0), (.96, .170, .115, 0), (1.06, .158, .110, 0), (1.18, .170, .120, -.005),
                      (1.30, .185, .125, -.01), (1.40, .192, .112, 0), (1.47, .090, .070, 0)]
        P['spalla_x'] = .17
    P['busto'] = [(z * k, rx, ry, dy) for z, rx, ry, dy in P['busto']]
    # testa: (z, rx, ry, dy)
    P['testa'] = [(z * k, rx, ry, dy) for z, rx, ry, dy in [(1.553, .040, .045, -.012), (1.575, .066, .074, -.016), (1.600, .076, .088, -.013),
                  (1.640, .081, .097, -.006), (1.680, .084, .100, 0), (1.710, .080, .096, .004), (1.733, .066, .082, .008), (1.749, .038, .048, .010)]]
    P['testa_top'] = 1.757 * k
    P['collo'] = [(1.44 * k, .056), (1.585 * k, .05)]
    sx = P['spalla_x']
    sp = V(sx, 0, 1.42 * k); go = V(sx + .13 * k, .01, 1.17 * k); po = V(sx + .23 * k, 0, .94 * k); ma = V(sx + .28 * k, -.005, .78 * k)
    P['braccio'] = [(sp + V(-.05, 0, 0), .060, .060), (sp + (go - sp) * .25, .052, .054), (sp + (go - sp) * .6, .047, .050), (go, .040, .043),
                    (go + (po - go) * .5, .038, .040), (po, .029, .031)]
    P['mano'] = [(po, .02, .04), (po + (ma - po) * .45, .021, .047), (ma, .012, .03)]
    P['giunti_braccio'] = (sp, go, po, ma)
    hx = .095 if not donna else .098
    P['gamba'] = [(V(hx, 0, .97 * k), .088, .092), (V(hx, 0, .82 * k), .078, .082), (V(hx - .002, 0, .64 * k), .063, .067), (V(hx - .004, 0, .50 * k), .050, .054),
                  (V(hx - .004, .005, .40 * k), .054, .058), (V(hx - .005, .005, .25 * k), .041, .043), (V(hx - .005, 0, .09 * k), .034, .036)]
    P['giunti_gamba'] = (V(hx, 0, .93 * k), V(hx - .004, 0, .50 * k), V(hx - .005, 0, .09 * k), V(hx - .005, -.10 * k, .03), V(hx - .005, -.165 * k, .03))
    P['piede'] = [(V(hx - .005, .045, .05), .038, .04), (V(hx - .005, -.02, .045), .046, .045), (V(hx - .005, -.10 * k, .035), .046, .03), (V(hx - .005, -.165 * k, .022), .034, .016)]
    return P

# ------------------------------------------------------------------ scheletro (nomi di Mixamo)
def ossa(P):
    k = P['k']; sx = P['spalla_x']
    sp, go, po, ma = P['giunti_braccio']; an, gi, ca, pi, pu = P['giunti_gamba']
    O = {'Hips': (V(0, 0, .95 * k), V(0, 0, 1.05 * k), None), 'Spine': (V(0, 0, 1.05 * k), V(0, 0, 1.17 * k), 'Hips'),
         'Spine1': (V(0, 0, 1.17 * k), V(0, 0, 1.29 * k), 'Spine'), 'Spine2': (V(0, 0, 1.29 * k), V(0, 0, 1.43 * k), 'Spine1'),
         'Neck': (V(0, 0, 1.46 * k), V(0, 0, 1.56 * k), 'Spine2'), 'Head': (V(0, 0, 1.56 * k), V(0, 0, 1.70 * k), 'Neck'),
         'HeadTop_End': (V(0, 0, 1.70 * k), V(0, 0, 1.76 * k), 'Head')}
    for lato, s in (('Left', 1), ('Right', -1)):
        m = lambda v: V(v.x * s, v.y, v.z)
        O[lato + 'Shoulder'] = (V(.03 * s, 0, 1.40 * k), m(sp), 'Spine2')
        O[lato + 'Arm'] = (m(sp), m(go), lato + 'Shoulder'); O[lato + 'ForeArm'] = (m(go), m(po), lato + 'Arm')
        O[lato + 'Hand'] = (m(po), m(ma), lato + 'ForeArm')
        O[lato + 'UpLeg'] = (m(an), m(gi), 'Hips'); O[lato + 'Leg'] = (m(gi), m(ca), lato + 'UpLeg')
        O[lato + 'Foot'] = (m(ca), m(pi), lato + 'Leg'); O[lato + 'ToeBase'] = (m(pi), m(pu), lato + 'Foot')
    return O

# ------------------------------------------------------------------ costruttore di mesh: vertici con i pesi, facce con il posto della tavolozza
class Mesh:
    def __init__(s, O): s.v = []; s.f = []; s.fc = []; s.w = []; s.O = O
    def vert(s, p, bones):
        # pesi: inverso della distanza dalle ossa permesse (alla quarta), le due più vicine
        d = []
        for b in bones:
            a, t, _ = s.O[b]; ab = t - a; u = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
            d.append((max((a + ab * u - p).length, .004), b))
        d.sort(); d = d[:2]; ws = [(1 / x ** 4, b) for x, b in d]; tot = sum(w for w, _ in ws)
        s.v.append(p.copy()); s.w.append({b: w / tot for w, b in ws if w / tot > .02}); return len(s.v) - 1
    def face(s, idx, slot, stampa=0, out=None):
        if out is not None:  # faccia girata verso fuori (anche nei gusci con i vertici nascosti dentro la testa)
            n = Vector()
            for a in range(len(idx)):
                p, q = s.v[idx[a]], s.v[idx[(a + 1) % len(idx)]]
                n += V((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y))
            if n.dot(out) < 0: idx = list(reversed(idx))
        s.f.append(idx); s.fc.append((slot, stampa))
    def centro(s, idx): return sum((s.v[i] for i in idx), Vector()) / len(idx)

def anello(c, t, rx, ry, seg, scala=None):
    ref = V(0, 1, 0) if abs(t.y) < .9 else V(0, 0, 1)
    u = ref.cross(t).normalized(); v = t.cross(u).normalized()
    pts = []
    for j in range(seg):
        a = 2 * math.pi * j / seg; p = c + u * (rx * math.cos(a)) + v * (ry * math.sin(a))
        if scala: p = c + (p - c) * scala(p, c)
        pts.append(p)
    return pts

def tubo(M, anelli, seg, posto, bones, cap0=True, cap1=True, scala=None):
    """anelli: [(centro, rx, ry)]; posto: numero o funzione(centro faccia, direzione fuori) -> (posto, stampa)"""
    n = len(anelli); R = []
    for i, (c, rx, ry) in enumerate(anelli):
        t = (anelli[min(i + 1, n - 1)][0] - anelli[max(i - 1, 0)][0]).normalized()
        R.append([M.vert(p, bones) for p in anello(c, t, rx, ry, seg, scala)])
    def F(idx, asse):
        cf = M.centro(idx); out = (cf - asse).normalized() if (cf - asse).length > 1e-6 else V(0, 0, 1)
        r = posto(cf, out) if callable(posto) else posto
        M.face(idx, *(r if isinstance(r, tuple) else (r, 0)), out=out)
    for i in range(n - 1):
        asse = (anelli[i][0] + anelli[i + 1][0]) / 2
        for j in range(seg):
            F([R[i][j], R[i][(j + 1) % seg], R[i + 1][(j + 1) % seg], R[i + 1][j]], asse)
    for cap, i in ((cap0, 0), (cap1, n - 1)):
        if not cap: continue
        c = anelli[i][0] + (anelli[i][0] - anelli[1 if i == 0 else n - 2][0]).normalized() * min(anelli[i][1], anelli[i][2]) * .35
        ci = M.vert(c, bones)
        for j in range(seg): F([R[i][j], R[i][(j + 1) % seg], ci], anelli[i][0])

def palla(M, c, r, posto, bones, seg=8, anelli=6):
    rr = r if isinstance(r, Vector) else V(r, r, r)
    top = M.vert(c + V(0, 0, rr.z), bones); bot = M.vert(c - V(0, 0, rr.z), bones); R = []
    for i in range(1, anelli):
        th = math.pi * i / anelli
        R.append([M.vert(c + V(rr.x * math.sin(th) * math.cos(2 * math.pi * j / seg), rr.y * math.sin(th) * math.sin(2 * math.pi * j / seg), rr.z * math.cos(th)), bones) for j in range(seg)])
    F = lambda idx: M.face(idx, posto, 0, M.centro(idx) - c)
    for j in range(seg):
        F([top, R[0][j], R[0][(j + 1) % seg]]); F([bot, R[-1][(j + 1) % seg], R[-1][j]])
    for i in range(len(R) - 1):
        for j in range(seg): F([R[i][j], R[i][(j + 1) % seg], R[i + 1][(j + 1) % seg], R[i + 1][j]])

def scatola(M, c, h, posto, bones, rot=None):
    """c = centro, h = mezze misure, rot = Matrix 3x3"""
    rot = rot or Matrix.Identity(3); idx = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1): idx.append(M.vert(c + rot @ V(sx * h.x, sy * h.y, sz * h.z), bones))
    for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        f = [idx[i] for i in q]; M.face(f, posto, 0, M.centro(f) - c)

def specchio(anelli, s): return [(V(c.x * s, c.y, c.z), rx, ry) for c, rx, ry in anelli]
def gonfia(anelli, k, dk=0.0): return [(c, rx * k + dk, ry * k + dk) for c, rx, ry in anelli]

BUSTO = ['Hips', 'Spine', 'Spine1', 'Spine2', 'Neck', 'LeftShoulder', 'RightShoulder']
TESTA = ['Head', 'Neck']
def BRACCIO(L): return [L + 'Shoulder', L + 'Arm', L + 'ForeArm', L + 'Hand']
def GAMBA(L): return ['Hips', L + 'UpLeg', L + 'Leg']
def PIEDE(L): return [L + 'Leg', L + 'Foot', L + 'ToeBase']
LATI = (('Left', 1), ('Right', -1))

def busto_anelli(P, k=1.0, d=0.0, z0=0.0, z1=9.0, maglia=False):
    A = []
    for z, rx, ry, dy in P['busto']:
        if not (z0 <= z <= z1): continue
        kk, dd = k, d
        if maglia and z >= 1.38 * P['k']: kk, dd = 1.03, .012
        if maglia and z < 1.0 * P['k']: dd = d + .022
        A.append((V(0, dy, z), rx * kk + dd, ry * kk + dd))
    return A
def testa_anelli(P): return [(V(0, dy, z), rx, ry) for z, rx, ry, dy in P['testa']]

# ------------------------------------------------------------------ il corpo
def corpo(P, O):
    M = Mesh(O); k = P['k']
    tubo(M, busto_anelli(P), 20, PELLE, BUSTO)
    tubo(M, [(V(0, 0, P['collo'][0][0]), .056, .056), (V(0, -.005, P['collo'][1][0]), .05, .052)], 12, PELLE, ['Neck', 'Spine2', 'Head'])
    tubo(M, testa_anelli(P) + [(V(0, .01, P['testa_top']), .012, .012)], 20, PELLE, TESTA)
    for L, s in LATI:
        tubo(M, specchio(P['braccio'], s), 14, PELLE, BRACCIO(L))
        tubo(M, specchio(P['mano'], s), 8, PELLE, [L + 'Hand', L + 'ForeArm'])
        tubo(M, specchio(P['gamba'], s), 14, PELLE, GAMBA(L))
        tubo(M, specchio(P['piede'], s), 10, PELLE, PIEDE(L))
        # orecchie, occhi, sopracciglia
        palla(M, V(.083 * s, .005, 1.665 * k), V(.014, .022, .03), PELLE, TESTA, 6, 4)
        palla(M, V(.032 * s, -.087, 1.692 * k), .012, OCCHI, TESTA, 6, 4)
        scatola(M, V(.034 * s, -.094, 1.712 * k), V(.02, .006, .005), CAPELLI, TESTA, Matrix.Rotation(-.12 * s, 3, 'Y'))
    # naso e bocca
    tubo(M, [(V(0, -.092, 1.676 * k), .012, .01), (V(0, -.108, 1.652 * k), .014, .012), (V(0, -.1, 1.642 * k), .008, .008)], 6, PELLE, TESTA)
    scatola(M, V(0, -.094, 1.618 * k), V(.02, .006, .004), LABBRA, TESTA)
    return M

# ------------------------------------------------------------------ pezzi
def gusci_testa(P, f, extra=None):
    """guscio intorno alla testa: f(p, c) dà il fattore (>1 fuori, 0,9 = dentro la testa e non si vede)"""
    return testa_anelli(P) + (extra or []) + [(V(0, .01, P['testa_top']), .012, .012)]

def capelli(P, O, tipo):
    M = Mesh(O); k = P['k']
    def cop(attaccatura, lati, spessore):
        def s(p, c):
            front = p.y < -.03 and p.z < attaccatura
            if front: return .9
            if p.z < lati: return .9
            return spessore
        return s
    if tipo == 'rasati':
        # sopra pieni, lati rasati (posto RASATI: capelli mescolati alla pelle)
        tubo(M, testa_anelli(P) + [(V(0, .01, P['testa_top']), .012, .012)], 20,
             lambda c, o: RASATI if c.z < 1.70 * k and abs(o.x) > .55 else CAPELLI, TESTA, scala=lambda p, c: .9 if (p.y < -.04 and p.z < 1.722 * k) or p.z < 1.625 * k else (1.12 if p.z > 1.70 * k and abs(p.x) < .06 else 1.05))
    elif tipo == 'lunghi':
        tubo(M, testa_anelli(P) + [(V(0, .01, P['testa_top']), .012, .012)], 20, CAPELLI, TESTA, scala=cop(1.715 * k, 1.58 * k, 1.09))
        tubo(M, [(V(0, .07, 1.68 * k), .085, .05), (V(0, .105, 1.55 * k), .1, .045), (V(0, .125, 1.40 * k), .095, .03)], 12, CAPELLI, ['Head', 'Neck', 'Spine2'])
        for L, s in LATI: tubo(M, [(V(.07 * s, -.01, 1.66 * k), .025, .03), (V(.085 * s, .01, 1.50 * k), .03, .03), (V(.09 * s, .04, 1.40 * k), .02, .02)], 8, CAPELLI, ['Head', 'Neck', 'Spine2'])
    elif tipo == 'coda':
        tubo(M, testa_anelli(P) + [(V(0, .01, P['testa_top']), .012, .012)], 20, CAPELLI, TESTA, scala=cop(1.715 * k, 1.60 * k, 1.07))
        tubo(M, [(V(0, .1, 1.70 * k), .03, .03), (V(0, .14, 1.62 * k), .032, .03), (V(0, .155, 1.50 * k), .022, .022), (V(0, .15, 1.43 * k), .008, .008)], 8, CAPELLI, ['Head', 'Neck'])
    elif tipo == 'ricci':
        tubo(M, testa_anelli(P) + [(V(0, .01, P['testa_top']), .012, .012)], 20, CAPELLI, TESTA, scala=cop(1.715 * k, 1.60 * k, 1.1))
        n = 34
        for i in range(n):  # riccioli sparsi sulla calotta (punti di Fibonacci)
            zz = 1 - (i + .5) / n; r = math.sqrt(1 - zz * zz); a = i * 2.39996
            d = V(r * math.cos(a), r * math.sin(a), zz)
            if d.z < .05 or (d.y < -.35 and d.z < .55): continue
            palla(M, V(0, .0, 1.665 * k) + V(d.x * .095, d.y * .11, d.z * .1), .028, CAPELLI, TESTA, 6, 4)
    return M

def barba(P, O, tipo):
    M = Mesh(O); k = P['k']
    lim = 1.655 * k
    def s(p, c):
        if p.z > lim or p.y > .045: return .9
        if p.y > -.03 and p.z > 1.64 * k: return .9  # basette sottili
        if abs(p.x) < .03 and 1.61 * k < p.z < 1.63 * k and p.y < -.07: return .9  # bocca
        return 1.08
    tubo(M, testa_anelli(P)[:5], 20, BARBA, TESTA, cap0=True, cap1=False, scala=s)
    if tipo == 'lunga':
        tubo(M, [(V(0, -.07, 1.585 * k), .055, .04), (V(0, -.08, 1.52 * k), .04, .03), (V(0, -.07, 1.46 * k), .015, .012)], 10, BARBA, TESTA)
    return M

def cappello(P, O, tipo):
    M = Mesh(O); k = P['k']
    if tipo == 'coppola':
        tubo(M, [(V(0, .005, 1.715 * k), .09, .106), (V(0, .005, 1.74 * k), .095, .11), (V(0, .0, 1.768 * k), .07, .085)], 16, CAPPELLO, TESTA)
        scatola(M, V(0, -.115, 1.708 * k), V(.07, .03, .006), CAPPELLO, TESTA, Matrix.Rotation(.25, 3, 'X'))
    elif tipo == 'visiera':
        tubo(M, [(V(0, .004, 1.715 * k), .088, .104), (V(0, .006, 1.74 * k), .085, .1), (V(0, .01, 1.775 * k), .045, .055)], 16, CAPPELLO, TESTA)
        scatola(M, V(0, -.135, 1.718 * k), V(.07, .05, .005), CAPPELLO, TESTA, Matrix.Rotation(.12, 3, 'X'))
    elif tipo == 'lana':
        tubo(M, [(V(0, .005, 1.71 * k), .09, .105), (V(0, .005, 1.728 * k), .09, .105), (V(0, .008, 1.76 * k), .075, .09), (V(0, .01, 1.79 * k), .035, .045)], 16,
             lambda c, o: CAPPELLO if c.z > 1.728 * k else MAGLIA2, TESTA)
    return M

def occhiali(P, O, tipo):
    M = Mesh(O); k = P['k']; y = -.104; z = 1.692 * k; sp = .009 if tipo == 'vista' else .006
    for s in (1, -1):
        cx = .036 * s; w = .028; h = .02
        for c, hh in ((V(cx, y, z + h), V(w + sp, sp * .7, sp)), (V(cx, y, z - h), V(w + sp, sp * .7, sp)), (V(cx + w * s, y, z), V(sp, sp * .7, h)), (V(cx - w * s, y, z), V(sp, sp * .7, h))):
            scatola(M, c, hh, ACCESSORI, TESTA)
        if tipo == 'sole': scatola(M, V(cx, y + .001, z), V(w, .002, h), OCCHI, TESTA)
        scatola(M, V(.085 * s, -.045, z + .005), V(.004, .055, .004), ACCESSORI, TESTA)  # stanghette
    scatola(M, V(0, y, z + .008), V(.009, .004, .004), ACCESSORI, TESTA)
    return M

def dilatatori(P, O):
    M = Mesh(O); k = P['k']
    for s in (1, -1):
        c = V(.09 * s, .006, 1.645 * k)
        tubo(M, [(c - V(.006 * s, 0, 0), .012, .012), (c + V(.006 * s, 0, 0), .012, .012)], 10, ACCESSORI, TESTA)
    return M

def maniche(P, n, k=1.12, d=.006, posto=MAGLIA1):
    sp = P['giunti_braccio'][0]
    return [(L, specchio([(sp + V(-.015, 0, -.005), .062 * k + d, .062 * k + d)] + gonfia(P['braccio'][1:n], k, d), s)) for L, s in LATI]

def maglia(P, O, tipo):
    M = Mesh(O); kk = P['k']
    stampa = lambda c, o: (MAGLIA1, 1 if o.y < -.5 and 1.0 * kk < c.z < 1.40 * kk else 0)
    if tipo == 'maglietta':
        tubo(M, busto_anelli(P, 1.06, .008, maglia=True), 20, stampa, BUSTO, cap0=False)
        for L, a in maniche(P, 3): tubo(M, a + [(a[-1][0] + (a[-1][0] - a[-2][0]) * .3, a[-1][1], a[-1][2])], 12, MAGLIA1, BRACCIO(L), cap0=False, cap1=False)
    elif tipo == 'maglia_calcio':
        def pc(c, o):
            if abs(o.x) > .62 and c.z < 1.36 * kk: return MAGLIA2  # fianchi bordeaux
            if c.z > 1.455 * kk: return MAGLIA2  # colletto
            if o.y < -.4 and c.z > 1.37 * kk and abs(c.x) < .012 + (c.z - 1.37 * kk) * .9: return MAGLIA2  # la V
            return (MAGLIA1, 1 if o.y < -.5 and .98 * kk < c.z < 1.40 * kk and abs(o.x) < .62 else 0)
        tubo(M, busto_anelli(P, 1.09, .01, maglia=True), 20, pc, BUSTO, cap0=False)
        for L, a in maniche(P, 4, 1.2, .008):
            fine = a[-1][0] + (a[-1][0] - a[-2][0]) * .1
            tubo(M, a[:-1] + [(fine, a[-1][1], a[-1][2])], 12, lambda c, o, z=a[-1][0].z: MAGLIA2 if c.z < z + .06 else MAGLIA1, BRACCIO(L), cap0=False, cap1=False)
    elif tipo in ('felpa', 'camicia', 'giubbotto'):
        g = {'felpa': (1.1, .012), 'camicia': (1.05, .007), 'giubbotto': (1.13, .016)}[tipo]
        if tipo == 'giubbotto': pc = lambda c, o: MAGLIA2 if o.y < -.6 and abs(c.x) < .05 else MAGLIA1
        elif tipo == 'camicia': pc = lambda c, o: MAGLIA2 if (o.y < -.8 and abs(c.x) < .012) or c.z > 1.45 * P['k'] else MAGLIA1
        else: pc = stampa
        tubo(M, busto_anelli(P, *g, maglia=True), 20, pc, BUSTO, cap0=False)
        for L, a in maniche(P, 6, g[0] + .05, g[1]): tubo(M, a, 12, MAGLIA1, BRACCIO(L), cap0=False, cap1=False)
        if tipo == 'felpa':  # cappuccio abbassato dietro il collo
            tubo(M, [(V(0, .09, 1.43 * kk), .11, .05), (V(0, .12, 1.50 * kk), .1, .045), (V(0, .11, 1.55 * kk), .06, .03)], 12, MAGLIA1, ['Spine2', 'Neck'])
        if tipo == 'camicia':
            tubo(M, [(V(0, -.004, 1.455 * kk), .07, .068), (V(0, -.006, 1.50 * kk), .066, .064)], 12, MAGLIA2, ['Neck', 'Spine2'], cap0=False, cap1=False)
    elif tipo == 'canotta':
        tubo(M, [a for a in busto_anelli(P, 1.05, .006, maglia=True) if a[0].z < 1.40 * kk] + [(V(0, 0, 1.43 * kk), .12, .09)], 20, stampa, BUSTO, cap0=False)
    return M

def sotto(P, O, tipo):
    M = Mesh(O); k = P['k']
    bac = busto_anelli(P, 1.05, .008, 0, 1.07 * k)
    if tipo == 'gonna':
        tubo(M, [(V(0, 0, 1.06 * k), .17, .12), (V(0, 0, .95 * k), .2, .14), (V(0, .005, .75 * k), .24, .19), (V(0, .01, .56 * k), .26, .21)], 20, PANTALONI, ['Hips', 'LeftUpLeg', 'RightUpLeg'], cap0=True)
        return M
    tubo(M, bac, 20, PANTALONI, ['Hips', 'Spine'], cap0=True, cap1=True)
    for L, s in LATI:
        g = P['gamba']
        if tipo == 'cargo':
            a = specchio(gonfia(g[:4], 1.18, .008), s) + [(V(g[3][0].x * s, .004, .40 * k), .066, .07)]
            tubo(M, a, 14, PANTALONI, GAMBA(L), cap0=False, cap1=False)
            for zz in (.64, .74):  # tasconi
                scatola(M, V((g[2][0].x + .072) * s, .0, zz * k), V(.016, .045, .05), PANTALONI, GAMBA(L))
        else:
            fn = (lambda c, o, s=s: MAGLIA2 if o.x * s > .9 else PANTALONI) if tipo == 'tuta' else PANTALONI
            a = specchio(gonfia(g, 1.15 if tipo == 'tuta' else 1.12, .007), s)
            tubo(M, a, 14, fn, GAMBA(L), cap0=False, cap1=False)
    return M

def calzini(P, O):
    M = Mesh(O); k = P['k']
    for L, s in LATI:
        g = P['gamba']; c0 = g[5][0]; c1 = g[6][0]
        tubo(M, specchio([(g[4][0] + (c0 - g[4][0]) * .4, .053, .056), (c0, .044, .046), (c1, .037, .039)], s), 12, CALZINI, ['LeftLeg' if s > 0 else 'RightLeg'], cap0=False, cap1=False)
    return M

def scarpe(P, O, tipo):
    M = Mesh(O); k = P['k']
    for L, s in LATI:
        p = P['piede']; g = P['gamba']
        kk = 1.3 if tipo == 'ginnastica' else (1.22 if tipo == 'stivali' else 1.12)
        a = [(p[0][0] + V(0, .01, 0), .045, .05)] + [(c, rx * kk, ry * kk) for c, rx, ry in p]
        a[-1] = (a[-1][0] + V(0, -.012, -.004), a[-1][1], a[-1][2])
        sole = lambda c, o: SUOLA if c.z < .022 or (o.z < -.6) else SCARPE
        tubo(M, specchio(a, s), 12, sole if tipo != 'eleganti' else SCARPE, PIEDE(L))
        if tipo == 'stivali':
            tubo(M, specchio([(g[6][0] + V(0, 0, -.03), .048, .05), (g[6][0] + V(0, 0, .05), .045, .047), (g[5][0] + V(0, 0, -.03), .05, .052)], s), 12, SCARPE, [L + 'Leg', L + 'Foot'])
    return M

# ------------------------------------------------------------------ in Blender
def oggetto(nome, M, arm):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in M.v], [], M.f); me.update()
    col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); uv = me.uv_layers.new(name='UV')
    for poly in me.polygons:
        sl, st = M.fc[poly.index]; poly.use_smooth = True
        for li in poly.loop_indices:
            col.data[li].color = (sl / 16 + 1 / 32, float(st), 0, 1)
            p = M.v[me.loops[li].vertex_index]; uv.data[li].uv = (.5 + p.x, p.z / 1.8)
    me.color_attributes.active_color = col
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    for i, w in enumerate(M.w):
        for b, x in w.items():
            vg = ob.vertex_groups.get('mixamorig:' + b) or ob.vertex_groups.new(name='mixamorig:' + b); vg.add([i], x, 'REPLACE')
    ob.parent = arm; mod = ob.modifiers.new('Armatura', 'ARMATURE'); mod.object = arm
    me.calc_loop_triangles(); return len(me.loop_triangles)

def armatura(nome, O):
    ad = bpy.data.armatures.new(nome); arm = bpy.data.objects.new(nome, ad); bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for b, (h, t, par) in O.items():
        eb = ad.edit_bones.new('mixamorig:' + b); eb.head = h; eb.tail = t
        eb.roll = 0
    for b, (h, t, par) in O.items():
        if par: ad.edit_bones['mixamorig:' + b].parent = ad.edit_bones['mixamorig:' + par]; ad.edit_bones['mixamorig:' + b].use_connect = False
    bpy.ops.object.mode_set(mode='OBJECT'); return arm

# ------------------------------------------------------------------ animazioni: rotazioni in gradi nello spazio dell'armatura (X: avanti/indietro, Z: torsione)
# ossa in giù (gambe, braccia): avanti = X negativo; ossa in su (schiena, testa): avanti = X positivo
def posa(arm, f, R, hips=V(0, 0, 0)):
    for pb in arm.pose.bones:
        b = pb.name.split(':')[1]; e = R.get(b, (0, 0, 0))
        M3 = pb.bone.matrix_local.to_3x3(); Rw = Euler([math.radians(x) for x in e], 'XYZ').to_matrix()
        pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = (M3.inverted() @ Rw @ M3).to_quaternion()
        pb.keyframe_insert('rotation_quaternion', frame=f)
        if b == 'Hips': pb.location = M3.inverted() @ hips; pb.keyframe_insert('location', frame=f)

def braccia_giu(R, a=1.0):  # dalla posa ad A più vicine ai fianchi
    R.setdefault('LeftArm', (0, 0, 0)); R.setdefault('RightArm', (0, 0, 0))
    for L, s in LATI:
        x, y, z = R[L + 'Arm']; R[L + 'Arm'] = (x, y - 14 * s * a, z)

def azione(arm, nome, frames, fn):
    act = bpy.data.actions.new(nome); act.use_fake_user = True
    arm.animation_data_create(); arm.animation_data.action = act
    for f in range(frames + 1):
        R, hips = fn(f / frames); posa(arm, f, R, hips)
    return act

def cammina(t, corsa=False):
    ph = 2 * math.pi * t; s = math.sin(ph); c = math.cos(ph)
    A = 42 if corsa else 24; K = 85 if corsa else 38; B = 38 if corsa else 20
    R = {'LeftUpLeg': (-A * s - (12 if corsa else 3), 0, 0), 'RightUpLeg': (A * s - (12 if corsa else 3), 0, 0),
         'LeftLeg': (6 + K * max(0, c), 0, 0), 'RightLeg': (6 + K * max(0, -c), 0, 0),
         'LeftArm': (B * s, 0, 0), 'RightArm': (-B * s, 0, 0),
         'LeftForeArm': (-(75 if corsa else 14) - (10 if corsa else 8) * max(0, -s), 0, 0), 'RightForeArm': (-(75 if corsa else 14) - (10 if corsa else 8) * max(0, s), 0, 0),
         'Hips': (0, 0, (8 if corsa else 5) * s), 'Spine': ((10 if corsa else 2), 0, 0), 'Spine2': (0, 0, -(10 if corsa else 6) * s),
         'Neck': (-(6 if corsa else 0), 0, 0)}
    for L in ('Left', 'Right'):
        u = R[L + 'UpLeg'][0]; g = R[L + 'Leg'][0]; R[L + 'Foot'] = (-(u + g) * .55, 0, 0)
    braccia_giu(R, .6 if corsa else 1)
    return R, V(0, 0, (.035 if corsa else .014) * math.cos(2 * ph) - (.05 if corsa else .014))

def idle(t):
    ph = 2 * math.pi * t; R = {'Spine1': (1.5 * math.sin(ph), 0, 0), 'Neck': (1.2 * math.sin(ph + 1), 0, 2 * math.sin(ph * 1)), 'LeftForeArm': (-8, 0, 0), 'RightForeArm': (-8, 0, 0),
                               'LeftArm': (1.5 * math.sin(ph), 0, 0), 'RightArm': (-1.5 * math.sin(ph), 0, 0)}
    braccia_giu(R); return R, V(0, 0, .004 * math.sin(ph) - .004)

def guardia(a):
    return {'RightArm': (-55 * a, 0, -20 * a), 'RightForeArm': (-120 * a, 0, 0), 'LeftArm': (-50 * a, 0, 20 * a), 'LeftForeArm': (-115 * a, 0, 0)}
def pugno(t):
    # su (0–0,3), colpo (0,3–0,5), torna (0,5–1)
    a = min(1, t / .3) if t < .5 else max(0, 1 - (t - .5) / .5)
    p = 0 if t < .3 else (min(1, (t - .3) / .2) if t < .5 else max(0, 1 - (t - .5) / .35))
    R = guardia(a)
    R['RightArm'] = (-55 * a - 30 * p, 0, -20 * a + 12 * p); R['RightForeArm'] = (-120 * a * (1 - p), 0, 0)
    R['Spine2'] = (0, 0, 18 * p); R['Hips'] = (0, 0, 8 * p); R['LeftUpLeg'] = (-10 * a, 0, 0); R['LeftLeg'] = (10 * a, 0, 0)
    braccia_giu(R, 1 - a); return R, V(0, 0, -.02 * a)
def colpito(t):
    a = math.sin(math.pi * min(1, t * 1.4)) if t < .7 else 0
    R = {'Spine': (-10 * a, 0, 0), 'Spine1': (-8 * a, 0, 0), 'Head': (-18 * a, 0, 6 * a), 'LeftArm': (15 * a, 0, 0), 'RightArm': (15 * a, 0, 0),
         'LeftForeArm': (-20 * a, 0, 0), 'RightForeArm': (-20 * a, 0, 0), 'LeftLeg': (8 * a, 0, 0), 'RightLeg': (8 * a, 0, 0)}
    braccia_giu(R); return R, V(0, .06 * a, -.02 * a)
def a_terra(P):
    def f(t):
        R = {'Hips': (-90, 0, 0), 'LeftArm': (0, -30, 0), 'RightArm': (0, 30, 0), 'LeftForeArm': (-15, 0, 0), 'RightForeArm': (-15, 0, 0),
             'LeftUpLeg': (-8, 0, 4), 'LeftLeg': (14, 0, 0), 'RightUpLeg': (-3, 0, -3), 'Head': (-8, 0, 25)}
        return R, V(0, 0, .12 - .95 * P['k'])
    return f
def sali(t, dentro=True):
    a = t if dentro else 1 - t  # 0 in piedi, 1 dentro l'auto (accovacciato e girato)
    e = math.sin(math.pi * min(1, a * 1.2)) if a < .85 else 1
    R = {'Hips': (0, 0, 70 * a), 'RightUpLeg': (-70 * e, 0, 0), 'RightLeg': (90 * e, 0, 0), 'LeftUpLeg': (-45 * a, 0, 0), 'LeftLeg': (70 * a, 0, 0),
         'Spine': (25 * a, 0, 0), 'Neck': (-15 * a, 0, 0), 'LeftArm': (-30 * a, 0, 0), 'RightArm': (-40 * e, 0, 0), 'RightForeArm': (-30 * e, 0, 0)}
    braccia_giu(R); return R, V(0, 0, -.38 * a)

def genera(nome, donna):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    P = proporzioni(donna); O = ossa(P); arm = armatura('Scheletro', O)
    conti = {}
    conti['corpo'] = oggetto('corpo', corpo(P, O), arm)
    for t in ('rasati', 'lunghi', 'coda', 'ricci'): conti['capelli_' + t] = oggetto('capelli_' + t, capelli(P, O, t), arm)
    for t in ('corta', 'lunga'): conti['barba_' + t] = oggetto('barba_' + t, barba(P, O, t), arm)
    for t in ('coppola', 'visiera', 'lana'): conti['cappello_' + t] = oggetto('cappello_' + t, cappello(P, O, t), arm)
    for t in ('vista', 'sole'): conti['occhiali_' + t] = oggetto('occhiali_' + t, occhiali(P, O, t), arm)
    conti['dilatatori'] = oggetto('dilatatori', dilatatori(P, O), arm)
    for t in ('maglietta', 'maglia_calcio', 'felpa', 'camicia', 'giubbotto', 'canotta'): conti[t] = oggetto(t, maglia(P, O, t), arm)
    for t in ('pantaloni', 'cargo', 'gonna', 'tuta'): conti[t] = oggetto(t, sotto(P, O, t), arm)
    conti['calzini_alti'] = oggetto('calzini_alti', calzini(P, O), arm)
    for t in ('ginnastica', 'stivali', 'eleganti'): conti['scarpe_' + t] = oggetto('scarpe_' + t, scarpe(P, O, t), arm)
    azione(arm, 'idle', 48, idle)
    azione(arm, 'cammina', 24, lambda t: cammina(t))
    azione(arm, 'corre', 16, lambda t: cammina(t, True))
    azione(arm, 'pugno', 10, pugno)
    azione(arm, 'colpito', 10, colpito)
    azione(arm, 'a_terra', 2, a_terra(P))
    azione(arm, 'sali_auto', 14, lambda t: sali(t, True))
    azione(arm, 'scendi_auto', 14, lambda t: sali(t, False))
    arm.animation_data.action = None
    for pb in arm.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    bpy.context.scene.render.fps = FPS
    out = os.path.join(USCITA, nome + '.glb')
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_vertex_color='ACTIVE',
                              export_all_vertex_colors=False, export_skins=True, export_yup=True, export_force_sampling=True, export_def_bones=False,
                              export_optimize_animation_size=True, export_materials='NONE', export_apply=False)
    print(nome, 'triangoli:', ', '.join('%s %d' % kv for kv in conti.items()))

genera('uomo', False)
genera('donna', True)
