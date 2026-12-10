# Alleggerisce un modello 3D per il telefono (città 3D, G0.8). Gira dentro Blender in modalità automatica:
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -P tools/alleggerisci_modelli.py -- <ingresso> <uscita.glb> [opzioni]
# ingresso: .glb .gltf .fbx .obj (kit comprati, modelli generati, Mixamo)
# opzioni:
#   --triangoli N   tetto di triangoli (default 3000; un albero 800–1500, una Panda 2000–4000, un personaggio 5000–8000)
#   --texture N     lato massimo delle texture in pixel (default 1024; 512 per gli oggetti piccoli)
#   --altezza M     scala il modello a questa altezza in metri (se il kit non è in metri o è fuori misura)
#   --lunghezza M   oppure a questa lunghezza (asse più lungo in pianta), per le auto
#   --ruota GRADI   gira intorno all'asse verticale (le auto devono avere il muso verso +X)
#   --jpeg          texture in JPEG (più leggere; niente trasparenza)
# Cosa fa: unisce le mesh, applica le trasformazioni, riduce i poligoni (Decimate), mette il pivot al centro della base
# (il modello appoggia a terra nel punto 0,0,0), porta la scala in metri, rimpicciolisce le texture, esporta glTF binario.
# I personaggi con scheletro (Mixamo) non si uniscono: si riducono le mesh una per una e le animazioni restano.
# Poi: il file in assets/modelli/ e il nome in data/modelli3d.json (vedi assets/modelli/LEGGIMI.md).
import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if len(argv) < 2:
    print(__doc__ if __doc__ else 'uso: blender -b -P tools/alleggerisci_modelli.py -- ingresso uscita.glb [opzioni]'); sys.exit(1)
ING, USC = argv[0], argv[1]
def opt(nome, dflt=None, tipo=float):
    return tipo(argv[argv.index(nome) + 1]) if nome in argv else dflt
TRI = opt('--triangoli', 3000, int); TEX = opt('--texture', 1024, int)
ALT = opt('--altezza'); LUN = opt('--lunghezza'); RUOTA = opt('--ruota', 0.0)
JPEG = '--jpeg' in argv

bpy.ops.wm.read_factory_settings(use_empty=True)
est = os.path.splitext(ING)[1].lower()
if est in ('.glb', '.gltf'): bpy.ops.import_scene.gltf(filepath=ING)
elif est == '.fbx': bpy.ops.import_scene.fbx(filepath=ING)
elif est == '.obj': bpy.ops.wm.obj_import(filepath=ING)
else: print('formato non previsto:', est); sys.exit(1)

def triangoli(objs):
    n = 0
    for o in objs:
        o.data.calc_loop_triangles(); n += len(o.data.loop_triangles)
    return n

mesh = [o for o in bpy.data.objects if o.type == 'MESH']
scheletro = [o for o in bpy.data.objects if o.type == 'ARMATURE']
for o in list(bpy.data.objects):  # luci, camere e vuoti dei kit non servono
    if o.type in ('LIGHT', 'CAMERA'): bpy.data.objects.remove(o)
prima = triangoli(mesh)

bpy.ops.object.select_all(action='DESELECT')
if not scheletro:
    # trasformazioni applicate e tutto in una mesh: una draw call nel gioco
    for o in mesh: o.select_set(True)
    bpy.context.view_layer.objects.active = mesh[0]
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(mesh) > 1: bpy.ops.object.join()
    mesh = [bpy.context.view_layer.objects.active]
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY': bpy.data.objects.remove(o)

# riduzione dei poligoni: un solo rapporto per tutte le mesh, così le parti restano proporzionate
if prima > TRI:
    r = max(0.02, TRI / prima)
    for o in mesh:
        m = o.modifiers.new('alleggerisci', 'DECIMATE'); m.decimate_type = 'COLLAPSE'; m.ratio = r; m.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = o; o.select_set(True)
        bpy.ops.object.modifier_apply(modifier=m.name)
dopo = triangoli(mesh)

# misura in metri, pivot al centro della base (Blender: Z in alto; l'esportazione glTF lo porta a Y in alto come Godot)
radici = scheletro if scheletro else mesh
def scatola():
    pts = [o.matrix_world @ Vector(c) for o in mesh for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi
lo, hi = scatola()
s = 1.0
if ALT: s = ALT / max(1e-6, hi.z - lo.z)
elif LUN: s = LUN / max(1e-6, max(hi.x - lo.x, hi.y - lo.y))
cen = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
M = Matrix.Rotation(math.radians(RUOTA), 4, 'Z') @ Matrix.Scale(s, 4) @ Matrix.Translation(-cen)
for o in radici:
    if o.parent is None: o.matrix_world = M @ o.matrix_world
bpy.ops.object.select_all(action='DESELECT')
for o in radici: o.select_set(True)
bpy.context.view_layer.objects.active = radici[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
lo, hi = scatola()

# texture più piccole
for im in bpy.data.images:
    if im.size[0] == 0: continue
    lato = max(im.size[0], im.size[1])
    if lato > TEX:
        k = TEX / lato; im.scale(max(1, int(im.size[0] * k)), max(1, int(im.size[1] * k)))

kw = dict(filepath=USC, export_format='GLB', export_apply=True, export_yup=True)
if JPEG: kw['export_image_format'] = 'JPEG'
bpy.ops.export_scene.gltf(**kw)
print('ALLEGGERITO: %s -> %s · triangoli %d -> %d · misura %.2f × %.2f × %.2f m (X × Y × altezza) · %.0f KB' % (
    os.path.basename(ING), os.path.basename(USC), prima, dopo, hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, os.path.getsize(USC) / 1024))
