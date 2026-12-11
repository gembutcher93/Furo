# Catalogo dei pezzi dei kit (G0.10 parte 6). Gira dentro Blender in modalità automatica:
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -P tools/catalogo_pezzi.py
# Per ogni modello dei kit in scaricati/estratti/ fa una miniatura 160×160 (docs/catalogo/miniature/<kit>/<nome>.png)
# e scrive scaricati/catalogo_grezzo.json (kit, nome, file, triangoli, misure in m). Le tavole e data/catalogo_pezzi.json
# le fa tools/catalogo_tavole.py.
import bpy, os, sys, json, glob, math
from mathutils import Vector

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
E = os.path.join(RADICE, 'scaricati', 'estratti')
KIT = [  # nome, cartella, estensione, stile vecchio
    ('natura', 'Stylized Nature MegaKit/glTF', 'gltf', False),
    ('citta', 'Downtown City MegaKit/Exports/glTF (Godot)', 'gltf', False),
    ('borgo', 'Medieval Village MegaKit/Medieval Village MegaKit[Standard]/glTF', 'gltf', False),
    ('mobili', 'drive-download-20261211T110632Z-1-001', 'fbx', True),
    ('oggetti', 'drive-download-20261211T110558Z-1-001', 'fbx', True),
]
OUT = os.path.join(RADICE, 'docs', 'catalogo', 'miniature')
solo = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []

def pulisci():
    for o in list(bpy.data.objects):
        if o.name != 'cam': bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures, bpy.data.actions):
        for b in list(coll):
            if b.users == 0: coll.remove(b)

def scena():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
    sc.display.shading.show_cavity = True; sc.display.shading.show_shadows = False
    sc.render.resolution_x = sc.render.resolution_y = 160; sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'
    return sc, cam

sc, cam = scena()
righe = []
for kit, cart, est, vecchio in KIT:
    if solo and kit not in solo: continue
    os.makedirs(os.path.join(OUT, kit), exist_ok=True)
    files = sorted(glob.glob(os.path.join(glob.escape(os.path.join(E, cart)), '**', '*.' + est), recursive=True))
    visti = set()
    for f in files:
        nome = os.path.splitext(os.path.basename(f))[0]
        if nome in visti or nome.startswith('Decal_'): continue
        visti.add(nome)
        pulisci()
        try:
            if est == 'gltf': bpy.ops.import_scene.gltf(filepath=f)
            else: bpy.ops.import_scene.fbx(filepath=f)
        except Exception as e:
            print('SALTO', nome, e); continue
        mesh = [o for o in bpy.data.objects if o.type == 'MESH']
        if not mesh: continue
        bpy.context.view_layer.update()
        lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3); tri = 0
        dg = bpy.context.evaluated_depsgraph_get()
        for o in mesh:
            for c in o.bound_box:
                w = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
            m = o.evaluated_get(dg).data; m.calc_loop_triangles(); tri += len(m.loop_triangles)
        cen = (lo + hi) / 2; dim = hi - lo; r = max(dim.length / 2, 0.01)
        d = Vector((1.0, -1.25, 0.9)).normalized()
        cam.location = cen + d * r * 4; cam.data.clip_end = r * 10
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        cam.data.ortho_scale = r * 2.1
        sc.render.filepath = os.path.join(OUT, kit, nome + '.png')
        bpy.ops.render.render(write_still=True)
        # Blender è Z in alto: misure come larghezza (x), profondità (y), altezza (z)
        righe.append({'kit': kit, 'nome': nome, 'file': os.path.relpath(f, RADICE).replace('\\', '/'), 'triangoli': tri,
                      'misure': [round(dim.x, 2), round(dim.y, 2), round(dim.z, 2)], 'stile_vecchio': vecchio})
    print('KIT', kit, len(visti))

p = os.path.join(RADICE, 'scaricati', 'catalogo_grezzo.json')
vecchi = json.load(open(p, encoding='utf8')) if solo and os.path.exists(p) else []
vecchi = [r for r in vecchi if r['kit'] not in solo] + righe
json.dump(vecchi, open(p, 'w', encoding='utf8'), ensure_ascii=False, indent=0)
print('CATALOGO', len(vecchi))
