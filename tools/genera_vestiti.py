# G0.10: personaggi di FURO sui corpi "Regular" dei Universal Base Characters di Quaternius (CC0).
# Gira con Blender 5.2 senza finestra:
#   "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/genera_vestiti.py
# Legge i pacchetti scompattati in scaricati/estratti/ (non vanno su git) e scrive:
#   assets/personaggi/uomo.glb, donna.glb   corpo diviso in pezzi di pelle, vestiti, capelli, accessori (stesso scheletro)
#   assets/personaggi/animazioni.glb        le animazioni scelte dalle Universal Animation Library 1 e 2
#   assets/personaggi/pezzi.json            per ogni pezzo: triangoli e pezzi di pelle che nasconde
# Metodo dei vestiti: si prende la superficie del corpo nella zona del vestito, si taglia con piani dritti (orli puliti),
# si liscia (niente muscoli dipinti), si gonfia verso fuori. Niente spessore: il materiale si disegna dai due lati (con il Solidify il contorno da
# fumetto copriva il vestito). I pesi dello scheletro restano quelli
# del corpo, quindi il vestito segue il corpo e non lo buca. Sotto i vestiti i pezzi di pelle coperti si nascondono.
import bpy, bmesh, math, json, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

R = 'C:/Progetti/furo-godot/'
EST = R + 'scaricati/estratti/'
UBC = EST + 'Universal Base Characters Source/'
CORPO = UBC + 'Base Characters/Exports/Godot - UE/Regular_%s_FullBody.gltf'
CAPDIR = UBC + 'Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/'
UAL1 = EST + 'Universal Animation Library/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb'
UAL2 = EST + 'Universal Animation Library 2/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb'
OUT = R + 'assets/personaggi/'

# posti della tavolozza (lo shader personaggio.gdshader ha gli stessi numeri)
S = dict(pelle=0, capelli=1, maglia1=2, maglia2=3, pantaloni=4, scarpe=5, suola=6, accessori=7, calzini=8, cappello=9,
         occhi=10, bianco=11, cuciture=12, lenti=13, metallo=14)

CAPELLI = {  # pezzo del gioco: (cartella, file di Quaternius)
    'capelli_rasati': ('Male', 'Hair_Buzzed'), 'capelli_riga': ('Male', 'Hair_SimpleParted'), 'capelli_indietro': ('Male', 'Hair_SlickBack'),
    'capelli_stempiati': ('Male', 'Hair_Balding'), 'capelli_cresta': ('Male', 'Hair_Mohawk'), 'capelli_codino': ('Male', 'Hair_Ponytail'),
    'capelli_treccine': ('Male', 'Hair_Dreads'),
    'capelli_lunghi': ('Female', 'Hair_Long'), 'capelli_caschetto': ('Female', 'Hair_Bob'), 'capelli_chignon': ('Female', 'Hair_Buns'),
    'capelli_coda': ('Female', 'Hair_Ponytail_2'), 'capelli_corti': ('Female', 'Hair_BuzzedFemale'),
    'barba_corta': ('Male', 'Hair_Beard'), 'baffi': ('Male', 'Hair_Moustache'), 'basettoni': ('Male', 'Hair_MuttonChops'),
}

# animazioni tenute (nome di Quaternius -> nome nel gioco)
ANIM = {
    'Idle_Loop': 'fermo', 'Walk_Loop': 'cammina', 'Jog_Fwd_Loop': 'corre', 'Sprint_Loop': 'sprint',
    'Punch_Jab': 'jab', 'Punch_Cross': 'diretto', 'Melee_Hook': 'gancio', 'Hit_Chest': 'colpito', 'Hit_Head': 'colpito_testa',
    'Hit_Knockback': 'spinto_via', 'Death01': 'morte', 'LayToIdle': 'rialzati', 'Sitting_Enter': 'siede', 'Sitting_Idle_Loop': 'seduto',
    'Sitting_Exit': 'si_alza', 'Sitting_Talking_Loop': 'seduto_parla', 'Push_Loop': 'spinge', 'Driving_Loop': 'guida', 'Interact': 'tocca',
    'Idle_Talking_Loop': 'parla', 'Idle_FoldArms_Loop': 'braccia_conserte', 'Idle_TalkingPhone_Loop': 'telefono', 'Idle_No_Loop': 'no',
    'Yes': 'si', 'Dance_Loop': 'balla', 'PickUp_Table': 'prende', 'Walk_Carry_Loop': 'porta', 'Crouch_Idle_Loop': 'accovacciato',
    'Fixing_Kneeling': 'ripara', 'Consume': 'beve',
    'Jump_Start': 'stacco', 'Jump_Land': 'atterra', 'ClimbUp_1m': 'arrampica',  # 0.13.4
    'Pistol_Aim_Neutral': 'mira', 'Pistol_Shoot': 'spara', 'Pistol_Reload': 'ricarica', 'Sword_Attack': 'fendente', 'Sword_Regular_A': 'largo', 'Sword_Regular_B': 'pesante',  # 0.15.0
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def importa(path):
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in prima]


def link(o):
    bpy.context.scene.collection.objects.link(o)
    return o


# ------------------------------------------------------------------ misure dal corpo
class Corpo:
    def __init__(s, arm, body):
        s.arm = arm; s.body = body
        mw = arm.matrix_world
        s.B = {b.name: (mw @ b.head_local, mw @ b.tail_local) for b in arm.data.bones}
        z = lambda n: s.B[n][0].z
        s.z_cav = z('thigh_l') - 0.10                 # cavallo: sotto è gamba
        s.z_vita = z('pelvis') + 0.13                  # cintura dei pantaloni
        s.z_orlo = z('pelvis') + 0.02                  # orlo della maglietta
        s.z_petto = z('spine_02')
        s.z_collo = z('neck_01') + 0.005               # girocollo
        s.x_spalla = abs(s.B['upperarm_l'][0].x) - 0.03  # oltre: braccio
        s.z_ascella = z('spine_02') - 0.02
        s.braccio = {'l': ['upperarm_l', 'lowerarm_l', 'hand_l'], 'r': ['upperarm_r', 'lowerarm_r', 'hand_r']}
        # G0.11: girocollo che segue la base del collo. Sopra z_collo, fuori dal collo (trapezi), è ancora busto: prima la maglia
        # finiva con un taglio orizzontale e da sopra si vedeva la pelle delle spalle intorno al collo
        n0 = s.B['neck_01'][0]; s.collo = Vector((n0.x, n0.y))
        mw_b = body.matrix_world
        rr = sorted((Vector(((mw_b @ v.co).x, (mw_b @ v.co).y)) - s.collo).length for v in body.data.vertices if abs((mw_b @ v.co).z - (s.z_collo + 0.035)) < 0.008)
        s.r_collo = (rr[len(rr) // 3] if rr else 0.06) + 0.012
        s.gamba = {'l': ['thigh_l', 'calf_l', 'foot_l'], 'r': ['thigh_r', 'calf_r', 'foot_r']}

    # altezza "da busto": i trapezi sopra il girocollo contano come appena sotto (G0.11)
    def zb(s, p):
        if s.z_collo < p.z < s.z_collo + 0.09 and (Vector((p.x, p.y)) - s.collo).length > s.r_collo and p.y > s.collo.y - s.r_collo * 0.6:
            return s.z_collo - 0.001
        return p.z

    # regione geometrica: busto (testa compresa), braccio_l/r, gamba_l/r
    def regione(s, p):
        if p.z > s.z_ascella and abs(p.x) > s.x_spalla: return 'braccio_' + ('l' if p.x > 0 else 'r')
        if p.z < s.z_cav: return 'gamba_' + ('l' if p.x > 0 else 'r')
        return 'busto'

    # coordinata lungo la catena di ossa: 0..1 primo osso, 1..2 secondo, 2..3 terzo
    def coord(s, p, catena):
        for k, n in enumerate(catena):
            h, t = s.B[n]; d = t - h
            tt = (p - h).dot(d) / d.length_squared
            if tt < 1 or k == len(catena) - 1: return k + max(tt, 0.0)
        return 0.0

    def catena(s, reg):
        return s.braccio[reg[-1]] if reg.startswith('braccio') else s.gamba[reg[-1]]

    # piano perpendicolare alla catena alla coordinata a
    def piano(s, reg, a):
        cat = s.catena(reg); k = min(int(a), len(cat) - 1); t = a - k
        h, tl = s.B[cat[k]]
        return h + (tl - h) * t, (tl - h).normalized()


# ------------------------------------------------------------------ taglio di una copia del corpo
def info_facce(c, bm):
    out = {}
    for f in bm.faces:
        p = f.calc_center_median(); reg = c.regione(p)
        out[f] = (reg, p, c.coord(p, c.catena(reg)) if reg != 'busto' else 0.0)
    return out


def dentro(c, reg, p, s_, sp):
    """sp = dict(busto=(zmin, zmax), braccia=(a, b), gambe=(a, b))"""
    if reg == 'busto':
        r = sp.get('busto')
        return r is not None and r[0] <= c.zb(p) <= r[1]
    r = sp.get('braccia' if reg.startswith('braccio') else 'gambe')
    return r is not None and r[0] <= s_ <= r[1]


def ritaglia(c, bm, sp, margine=0.12):
    # 1) via le facce lontane dalla zona
    inf = info_facce(c, bm)
    largo = dict((k, (v[0] - margine, v[1] + margine)) for k, v in sp.items() if isinstance(v, tuple))
    via = [f for f, (reg, p, s_) in inf.items() if not dentro(c, reg, p, s_, largo)]
    bmesh.ops.delete(bm, geom=via, context='FACES')
    # 2) tagli dritti: piani orizzontali sul busto, perpendicolari all'osso su braccia e gambe
    tagli = []
    if sp.get('busto'):
        z0, z1 = sp['busto']
        tagli.append(('busto', Vector((0, 0, z0)), Vector((0, 0, 1))))
        tagli.append(('busto', Vector((0, 0, z1)), Vector((0, 0, 1))))
    for chiave, regs in (('braccia', ('braccio_l', 'braccio_r')), ('gambe', ('gamba_l', 'gamba_r'))):
        if sp.get(chiave):
            for reg in regs:
                for a in sp[chiave]:
                    if a > 0.001 and a < 2.999:
                        co, no = c.piano(reg, a); tagli.append((reg, co, no))
    for reg, co, no in tagli:
        geom = [f for f in bm.faces if c.regione(f.calc_center_median()) == reg]
        if not geom: continue
        ed = set(e for f in geom for e in f.edges); ve = set(v for f in geom for v in f.verts)
        bmesh.ops.bisect_plane(bm, geom=list(ve) + list(ed) + geom, plane_co=co, plane_no=no, dist=0.0005)
    # 3) via quello che sta fuori, ora con il centro esatto
    inf = info_facce(c, bm)
    via = [f for f, (reg, p, s_) in inf.items() if not dentro(c, reg, p, s_, sp)]
    bmesh.ops.delete(bm, geom=via, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')


def copia(src, nome, normali=False):
    """normali=False: via le normali personalizzate del glTF (dopo il Solidify il guscio interno le avrebbe ancora verso
    fuori e il contorno da fumetto lo gonfierebbe sopra il vestito)"""
    o = src.copy(); o.data = src.data.copy(); o.name = nome; o.data.name = nome
    if not normali:
        a = o.data.attributes.get('custom_normal')
        if a: o.data.attributes.remove(a)
        for poly in o.data.polygons: poly.use_smooth = True
    link(o)
    return o


def colori(o, fn):
    """fn(p, reg, s) -> posto della tavolozza; scrive il colore 'Col' per angolo (R = posto, G = 1 se prende la stampa)"""
    me = o.data
    for a in list(me.color_attributes): me.color_attributes.remove(a)
    col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    me.color_attributes.active_color = col
    me.attributes.active_color_name = col.name; me.attributes.default_color_name = col.name
    return col


def scrivi_colori(c, o, fn, stampa=False, b=0.0):
    """b: texture dei capelli (0 nessuna, 0.25 T_Hair_1, 0.75 T_Hair_2)"""
    me = o.data
    col = colori(o, fn)
    mw = o.matrix_world
    for poly in me.polygons:
        p = mw @ poly.center; reg = c.regione(p)
        s_ = c.coord(p, c.catena(reg)) if reg != 'busto' else 0.0
        k = fn(p, reg, s_)
        rgb = ((k + 0.5) / 16.0, 1.0 if stampa else 0.0, b, 1.0)
        for li in poly.loop_indices: col.data[li].color = rgb


def senza_armatura(o):
    for m in list(o.modifiers):
        if m.type == 'ARMATURE': o.modifiers.remove(m)


def con_armatura(o, arm):
    senza_armatura(o)
    m = o.modifiers.new('Armature', 'ARMATURE'); m.object = arm
    o.parent = arm


def applica(o, mod):
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o], selected_editable_objects=[o]):
        bpy.ops.object.modifier_apply(modifier=mod.name)


# ------------------------------------------------------------------ vestiti
def vestito(c, nome, sp, gonfia, posto, liscia=4, stampa=False, ritocco=None, b=0.0):
    """gonfia(p, reg, s) -> metri verso fuori; posto(p, reg, s) -> posto della tavolozza"""
    o = copia(c.body, nome); senza_armatura(o)
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)  # il glTF divide i vertici sulle cuciture delle UV: gonfiando si aprirebbero
    ritaglia(c, bm, sp)
    bordo = set(v for e in bm.edges if e.is_boundary for v in e.verts)
    dentro_v = [v for v in bm.verts if v not in bordo]
    for _ in range(liscia):
        bmesh.ops.smooth_vert(bm, verts=dentro_v, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    sposta = []
    for v in bm.verts:
        p = v.co.copy(); reg = c.regione(p); s_ = c.coord(p, c.catena(reg)) if reg != 'busto' else 0.0
        sposta.append((v, v.normal * gonfia(p, reg, s_)))
    for v, d in sposta: v.co += d
    if ritocco: ritocco(bm)
    # G0.11: il girocollo segue la base del collo tagliando tra le facce: si liscia lungo il bordo (niente denti)
    bordo = set(v for e in bm.edges if e.is_boundary for v in e.verts)
    for _ in range(8):
        nuovo = {}
        for v in bordo:
            if v.co.z > c.z_collo - 0.03:
                nb = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
                if len(nb) == 2: nuovo[v] = v.co * 0.5 + (nb[0].co + nb[1].co) * 0.25
        for v, q in nuovo.items(): v.co = q
    bm.to_mesh(o.data); bm.free()
    scrivi_colori(c, o, posto, stampa, b)
    con_armatura(o, c.arm)
    return o


def liscio(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


def canotta(c):
    """G0.13: canotta vera. Spalline larghe (dal bordo del collo per 5 cm), giromanica dritta che scende fino a sotto
    l'ascella con l'angolo arrotondato, scollo a U più basso davanti che dietro. Tagli con piani (orli puliti)"""
    x_sp = c.r_collo + 0.05                      # fuori dalla spallina: giromanica (dietro)
    x_sa = c.r_collo + 0.075                     # 0.13.1: davanti la giromanica parte più in fuori: col braccio avanti si vedeva il fianco del seno
    xs = lambda p: x_sa if p.y < c.collo.y else x_sp
    z_gm = c.B['upperarm_l'][0].z - 0.12         # fondo della giromanica: 0.13.1 all'ascella vera (prima spine_02 - 5,5 cm, 15 cm più giù: dai fianchi si vedeva il reggiseno della pelle)
    r_sc = c.r_collo + 0.008                     # mezza larghezza dello scollo
    z_av, z_di = c.z_collo - 0.085, c.z_collo - 0.03  # fondo dello scollo davanti e dietro
    cx, cy = c.collo.x, c.collo.y
    def taglia(bm, co, no, filtro):
        geom = [f for f in bm.faces if filtro(f.calc_center_median())]
        if not geom: return
        ed = set(e for f in geom for e in f.edges); ve = set(v for f in geom for v in f.verts)
        bmesh.ops.bisect_plane(bm, geom=list(ve) + list(ed) + geom, plane_co=co, plane_no=no, dist=0.0005)
    def fn(bm):
        for lato in (1, -1):
            taglia(bm, Vector((cx + lato * x_sp, 0, 0)), Vector((1, 0, 0)), lambda p: p.z > z_gm - 0.03 and p.y >= cy)
            taglia(bm, Vector((cx + lato * x_sa, 0, 0)), Vector((1, 0, 0)), lambda p: p.z > z_gm - 0.03 and p.y < cy)
            taglia(bm, Vector((cx + lato * r_sc, 0, 0)), Vector((1, 0, 0)), lambda p: p.z > z_av - 0.03)
        taglia(bm, Vector((0, 0, z_gm)), Vector((0, 0, 1)), lambda p: abs(p.x - cx) > xs(p) - 0.03)
        taglia(bm, Vector((0, 0, z_av)), Vector((0, 0, 1)), lambda p: abs(p.x - cx) < r_sc + 0.03 and p.y < cy)
        taglia(bm, Vector((0, 0, z_di)), Vector((0, 0, 1)), lambda p: abs(p.x - cx) < r_sc + 0.03 and p.y >= cy)
        def via(p):
            if abs(p.x - cx) > xs(p) and p.z > z_gm: return True  # giromanica
            if abs(p.x - cx) < r_sc and p.z > (z_av if p.y < cy else z_di): return True  # scollo
            return False
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if via(f.calc_center_median())], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        # angoli arrotondati: il bordo della giromanica e dello scollo si liscia
        bordo = set(v for e in bm.edges if e.is_boundary for v in e.verts if v.co.z > z_gm - 0.02)
        for _ in range(6):
            nuovo = {}
            for v in bordo:
                nb = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
                if len(nb) == 2: nuovo[v] = v.co * 0.5 + (nb[0].co + nb[1].co) * 0.25
            for v, q in nuovo.items(): v.co = q
    return fn


def scollo_v(c, profondo=0.11, largo=0.065):
    """taglio a V sul davanti (il davanti guarda verso -Y)"""
    zv = c.z_collo - profondo
    def fn(bm):
        k = profondo / largo
        for segno in (1, -1):
            geom = [f for f in bm.faces if f.calc_center_median().y < 0 and f.calc_center_median().z > zv - 0.02]
            if not geom: continue
            ed = set(e for f in geom for e in f.edges); ve = set(v for f in geom for v in f.verts)
            no = Vector((-k * segno, 0, 1)).normalized()
            bmesh.ops.bisect_plane(bm, geom=list(ve) + list(ed) + geom, plane_co=Vector((0, 0, zv)), plane_no=no, dist=0.0005)
        via = []
        for f in bm.faces:
            p = f.calc_center_median()
            if p.y < 0 and p.z > zv + k * abs(p.x): via.append(f)
        bmesh.ops.delete(bm, geom=via, context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    return fn


def pesi_da(o, c, fn):
    """pesi per una mesh nuova: fn(p) -> {osso: peso}"""
    for vg in list(o.vertex_groups): o.vertex_groups.remove(vg)
    gr = {}
    for v in o.data.vertices:
        for n, w in fn(o.matrix_world @ v.co).items():
            if n not in gr: gr[n] = o.vertex_groups.new(name=n)
            gr[n].add([v.index], w, 'REPLACE')


def mesh_nuova(nome, bm):
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    return link(bpy.data.objects.new(nome, me))


def pesi_bacino(c, p):
    """busto basso e gambe: bacino sopra, cosce sotto, sfumato al centro"""
    if p.z > c.z_cav + 0.06: return {'pelvis': 1.0}
    lato = 'l' if p.x > 0 else 'r'
    t = liscio((c.z_cav + 0.06 - p.z) / 0.2); m = liscio(abs(p.x) / 0.06)
    d = {'pelvis': 1 - t}
    if t * m > 0: d['thigh_' + lato] = t * m
    if t * (1 - m) > 0: d['thigh_l'] = d.get('thigh_l', 0) + t * (1 - m) / 2; d['thigh_r'] = d.get('thigh_r', 0) + t * (1 - m) / 2
    return d


def tubo(c, nome, z0, z1, r0, r1, posto, seg=24, anelli=8):
    """gonna e falde: tubo ellittico intorno al bacino, largo come il corpo a ogni altezza"""
    bvh = BVHTree.FromObject(c.body, bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new(); righe = []
    for j in range(anelli + 1):
        t = j / anelli; z = z0 + (z1 - z0) * t
        # larghezza del corpo a quell'altezza (raggi verso fuori)
        rx = ry = 0.0
        for dirz in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
            o = Vector((dirz[0] * 0.6, dirz[1] * 0.6, z)); hit = bvh.ray_cast(o, Vector((-dirz[0], -dirz[1], 0)))
            if hit[0]:
                if dirz[0]: rx = max(rx, abs(hit[0].x))
                else: ry = max(ry, abs(hit[0].y))
        extra = r0 + (r1 - r0) * t
        riga = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            riga.append(bm.verts.new((math.cos(a) * (rx + extra), math.sin(a) * (ry + extra) + 0.01, z)))
        righe.append(riga)
    for j in range(anelli):
        for i in range(seg):
            a, b = righe[j][i], righe[j][(i + 1) % seg]; cc, d = righe[j + 1][(i + 1) % seg], righe[j + 1][i]
            bm.faces.new((a, b, cc, d))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = mesh_nuova(nome, bm)
    # le normali verso fuori
    me = o.data
    if sum((p.normal.x * p.center.x + p.normal.y * p.center.y) for p in me.polygons) < 0:
        me.flip_normals()
    uv = me.uv_layers.new(name='UVMap')
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = (0.5 + math.atan2(v.y, v.x) / (2 * math.pi), v.z / 2)
    scrivi_colori(c, o, posto)
    pesi_da(o, c, lambda p: pesi_gonna(c, p))
    con_armatura(o, c.arm)
    return o


def pesi_gonna(c, p):
    """G0.11: la gonna segue le cosce per l'80% (prima del tutto: camminando si apriva tra le gambe; a metà le cosce la bucavano)"""
    d = pesi_bacino(c, p); g = {k: v * 0.8 for k, v in d.items() if k != 'pelvis'}
    g['pelvis'] = 1.0 - sum(g.values())
    return g


def scatola(bm, centro, dx, dy, dz):
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r['verts']:
        v.co = Vector((centro.x + v.co.x * dx, centro.y + v.co.y * dy, centro.z + v.co.z * dz))
    return r['verts']


def pezzo_rigido(c, nome, bm, osso, posto_fn):
    o = mesh_nuova(nome, bm)
    o.data.uv_layers.new(name='UVMap')
    scrivi_colori(c, o, posto_fn)
    pesi_da(o, c, lambda p: {osso: 1.0})
    con_armatura(o, c.arm)
    return o


def tasche_cargo(c):
    bm = bmesh.new()
    bvh = BVHTree.FromObject(c.body, bpy.context.evaluated_depsgraph_get())
    for lato, sx in (('l', 1), ('r', -1)):
        co, no = c.piano('gamba_' + lato, 0.6)
        hit = bvh.ray_cast(Vector((sx * 0.5, co.y, co.z)), Vector((-sx, 0, 0)))
        x = abs(hit[0].x) if hit[0] else abs(co.x) + 0.07
        scatola(bm, Vector((sx * (x + 0.03), co.y + 0.005, co.z)), 0.022, 0.09, 0.12)
        scatola(bm, Vector((sx * (x + 0.034), co.y + 0.005, co.z + 0.055)), 0.022, 0.095, 0.028)  # patta
    o = mesh_nuova('v_cargo_tasche', bm)
    o.data.uv_layers.new(name='UVMap')
    scrivi_colori(c, o, lambda p, r, s: S['cuciture'])
    pesi_da(o, c, lambda p: {'thigh_' + ('l' if p.x > 0 else 'r'): 1.0})
    con_armatura(o, c.arm)
    return o


def cappuccio(c):
    bm = bmesh.new()
    n0 = c.B['neck_01'][0]
    r = bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=1.0)
    for v in r['verts']:
        v.co = Vector((v.co.x * 0.13, v.co.y * 0.06 + n0.y + 0.10, v.co.z * 0.09 + n0.z - 0.04))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < n0.y + 0.08], context='VERTS')
    o = mesh_nuova('v_felpa_cappuccio', bm)
    o.data.uv_layers.new(name='UVMap')
    scrivi_colori(c, o, lambda p, r_, s: S['maglia1'])
    pesi_da(o, c, lambda p: {'spine_03': 0.7, 'neck_01': 0.3})
    con_armatura(o, c.arm)
    return o


def pannello(c, nome, x0, x1, z0, z1, posto, avanti=0.012):
    """grembiule: una tela davanti al corpo, appoggiata con raggi verso il petto e le gambe"""
    bvh = BVHTree.FromObject(c.body, bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new(); nx, nz = 8, 14; righe = []
    for j in range(nz + 1):
        z = z1 + (z0 - z1) * j / nz; riga = []
        for i in range(nx + 1):
            x = x0 + (x1 - x0) * i / nx
            hit = bvh.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)))
            y = (hit[0].y if hit[0] else -0.1) - avanti
            riga.append(bm.verts.new((x, y, z)))
        righe.append(riga)
    # sotto la vita la tela scende dritta (non entra tra le gambe) e si stacca di più: la gonna non la buca
    for j in range(1, nz + 1):
        for i in range(nx + 1):
            v = righe[j][i]
            if v.co.z < c.z_vita: v.co.y = min(v.co.y, righe[j - 1][i].co.y) - 0.05 * liscio((c.z_vita - v.co.z) / 0.25) / nz * 3
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((righe[j][i], righe[j][i + 1], righe[j + 1][i + 1], righe[j + 1][i]))
    o = mesh_nuova(nome, bm)
    if sum(p.normal.y for p in o.data.polygons) > 0: o.data.flip_normals()  # verso il davanti (-Y)
    uv = o.data.uv_layers.new(name='UVMap')
    scrivi_colori(c, o, posto)
    pesi_da(o, c, lambda p: {'spine_03': 1.0} if p.z > c.z_petto else ({'spine_01': 1.0} if p.z > c.z_vita else pesi_bacino(c, p)))
    con_armatura(o, c.arm)
    return o


def vestiti(c):
    zc, zo, zv = c.z_collo, c.z_orlo, c.z_vita
    busto_su = lambda p, r, s: S['maglia1'] if r == 'busto' else S['maglia1']
    lento_giu = lambda base, extra: (lambda p, r, s: base + extra * liscio((c.z_petto - p.z) / (c.z_petto - zo)) if r == 'busto' else base)
    out = {}
    # sopra
    out['maglietta'] = (vestito(c, 'v_maglietta', dict(busto=(zo, zc), braccia=(0, 0.55)), lento_giu(0.014, 0.018),
                                lambda p, r, s: S['maglia1'], stampa=True), ['pelle_petto', 'pelle_pancia', 'pelle_spalle'])
    out['maglia_calcio'] = (vestito(c, 'v_maglia_calcio', dict(busto=(zo - 0.02, zc), braccia=(0, 0.6)), lento_giu(0.016, 0.02),
                                    lambda p, r, s: S['maglia2'] if (r != 'busto' or p.z > zc - 0.03) else S['maglia1'], stampa=True,
                                    ritocco=scollo_v(c)), ['pelle_pancia', 'pelle_spalle'])
    out['felpa'] = (vestito(c, 'v_felpa', dict(busto=(zo - 0.04, zc + 0.01), braccia=(0, 1.94)), lento_giu(0.02, 0.012),
                            lambda p, r, s: S['maglia2'] if (r != 'busto' and s > 1.86) or (r == 'busto' and p.z < zo) else S['maglia1'], stampa=True, liscia=8),
                    ['pelle_petto', 'pelle_pancia', 'pelle_spalle', 'pelle_braccia', 'pelle_avambracci'])
    out['camicia'] = (vestito(c, 'v_camicia', dict(busto=(zo - 0.02, zc + 0.012), braccia=(0, 1.93)), lento_giu(0.011, 0.01),
                              lambda p, r, s: S['maglia2'] if (r == 'busto' and abs(p.x) < 0.006 and p.y < 0) else S['maglia1'], stampa=True,
                              ritocco=scollo_v(c, 0.05, 0.05)), ['pelle_pancia', 'pelle_spalle', 'pelle_braccia', 'pelle_avambracci'])
    out['camicia_corta'] = (vestito(c, 'v_camicia_corta', dict(busto=(zo - 0.02, zc + 0.012), braccia=(0, 0.6)), lento_giu(0.012, 0.01),
                                    lambda p, r, s: S['maglia1'], stampa=True, ritocco=scollo_v(c, 0.05, 0.05)), ['pelle_pancia', 'pelle_spalle'])
    out['giacca'] = (vestito(c, 'v_giacca', dict(busto=(zo - 0.08, zc + 0.01), braccia=(0, 1.92)), lento_giu(0.026, 0.012),
                             lambda p, r, s: S['maglia1'], liscia=8, ritocco=scollo_v(c, 0.2, 0.09)),
                     ['pelle_pancia', 'pelle_spalle', 'pelle_braccia', 'pelle_avambracci'])
    # 0.13.1: anche l'attacco del braccio (regione() lo conta da spine_02, sul fianco del seno): la giromanica la taglia canotta()
    out['canotta'] = (vestito(c, 'v_canotta', dict(busto=(zo - 0.05, zc + 0.012), braccia=(0, 0.25)), lento_giu(0.018, 0.01),
                              lambda p, r, s: S['maglia1'], stampa=True, ritocco=canotta(c), b=0.5), ['pelle_pancia'])  # b = 0.5: niente contorno (dalla giromanica si vedeva il guscio nero del dietro)
    out['camice'] = (vestito(c, 'v_camice', dict(busto=(c.z_cav + 0.02, zc + 0.012), braccia=(0, 1.9)), lento_giu(0.02, 0.016),
                             lambda p, r, s: S['maglia1'], liscia=8, ritocco=scollo_v(c, 0.18, 0.08)),
                     ['pelle_pancia', 'pelle_spalle', 'pelle_braccia', 'pelle_avambracci'])
    out['camice_falde'] = (tubo(c, 'v_camice_falde', c.z_cav + 0.06, c.B['calf_l'][0].z + 0.04, 0.075, 0.12, lambda p, r, s: S['maglia1']), [])
    out['grembiule'] = (pannello(c, 'v_grembiule', -0.16, 0.16, c.B['calf_l'][0].z + 0.08, c.z_petto + 0.12, lambda p, r, s: S['maglia2'], 0.03), [])
    # divisa da guardia: camicia a maniche corte (colore 1) con spalline e distintivo (colore 2 e metallo)
    bm = bmesh.new()
    for lato in (1, -1):
        h = c.B['upperarm_l' if lato > 0 else 'upperarm_r'][0]
        scatola(bm, Vector((h.x - lato * 0.05, h.y, h.z + 0.07)), 0.09, 0.05, 0.008)
    spall = pezzo_rigido(c, 'v_divisa_spalline', bm, 'spine_03', lambda p, r, s: S['maglia2'])
    bm = bmesh.new()
    bvh = BVHTree.FromObject(c.body, bpy.context.evaluated_depsgraph_get())
    hit = bvh.ray_cast(Vector((0.09, -0.6, c.z_petto + 0.13)), Vector((0, 1, 0)))
    scatola(bm, Vector((0.09, hit[0].y - 0.03, c.z_petto + 0.13)), 0.045, 0.01, 0.05)
    distintivo = pezzo_rigido(c, 'v_divisa_distintivo', bm, 'spine_03', lambda p, r, s: S['metallo'])
    out['divisa_spalline'] = (spall, []); out['divisa_distintivo'] = (distintivo, [])
    # sotto
    gamba_larga = lambda base, extra, fine: (lambda p, r, s: base + extra * liscio(s / fine) if r != 'busto' else base)
    out['pantaloni'] = (vestito(c, 'v_pantaloni', dict(busto=(0, zv), gambe=(0, 1.96)), gamba_larga(0.011, 0.014, 1.96),
                                lambda p, r, s: S['pantaloni']),
                        ['pelle_bacino', 'pelle_cosce_su', 'pelle_cosce_giu', 'pelle_stinchi_su', 'pelle_stinchi_giu'])
    out['jeans'] = (vestito(c, 'v_jeans', dict(busto=(0, zv), gambe=(0, 1.97)), gamba_larga(0.009, 0.008, 1.97),
                            lambda p, r, s: S['cuciture'] if (r == 'busto' and p.z > zv - 0.03) else S['pantaloni']),
                    ['pelle_bacino', 'pelle_cosce_su', 'pelle_cosce_giu', 'pelle_stinchi_su', 'pelle_stinchi_giu'])
    out['cargo'] = (vestito(c, 'v_cargo', dict(busto=(0, zv), gambe=(0, 0.95)), gamba_larga(0.009, 0.035, 0.95),
                            lambda p, r, s: S['pantaloni'], liscia=6), ['pelle_bacino', 'pelle_cosce_su'])
    out['cargo_tasche'] = (tasche_cargo(c), [])
    def tuta_col(p, r, s):
        if r == 'busto': return S['pantaloni']
        cat = c.catena(r); co, no = c.piano(r, min(s, 1.9))
        fuori = (p.x - co.x) * (1 if r.endswith('l') else -1)
        return S['maglia2'] if fuori > 0.045 else S['pantaloni']
    out['tuta'] = (vestito(c, 'v_tuta', dict(busto=(0, zv), gambe=(0, 1.95)), gamba_larga(0.014, 0.012, 1.95), tuta_col, liscia=6),
                   ['pelle_bacino', 'pelle_cosce_su', 'pelle_cosce_giu', 'pelle_stinchi_su', 'pelle_stinchi_giu'])
    out['gonna'] = (tubo(c, 'v_gonna', zv, c.B['calf_l'][0].z + 0.08, 0.012, 0.11, lambda p, r, s: S['pantaloni']), [])
    out['mutande_gonna'] = (vestito(c, 'v_sotto_gonna', dict(busto=(0, zv), gambe=(0, 0.2)), lambda p, r, s: 0.008, lambda p, r, s: S['pantaloni']), ['pelle_bacino'])
    out['calzini_alti'] = (vestito(c, 'v_calzini_alti', dict(gambe=(1.3, 2.6)), lambda p, r, s: 0.006, lambda p, r, s: S['calzini'], liscia=2),
                           ['pelle_stinchi_giu'])
    out['calzini'] = (vestito(c, 'v_calzini', dict(gambe=(1.8, 2.6)), lambda p, r, s: 0.006, lambda p, r, s: S['calzini'], liscia=2), [])
    # scarpe: il fondo diventa una suola piatta
    def suola(bm):
        bm.normal_update()
        for v in bm.verts:
            if v.co.z < 0.015: v.co.z = -0.004
            if v.co.z < 0.03:  # G0.11: la suola sporge di qualche millimetro: dall'alto si vede il bordo chiaro
                h = Vector((v.normal.x, v.normal.y, 0))
                if h.length > 0.2: v.co += h.normalized() * 0.006 * liscio((0.03 - v.co.z) / 0.02)
    scarpa_col = lambda p, r, s: S['suola'] if p.z < 0.02 else S['scarpe']
    out['scarpe_ginnastica'] = (vestito(c, 'v_scarpe_ginnastica', dict(gambe=(1.9, 3.5)), lambda p, r, s: 0.014 + (0.004 if p.z < 0.04 else 0), scarpa_col,
                                        liscia=4, ritocco=suola), ['pelle_piedi'])
    out['scarponcini'] = (vestito(c, 'v_scarponcini', dict(gambe=(1.62, 3.5)), lambda p, r, s: 0.017, scarpa_col, liscia=4, ritocco=suola), ['pelle_piedi'])
    out['scarpe_eleganti'] = (vestito(c, 'v_scarpe_eleganti', dict(gambe=(1.93, 3.5)), lambda p, r, s: 0.008, lambda p, r, s: S['suola'] if p.z < 0.012 else S['scarpe'],
                                      liscia=6, ritocco=suola), ['pelle_piedi'])
    out['felpa_cappuccio'] = (cappuccio(c), [])
    return out


# ------------------------------------------------------------------ testa: cappelli, occhiali, dilatatori, pizzetto
def cuffia(c, nome, z_davanti, z_dietro, gonfia, posto, piatto=None):
    """cappelli dalla forma della testa: le facce della testa sopra una linea che scende verso la nuca"""
    o = copia(c.body, nome); senza_armatura(o)
    bm = bmesh.new(); bm.from_mesh(o.data)
    via = []
    for f in bm.faces:
        p = f.calc_center_median()
        t = liscio((p.y + 0.06) / 0.16)  # 0 davanti, 1 dietro
        if c.regione(p) != 'busto' or p.z < z_davanti + (z_dietro - z_davanti) * t: via.append(f)
    bmesh.ops.delete(bm, geom=via, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bordo = set(v for e in bm.edges if e.is_boundary for v in e.verts)
    for _ in range(6): bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v not in bordo], factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts: v.co += v.normal * gonfia
    if piatto:
        for v in bm.verts: v.co.z = min(v.co.z, piatto)
    bm.to_mesh(o.data); bm.free()
    scrivi_colori(c, o, posto)
    pesi_da(o, c, lambda p: {'Head': 1.0})
    con_armatura(o, c.arm)
    return o


def testa(c, occhi):
    h0 = c.B['Head'][0]
    # occhi: dalla mesh degli occhi
    ps = [occhi.matrix_world @ v.co for v in occhi.data.vertices]
    sx = [p for p in ps if p.x > 0]; dx = [p for p in ps if p.x < 0]
    occ = [sum(sx, Vector()) / len(sx), sum(dx, Vector()) / len(dx)]
    y_occhi = min(p.y for p in ps); z_occhi = occ[0].z
    # orecchie: i punti della testa più larghi all'altezza degli occhi; il lobo è il loro punto più basso
    bv = [c.body.matrix_world @ v.co for v in c.body.data.vertices]
    testa_v = [p for p in bv if p.z > c.z_collo + 0.03]
    lobi = []
    for lato in (1, -1):
        lv = [p for p in testa_v if p.x * lato > 0.068 and abs(p.z - (z_occhi - 0.03)) < 0.05]
        if not lv: lv = [max(testa_v, key=lambda p: p.x * lato)]
        lob = min(lv, key=lambda p: p.z)
        lobi.append(lob)
    out = {}
    zt = max(p.z for p in testa_v)
    out['cappello_lana'] = (cuffia(c, 'a_cappello_lana', z_occhi + 0.035, z_occhi - 0.01, 0.018, lambda p, r, s: S['cappello']), [])
    out['cappello_visiera'] = (cuffia(c, 'a_cappello_visiera', z_occhi + 0.04, z_occhi + 0.0, 0.016, lambda p, r, s: S['cappello']), [])
    out['coppola'] = (cuffia(c, 'a_coppola', z_occhi + 0.045, z_occhi + 0.01, 0.02, lambda p, r, s: S['cappello'], piatto=zt + 0.012), [])
    # visiere: mezzi dischi in avanti
    for nome, lungo, z, inc in (('a_cappello_visiera_v', 0.075, z_occhi + 0.042, 0.10), ('a_coppola_v', 0.045, z_occhi + 0.047, 0.04)):
        bm = bmesh.new(); n = 10; centro = Vector((0, y_occhi + 0.035, z)); vs = [bm.verts.new(centro)]
        for i in range(n + 1):
            a = math.pi * i / n
            vs.append(bm.verts.new(centro + Vector((math.cos(a) * 0.085, -math.sin(a) * (lungo + 0.03), -math.sin(a) * inc * lungo))))
        for i in range(1, n + 1): bm.faces.new((vs[0], vs[i], vs[i + 1]))
        o = pezzo_rigido(c, nome, bm, 'Head', lambda p, r, s: S['cappello'])
        out[nome[2:]] = (o, [])
    # occhiali: montatura fatta di bastoncini, lenti per quelli da sole e a goccia
    def montatura(nome, w, h, forma, lente):
        bm = bmesh.new(); lenti = bmesh.new()
        y = y_occhi - 0.018
        for oc in occ:
            pts = []
            for i in range(20):
                a = 2 * math.pi * i / 20
                if forma == 'goccia':
                    x = math.cos(a) * w / 2; z = math.sin(a) * h / 2
                    if z < 0: z *= 1.25; x *= 1 - 0.25 * (-z / h) * (1 if (x * (1 if oc.x > 0 else -1)) > 0 else 0)
                else:
                    ca, sa = math.cos(a), math.sin(a)
                    x = math.copysign(abs(ca) ** 0.45, ca) * w / 2; z = math.copysign(abs(sa) ** 0.45, sa) * h / 2
                pts.append(Vector((oc.x + x, y, oc.z + z + 0.004)))
            for i in range(20):
                a, b = pts[i], pts[(i + 1) % 20]; m = (a + b) / 2; d = b - a
                r = bmesh.ops.create_cube(bm, size=1.0)
                ang = math.atan2(d.z, d.x)
                for v in r['verts']:
                    lx, ly, lz = v.co.x * (d.length + 0.004), v.co.y * 0.006, v.co.z * 0.006
                    v.co = m + Vector((lx * math.cos(ang) - lz * math.sin(ang), ly, lx * math.sin(ang) + lz * math.cos(ang)))
            if lente:
                cv = lenti.verts.new(Vector((oc.x, y + 0.002, oc.z + 0.004)))
                ring = [lenti.verts.new(p + Vector((0, 0.002, 0))) for p in pts]
                for i in range(20): lenti.faces.new((cv, ring[i], ring[(i + 1) % 20]))
        # ponte e stanghette fino alle orecchie
        scatola(bm, Vector((0, y, occ[0].z + 0.012)), abs(occ[0].x - occ[1].x) - w + 0.004, 0.006, 0.006)
        for k, oc in enumerate(occ):
            lato = 1 if oc.x > 0 else -1; xe = oc.x + lato * w / 2; lob = lobi[k]
            ye = lob.y + 0.01; xs = lato * (abs(lob.x) + 0.004)
            mid = Vector(((xe + xs) / 2, (y + ye) / 2, oc.z + 0.006))
            r = bmesh.ops.create_cube(bm, size=1.0); L = Vector((xs - xe, ye - y, 0)).length; ang = math.atan2(ye - y, xs - xe)
            for v in r['verts']:
                lx, ly, lz = v.co.x * L, v.co.y * 0.006, v.co.z * 0.007
                v.co = mid + Vector((lx * math.cos(ang) - ly * math.sin(ang), lx * math.sin(ang) + ly * math.cos(ang), lz))
        o = pezzo_rigido(c, nome, bm, 'Head', lambda p, r, s: S['accessori'])
        res = [(o, [])]
        if lente:
            ol = pezzo_rigido(c, nome + '_lenti', lenti, 'Head', lambda p, r, s: S['lenti'])
            res.append((ol, []))
        return res
    for nome, w, h, forma, lente in (('occhiali_vista', 0.056, 0.042, 'rett', False), ('occhiali_sole', 0.056, 0.04, 'rett', True),
                                     ('occhiali_goccia', 0.058, 0.048, 'goccia', True)):
        for k, (o, n) in enumerate(montatura('a_' + nome, w, h, forma, lente)):
            out[nome + ('' if k == 0 else '_lenti')] = (o, n)
    # dilatatori: anelli neri nei lobi
    bm = bmesh.new()
    for lob in lobi:
        lato = 1 if lob.x > 0 else -1
        r = bmesh.ops.create_circle(bm, segments=12, radius=0.0085)
        anello = r['verts']
        for v in anello: v.co = Vector((lob.x + lato * 0.001, lob.y + v.co.x, lob.z + 0.004 + v.co.y))
        ex = bmesh.ops.extrude_edge_only(bm, edges=[e for e in bm.edges if e.verts[0] in anello and e.verts[1] in anello])
        for v in [g for g in ex['geom'] if isinstance(g, bmesh.types.BMVert)]: v.co.x += lato * 0.006
    out['dilatatori'] = (pezzo_rigido(c, 'a_dilatatori', bm, 'Head', lambda p, r, s: S['accessori']), [])
    return out


def capelli(c, nome, cartella, file):
    nuovi = importa(CAPDIR + cartella + '/' + file + '.gltf')
    arm2 = [o for o in nuovi if o.type == 'ARMATURE'][0]
    mesh = [o for o in nuovi if o.type == 'MESH']
    delta = c.B['Head'][0] - (arm2.matrix_world @ arm2.data.bones['Head'].head_local)
    outs = []
    for k, m in enumerate(mesh):
        m.parent = None
        m.matrix_world = m.matrix_world.copy()
        for v in m.data.vertices: v.co = m.matrix_world.inverted() @ ((m.matrix_world @ v.co) + delta)
        m.name = 'c_' + nome + ('' if k == 0 else '_%d' % k); m.data.name = m.name
        scrivi_colori(c, m, lambda p, r, s: S['capelli'], b=0.25 if cartella == 'Male' else 0.75)
        con_armatura(m, c.arm)
        m.matrix_parent_inverse = c.arm.matrix_world.inverted()
        outs.append(m)
    bpy.data.objects.remove(arm2, do_unlink=True)
    return outs


def pizzetto(c, barba):
    o = copia(barba, 'c_pizzetto'); senza_armatura(o)
    bm = bmesh.new(); bm.from_mesh(o.data)
    mw = o.matrix_world
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs((mw @ f.calc_center_median()).x) > 0.03], context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(o.data); bm.free()
    con_armatura(o, c.arm)
    return o


# ------------------------------------------------------------------ pelle a pezzi
PELLE = {  # pezzo: zona
    'pelle_testa': lambda c: dict(busto=(c.z_collo, 9)),
    'pelle_petto': lambda c: dict(busto=(c.z_petto, c.z_collo)),
    'pelle_pancia': lambda c: dict(busto=(c.z_vita, c.z_petto)),
    'pelle_bacino': lambda c: dict(busto=(0, c.z_vita)),
    'pelle_spalle': lambda c: dict(braccia=(0, 0.5)),
    'pelle_braccia': lambda c: dict(braccia=(0.5, 1.0)),
    'pelle_avambracci': lambda c: dict(braccia=(1.0, 2.0)),
    'pelle_mani': lambda c: dict(braccia=(2.0, 9)),
    'pelle_cosce_su': lambda c: dict(gambe=(0, 0.5)),
    'pelle_cosce_giu': lambda c: dict(gambe=(0.5, 1.0)),
    'pelle_stinchi_su': lambda c: dict(gambe=(1.0, 1.4)),
    'pelle_stinchi_giu': lambda c: dict(gambe=(1.4, 2.0)),
    'pelle_piedi': lambda c: dict(gambe=(2.0, 9)),
}


NON_COPRONO = {'v_camice_falde', 'v_grembiule', 'v_divisa_spalline', 'v_divisa_distintivo', 'v_cargo_tasche', 'v_felpa_cappuccio'}  # la gonna sì (G0.11)


def coperto(bvh, co, n, lim=0.06):
    """un punto della pelle è sotto il vestito se il vestito gli sta sopra (raggio verso fuori, partendo appena dentro: il
    vestito può passare proprio sulla pelle) o se lo buca da dentro (raggio verso dentro): lì la pelle uscirebbe, si nasconde"""
    if bvh.ray_cast(co - n * 0.004, n, lim + 0.004)[0] is not None: return True
    return bvh.ray_cast(co - n * 0.0005, -n, 0.04)[0] is not None


def pelle(c, coprenti):
    """G0.11: ogni zona di pelle è divisa ancora secondo i vestiti che la coprono davvero (raggi dal corpo ai vestiti, nella
    posa di riposo). Un triangolo si nasconde con un vestito solo se i suoi tre vertici sono coperti: niente buchi agli orli
    e niente pelle che esce dalle spalle o dagli scolli. Ritorna i pezzi e, per ogni vestito, i pezzi che nasconde"""
    me = c.body.data
    # normali uguali ai due lati dei tagli: niente cuciture di luce tra un pezzo e l'altro
    me.normals_split_custom_set_from_vertices([v.normal.copy() for v in me.vertices])
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = {o.name: BVHTree.FromObject(o, dg) for o in coprenti}
    out = {}; nasc = {o.name: [] for o in coprenti}
    for nome, zona in PELLE.items():
        o = copia(c.body, nome, normali=True); senza_armatura(o)
        bm = bmesh.new(); bm.from_mesh(o.data)
        ritaglia(c, bm, zona(c))
        bm.normal_update()
        # sulle braccia raggi corti (non devono arrivare al busto), altrove più lunghi (i pantaloni passano sopra le pieghe)
        cop = {v: frozenset(k for k, t in bvh.items() if coperto(t, v.co, v.normal, 0.06 if c.regione(v.co).startswith('braccio') else 0.1)) for v in bm.verts}
        bm.faces.index_update()
        firma = [frozenset.intersection(*[cop[v] for v in f.verts]) for f in bm.faces]  # per indice della faccia (resta uguale nella copia)
        gruppi = sorted(set(firma), key=lambda g: (len(g), sorted(g)))
        bm.to_mesh(o.data); bm.free()
        for k, g in enumerate(gruppi):
            n = nome if k == 0 and not g else '%s_%d' % (nome, k)
            q = copia(o, n, normali=True) if len(gruppi) > 1 else o
            if len(gruppi) > 1:
                bq = bmesh.new(); bq.from_mesh(q.data)
                bq.faces.index_update()
                fs = [f for f in bq.faces if firma[f.index] != g]
                bmesh.ops.delete(bq, geom=fs, context='FACES')
                bmesh.ops.delete(bq, geom=[v for v in bq.verts if not v.link_faces], context='VERTS')
                bq.to_mesh(q.data); bq.free()
            scrivi_colori(c, q, lambda p, r, s: S['pelle'])
            con_armatura(q, c.arm)
            out[n] = q
            for v in g: nasc[v].append(n)
        if len(gruppi) > 1: bpy.data.objects.remove(o, do_unlink=True)
    return out, nasc


UV_VESTITI = ['v_maglietta', 'v_maglia_calcio', 'v_felpa', 'v_cargo']


def triangoli_uv(c, objs, nome_file):
    """per tools/texture_personaggi.py: ogni triangolo con pezzo, UV, posizione, normale, zona e coordinata lungo l'osso
    (in scaricati/, fuori da git: si rifà con questo script)"""
    out = []
    for o in objs:
        me = o.data; me.calc_loop_triangles(); uv = me.uv_layers[0].data; mw = o.matrix_world
        for t in me.loop_triangles:
            ps = [mw @ me.vertices[me.loops[li].vertex_index].co for li in t.loops]
            p = sum(ps, Vector()) / 3; reg = c.regione(p)
            out.append([o.name, [round(x, 5) for li in t.loops for x in uv[li].uv], [round(x, 4) for q in ps for x in q],
                        [round(x, 3) for x in (mw.to_3x3() @ t.normal).normalized()], reg, round(c.coord(p, c.catena(reg)) if reg != 'busto' else 0.0, 3)])
    mis = {'z_orlo': c.z_orlo, 'z_collo': c.z_collo, 'z_vita': c.z_vita, 'z_cav': c.z_cav}
    json.dump({'misure': mis, 'triangoli': out}, open(R + 'scaricati/uv_%s.json' % nome_file, 'w'))


def triangoli(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)


def genera(sesso, nome_file):
    reset()
    nuovi = importa(CORPO % sesso)
    arm = [o for o in nuovi if o.type == 'ARMATURE'][0]
    body = [o for o in nuovi if o.type == 'MESH' and 'Regular' in o.name][0]
    occhi = [o for o in nuovi if o.name.startswith('Eyes')][0]
    sopr = [o for o in nuovi if o.name.startswith('Eyebrows')][0]
    for o in nuovi:
        if o.type == 'MESH' and o not in (body, occhi, sopr): bpy.data.objects.remove(o, do_unlink=True)
    arm.name = 'Armatura'
    while len(body.data.uv_layers) > 1: body.data.uv_layers.remove(body.data.uv_layers[1])  # il secondo set è vuoto
    c = Corpo(arm, body)
    info = {'nasconde': {}, 'triangoli': {}, 'misure': {'altezza': max((body.matrix_world @ v.co).z for v in body.data.vertices)}}
    for k, (o, nasc) in {**vestiti(c), **testa(c, occhi)}.items():
        info['nasconde'][o.name] = nasc
    barba = None
    for nome, (cart, f) in CAPELLI.items():
        for m in capelli(c, nome, cart, f):
            if nome == 'barba_corta' and barba is None: barba = m
    if barba: pizzetto(c, barba)
    pz, nasc = pelle(c, [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('v_') and o.name not in NON_COPRONO])
    info['nasconde'].update(nasc)
    info['pelle'] = sorted(pz)
    triangoli_uv(c, [o for o in bpy.data.objects if o.name.startswith('pelle_') or o.name in UV_VESTITI], nome_file)
    occhi.name = 'occhi'; sopr.name = 'c_sopracciglia'
    scrivi_colori(c, sopr, lambda p, r, s: S['capelli'], b=0.25 if sesso == 'Male' else 0.75)
    scrivi_colori(c, occhi, lambda p, r, s: S['occhi'])
    bpy.data.objects.remove(body, do_unlink=True)
    for o in bpy.data.objects:
        if o.type == 'MESH': info['triangoli'][o.name] = triangoli(o)
    for o in bpy.data.objects:
        o.select_set(True)
        if o.type == 'MESH': o.data.materials.clear()  # con un materiale l'esportatore salta il colore dei vertici
    bpy.ops.export_scene.gltf(filepath=OUT + nome_file + '.glb', export_format='GLB', export_animations=False, export_vertex_color='ACTIVE',
                              export_all_vertex_colors=False, export_skins=True, export_yup=True, export_def_bones=False,
                              export_materials='NONE', export_apply=False, export_normals=True)
    return info


def animazioni():
    reset()
    importa(UAL1); importa(UAL2)
    arms = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    keep = arms[0]; keep.name = 'Armatura'
    for o in list(bpy.data.objects):
        if o != keep: bpy.data.objects.remove(o, do_unlink=True)
    for a in list(bpy.data.actions):
        base = a.name.split('|')[-1].split('.')[0]
        if base in ANIM and ANIM[base] not in [x.name for x in bpy.data.actions]: a.name = ANIM[base]; a.use_fake_user = True
        else: bpy.data.actions.remove(a)
    keep.animation_data_create()
    for tr in list(keep.animation_data.nla_tracks): keep.animation_data.nla_tracks.remove(tr)
    keep.animation_data.action = None
    # ogni azione in una traccia NLA, così l'esportatore le scrive tutte
    for a in bpy.data.actions:
        tr = keep.animation_data.nla_tracks.new(); tr.name = a.name; tr.strips.new(a.name, 0, a)
    # una mesh minima: senza mesh l'esportatore salta lo scheletro
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=0.01)
    o = mesh_nuova('vuoto', bm); o.parent = keep
    vg = o.vertex_groups.new(name='pelvis'); vg.add([v.index for v in o.data.vertices], 1.0, 'REPLACE')
    m = o.modifiers.new('Armature', 'ARMATURE'); m.object = keep
    bpy.ops.export_scene.gltf(filepath=OUT + 'animazioni.glb', export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS',
                              export_skins=True, export_yup=True, export_force_sampling=True, export_optimize_animation_size=True,
                              export_materials='NONE', export_apply=False)
    return sorted(a.name for a in bpy.data.actions)


os.makedirs(OUT, exist_ok=True)
if '--solo-animazioni' in sys.argv:  # 0.13.4: i corpi non si rifanno
    tutto = json.load(open(OUT + 'pezzi.json')); tutto['animazioni'] = animazioni()
else: tutto = {'uomo': genera('Male', 'uomo'), 'donna': genera('Female', 'donna'), 'animazioni': animazioni()}
json.dump(tutto, open(OUT + 'pezzi.json', 'w'), indent=1, ensure_ascii=False)
for k in ('uomo', 'donna'):
    t = tutto[k]['triangoli']
    print(k, 'pezzi', len(t), 'pelle', sum(v for n, v in t.items() if n.startswith('pelle')), 'triangoli; altezza %.2f m' % tutto[k]['misure']['altezza'])
print('animazioni', tutto['animazioni'])
