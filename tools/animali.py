# 0.15.0: animali per il gioco, da modelli CC0 di Quaternius (poly.pizza, in scaricati/animali) o costruiti qui (lepre, pernice).
# blender -b --factory-startup -P tools/animali.py  ->  data/animali.bin (gzip: testa JSON, poi vertici int16 per posa)
# Niente scheletri: ogni animale e' una fila di pose gia' fatte (fermo, passo 0-5, corsa 0-5, giu) che Animali3D.gd fa scorrere.
# Assi in uscita come nel gioco: x avanti, y su, z a destra, in metri veri; ogni triangolo ha il numero del suo colore nella tavolozza.
import bpy, bmesh, math, json, gzip, struct
from mathutils import Vector, Matrix, noise
Q = 'C:/Progetti/furo-godot/scaricati/animali/'
N = 6
OUT = {}

def carica(f, tri=0):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=Q + f + '.glb')
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    me = max((o for o in bpy.data.objects if o.type == 'MESH' and o.name != 'Icosphere'), key=lambda o: len(o.data.polygons))
    if tri and len(me.data.polygons) > tri:
        d = me.modifiers.new('d', 'DECIMATE'); d.ratio = tri / len(me.data.polygons); me.modifiers.move(len(me.modifiers) - 1, 0)
        bpy.context.view_layer.objects.active = me; bpy.ops.object.modifier_apply(modifier='d')
    return arm, me
def posa(arm, me, az, f, giro=None):
    for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    a = [x for x in bpy.data.actions if x.name.split('|')[-1] == az][0]; arm.animation_data.action = a
    if a.slots: arm.animation_data.action_slot = a.slots[0]
    bpy.context.scene.frame_set(int(f), subframe=f % 1); dg = bpy.context.evaluated_depsgraph_get()
    e = me.evaluated_get(dg); m = e.to_mesh(); V = [e.matrix_world @ v.co for v in m.vertices]; e.to_mesh_clear()
    return [Vector((v.x, v.z, -v.y)) for v in V] if giro else V
def facce(me):
    me.data.calc_loop_triangles(); return [tuple(t.vertices) for t in me.data.loop_triangles], [me.data.materials[t.material_index].name for t in me.data.loop_triangles]
def scrivi(nome, pose, tri, col, lungo, larghezza=1.0):
    # riferimento = posa ferma: lunga `lungo` metri, zampe a terra, centro a meta' corpo
    P0 = pose['fermo'][0]; y0 = min(v.y for v in P0); y1 = max(v.y for v in P0); z0 = min(v.z for v in P0); k = lungo / (y1 - y0); c = (y0 + y1) / 2
    frames = []; nomi = {}
    for n, L in pose.items():
        nomi[n] = [len(frames), len(L)]
        for V in L: frames.append([(-(v.y - c) * k, (v.z - z0) * k, -v.x * k * larghezza) for v in V])
    nv = len(P0); OUT[nome] = {'v': nv, 't': len(tri), 'pose': nomi, 'alto': round(max(v[1] for v in frames[0]), 3), 'largo': round(max(abs(v[2]) for v in frames[0]), 3)}
    dati = b''.join(struct.pack('<3H', *t) for t in tri) + bytes(col) + b'\0' * (len(col) % 2)
    for F in frames: dati += b''.join(struct.pack('<3h', *(max(-32767, min(32767, round(x * 5000))) for x in v)) for v in F)
    OUT[nome]['_b'] = dati; print('ANIMALE', nome, nv, 'vertici', len(tri), 'triangoli', len(frames), 'pose, alto', OUT[nome]['alto'])
## zampe che oscillano attorno all'anca: V in assi di Blender (davanti = -y); fasi = [ant. sx, ant. dx, post. sx, post. dx]
def falcata(V, anca, mezzo, amp, fasi, u, su=0.0, piega=.5):
    out = []
    for v in V:
        v = v.copy()
        if v.z < anca:
            i = (0 if v.y < mezzo[0] else 2) + (0 if v.x > 0 else 1); piv = mezzo[1] if i < 2 else mezzo[2]; w = min(1, (anca - v.z) / (anca * .35)); f = math.tau * (u + fasi[i])
            a = math.sin(f) * amp * w; d = v.z - anca; y = v.y - piv
            v.y = piv + y * math.cos(a) - d * math.sin(a); v.z = anca + y * math.sin(a) + d * math.cos(a) + max(0, math.cos(f)) * piega * amp * (anca - v.z) * .6 * w
        v.z += su * math.sin(math.tau * u); out.append(v)
    return out
TROTTO = [0, .5, .5, 0]; GALOPPO = [0, .1, .5, .6]

# mucca: ha gia' tutto
arm, me = carica('mucca2'); tri, ms = facce(me); C = {'White': 0, 'Black': 1, 'Pink': 2}
P = {'fermo': [posa(arm, me, 'Idle', 0)], 'passo': [posa(arm, me, 'Walk', i * 80 / N) for i in range(N)], 'corsa': [posa(arm, me, 'Run', i * 34 / N) for i in range(N)]}
P['giu'] = P['fermo']; scrivi('cow', P, tri, [C[m] for m in ms], 2.3)

# pecora: solo ferma, le zampe le muove falcata
arm, me = carica('pecora'); tri, ms = facce(me); F = posa(arm, me, 'Idle', 0)
P = {'fermo': [F], 'passo': [falcata(F, 1.9, (.2, -1.1, 1.3), .4, TROTTO, i / N, .04) for i in range(N)], 'corsa': [falcata(F, 1.9, (.2, -1.1, 1.3), .8, GALOPPO, i / N, .25) for i in range(N)]}
def chino(V, y0, giu):
    o = []
    for v in V:
        v = v.copy(); w = max(0, min(1, (y0 - v.y) / 1.2)); v.z -= giu * w; o.append(v)
    return o
P['giu'] = [chino(F, -1.6, 1.6)]; scrivi('sheep', P, tri, [0 if m == 'White' else 1 for m in ms], 1.25)

# cinghiale: il maiale piu' stretto, garrese alto, muso lungo, setole sul dorso e zanne
arm, me = carica('maiale'); tri, ms = facce(me); F = posa(arm, me, 'Idle', 0); rosa = ms[0]
def cingh(v):
    v = v.copy(); v.x *= .8 if v.y > -3 else .72
    if v.z > 2.4: v.z += .55 * math.exp(-((v.y + .9) / 1.5) ** 2); v.z -= .35 * max(0, min(1, (v.y - 1.5) / 2))
    if v.y < -3.6: t = -3.6 - v.y; v.y -= t * .75; v.z -= t * .28
    return v
F = [cingh(v) for v in F]; tri = list(tri); col = []
for t, m in zip(tri, ms):
    c = (F[t[0]] + F[t[1]] + F[t[2]]) / 3
    col.append(3 if c.y < -5.0 else 1 if c.z < 1.1 else 2 if c.z > 3.5 else 0)
def punta(a, b, c, d, k):
    n = len(F); F.extend([Vector(p) for p in (a, b, c, d)]); tri.extend([(n, n + 1, n + 3), (n + 1, n + 2, n + 3), (n + 2, n, n + 3), (n, n + 2, n + 1)]); col.extend([k] * 4)
for i in range(9):  # setole dal collo a meta' schiena
    y = -2.3 + i * .48; z = max(v.z for v in F[:len(me.data.vertices)] if abs(v.y - y) < .7 and abs(v.x) < .6) - .1; punta((-.13, y - .28, z), (.13, y - .28, z), (0, y + .35, z), (0, y + .3, z + .5), 2)
ym = min(v.y for v in F); zm = [v.z for v in F if v.y < ym + .5]; zm = sum(zm) / len(zm)
for s in (-1, 1): punta((s * .5, ym + .75, zm - .25), (s * .62, ym + .45, zm - .25), (s * .45, ym + .45, zm - .35), (s * .78, ym + .4, zm + .42), 4)
P = {'fermo': [F], 'passo': [falcata(F, 1.9, (.4, -1.6, 2.5), .42, TROTTO, i / N, .05) for i in range(N)], 'corsa': [falcata(F, 1.9, (.4, -1.6, 2.5), .85, GALOPPO, i / N, .3) for i in range(N)], 'giu': [chino(F, -2.2, 1.1)]}
scrivi('boar', P, tri, col, 1.4)

# cane da caccia: l'husky con le orecchie basse, bianco e marrone
arm, me = carica('husky'); oz = {g.index for g in me.vertex_groups if g.name.startswith('Ear')}; M = me.matrix_world; Mi = M.inverted()
for v in me.data.vertices:
    if sum(g.weight for g in v.groups if g.group in oz) > .4:
        w = M @ v.co; h = max(0, w.z - 2.8); w.z -= h * 2.1; w.x += math.copysign(.1 + h * .25, w.x); w.y += .05; v.co = Mi @ w
d = me.modifiers.new('d', 'DECIMATE'); d.ratio = 1350 / len(me.data.polygons); bpy.context.view_layer.objects.active = me; me.modifiers.move(len(me.modifiers) - 1, 0); bpy.ops.object.modifier_apply(modifier='d')
tri, ms = facce(me); F = posa(arm, me, 'Idle', 0); col = []
for t, m in zip(tri, ms):
    c = (F[t[0]] + F[t[1]] + F[t[2]]) / 3
    col.append(2 if m in ('Material.002', 'Material.006') else 1 if c.y < -1.55 and c.z > 2.35 or (abs(c.y - .35) < .5 and c.z > 1.55) else 0)
P = {'fermo': [F], 'passo': [posa(arm, me, 'Walk', i * 25 / N) for i in range(N)], 'corsa': [posa(arm, me, 'Gallop', i * 13 / N) for i in range(N)], 'giu': [posa(arm, me, 'Idle_2_HeadLow', 48)]}
scrivi('dog', P, tri, col, 1.0)

# lepre e pernice: palle schiacciate (ico 1 o 2), pochi triangoli
V = []; T = []; K = []
def palla(c, r, k, suddiv=2, giro=0.0):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=suddiv, radius=1); R = Matrix.Rotation(giro, 3, 'X'); n = len(V); bm.verts.index_update()
    V.extend([Vector(c) + R @ Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])) for v in bm.verts]); T.extend([tuple(n + v.index for v in f.verts) for f in bm.faces]); K.extend([k] * len(bm.faces)); bm.free(); return range(n, len(V))
palla((0, .1, .2), (.085, .2, .095), 0); palla((0, .2, .22), (.1, .12, .12), 0); palla((0, -.14, .27), (.05, .08, .07), 0, 2, .5); palla((0, -.22, .33), (.045, .075, .05), 0); palla((0, -.29, .315), (.022, .02, .02), 2, 1)
palla((0, .32, .25), (.035, .035, .035), 1, 1)
for s in (-1, 1):
    palla((s * .028, -.15, .45), (.016, .025, .1), 0, 2, -.35); palla((s * .028, -.118, .535), (.014, .018, .025), 2, 1); palla((s * .038, -.25, .35), (.012, .014, .014), 2, 1)
    palla((s * .05, -.12, .11), (.022, .028, .11), 0, 1); palla((s * .07, .2, .1), (.03, .06, .1), 0, 1); palla((s * .07, .13, .02), (.025, .08, .02), 1, 1)
F = V
def salto(u):  # a balzi: le zampe davanti insieme, quelle dietro insieme, il corpo su e giu
    return falcata(F, .2, (.03, -.12, .18), 1.1, [0, .05, .5, .55], u, .07, .3)
P = {'fermo': [F], 'passo': [falcata(F, .2, (.03, -.12, .18), .4, GALOPPO, i / N, .02) for i in range(N)], 'corsa': [salto(i / N) for i in range(N)], 'giu': [chino(F, .3, .05)]}
scrivi('hare', P, T, K, .72)
V = []; T = []; K = []
palla((0, 0, .15), (.085, .14, .09), 0); palla((0, -.03, .125), (.07, .1, .07), 1); palla((0, -.12, .25), (.04, .045, .05), 2, 2, .2); palla((0, -.135, .225), (.03, .03, .035), 4, 1); palla((0, -.175, .25), (.012, .03, .012), 3, 1); palla((0, .17, .15), (.05, .08, .02), 0, 1, -.2)
for s in (-1, 1): palla((s * .035, -.01, .035), (.01, .012, .05), 3, 1)
ali = [palla((s * .085, .02, .165), (.018, .12, .055), 5, 2, -.1) for s in (-1, 1)]
F = V
def volo(u):
    o = [v.copy() for v in F]; a = math.sin(math.tau * u) * .9 + .15
    for s, r in zip((-1, 1), ali):
        for i in r:
            v = F[i]; l = (v.z - .11) * 2.9; o[i] = Vector((s * (.06 + l * math.cos(a)), v.y * .9, .2 + l * math.sin(a) + (v.x * s - .085) * .5))
    return o
P = {'fermo': [F], 'passo': [falcata(F, .09, (9, -.01, 0), .5, TROTTO, i / N, .006) for i in range(N)], 'corsa': [volo(i / N) for i in range(N)], 'giu': [chino(F, 0, .1)]}
scrivi('partridge', P, T, K, .42)

b = b''; testa = {}
for n, d in OUT.items(): x = d.pop('_b'); d['da'] = len(b); testa[n] = d; b += x
t = json.dumps(testa).encode(); t += b' ' * (-(len(t) + 4) % 4)
open('C:/Progetti/furo-godot/data/animali.bin', 'wb').write(gzip.compress(struct.pack('<I', len(t)) + t + b, 9)); print('ANIMALE totale', len(b))
