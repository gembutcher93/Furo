# G0.12: i pezzi del catalogo G0.10 (data/catalogo_pezzi.json) che l'editor può posare, copiati in assets/pezzi/<kit>/.
# Solo quelli buoni (niente "stona" né "stile vecchio"). Ogni glTF tiene solo la texture del colore, ridotta a 256 px e condivisa
# nel kit (assets/pezzi/<kit>/tex/): via normal map, rugosità e ORM (sul telefono costano e dall'alto non si vedono).
# Le miniature (96 px) vanno in assets/pezzi/miniature/<kit>/. Gira da sola: python tools/pezzi_editor.py
import json, os, shutil
from PIL import Image

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(RADICE)
LATO = 256
cat = json.load(open('data/catalogo_pezzi.json', encoding='utf8'))['pezzi']
ok = [p for p in cat if not p['stona'] and not p['stile_vecchio'] and p['triangoli'] <= 4000]  # oltre: troppo pesanti per il telefono
shutil.rmtree('assets/pezzi', ignore_errors=True)
fatte = {}
for p in ok:
    src = p['file']; sdir = os.path.dirname(src)
    ddir = os.path.join('assets', 'pezzi', p['kit']); os.makedirs(os.path.join(ddir, 'tex'), exist_ok=True)
    g = json.load(open(src, encoding='utf8'))
    for m in g.get('materials', []):
        pbr = m.get('pbrMetallicRoughness', {})
        pbr.pop('metallicRoughnessTexture', None); m.pop('normalTexture', None); m.pop('occlusionTexture', None); m.pop('emissiveTexture', None)
        pbr['metallicFactor'] = 0.0; pbr['roughnessFactor'] = 0.9
    # texture ancora usate, rinumerate
    usate = sorted({m['pbrMetallicRoughness']['baseColorTexture']['index'] for m in g.get('materials', []) if 'baseColorTexture' in m.get('pbrMetallicRoughness', {})})
    nuove_t, nuove_i, mappa_t, mappa_i = [], [], {}, {}
    for ti in usate:
        t = g['textures'][ti]; ii = t['source']
        if ii not in mappa_i:
            uri = g['images'][ii]['uri']; nome = os.path.splitext(os.path.basename(uri))[0] + '.png'
            dst = os.path.join(ddir, 'tex', nome)
            if dst not in fatte:
                im = Image.open(os.path.join(sdir, uri)); im.thumbnail((LATO, LATO), Image.LANCZOS); im.save(dst, optimize=True); fatte[dst] = 1
            mappa_i[ii] = len(nuove_i); nuove_i.append({'uri': 'tex/' + nome, 'mimeType': 'image/png'})
        mappa_t[ti] = len(nuove_t); nt = dict(t); nt['source'] = mappa_i[ii]; nuove_t.append(nt)
    for m in g.get('materials', []):
        b = m.get('pbrMetallicRoughness', {}).get('baseColorTexture')
        if b: b['index'] = mappa_t[b['index']]
    g['textures'] = nuove_t; g['images'] = nuove_i
    if not nuove_t: g.pop('textures'); g.pop('images'); g.pop('samplers', None)
    for b in g.get('buffers', []):
        nb = p['nome'] + '.bin'; shutil.copyfile(os.path.join(sdir, b['uri']), os.path.join(ddir, nb)); b['uri'] = nb
    json.dump(g, open(os.path.join(ddir, p['nome'] + '.gltf'), 'w', encoding='utf8'))
    md = os.path.join('assets', 'pezzi', 'miniature', p['kit']); os.makedirs(md, exist_ok=True)
    if os.path.exists(p['miniatura']): shutil.copyfile(p['miniatura'], os.path.join(md, p['nome'] + '.png'))
tot = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk('assets/pezzi') for f in fs)
print(len(ok), 'pezzi,', len(fatte), 'texture, %.1f MB' % (tot / 1e6))
