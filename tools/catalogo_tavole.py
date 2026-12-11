# Catalogo dei pezzi (G0.10 parte 6): dopo tools/catalogo_pezzi.py (Blender), con Python normale:
#   python tools/catalogo_tavole.py
# Legge scaricati/catalogo_grezzo.json e le miniature, scrive data/catalogo_pezzi.json, le tavole docs/catalogo/<kit>.png
# e docs/catalogo/confronto-stile-vecchio.png. Le miniature si riducono a 96 px con tavolozza (leggere per git).
import json, os, re
from PIL import Image, ImageDraw, ImageFont

R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
D = os.path.join(R, 'docs', 'catalogo')
MIN = os.path.join(D, 'miniature')
grezzo = json.load(open(os.path.join(R, 'scaricati', 'catalogo_grezzo.json'), encoding='utf8'))
modelli = json.load(open(os.path.join(R, 'data', 'modelli3d.json'), encoding='utf8'))

KIT = {'natura': 'Stylized Nature MegaKit', 'citta': 'Downtown City MegaKit', 'borgo': 'Medieval Village MegaKit',
       'mobili': 'Mobili da interni (stile vecchio)', 'oggetti': 'Oggetti (stile vecchio)'}
# pezzi che stonano con Ozieri o con il gioco: (kit, espressione sul nome, motivo)
STONA = [
    ('natura', r'^Pine_', 'abeti: a Ozieri no (lo dice il prompt)'),
    ('citta', r'^(Street|Sidewalk)_', 'strade e marciapiedi americani: il suolo è il 2D del gioco'),
    ('citta', r'^(Brick|Building|Cornice_Brick|Metal|Roof_Slate)', 'palazzi in mattoni rossi o metallo, tetti di ardesia: a Ozieri intonaco e coppi'),
    ('citta', r'^(Stairs_Rails|Prop_Drain|Prop_ManholeCover)', 'dettaglio americano'),
    ('borgo', r'(Wood|Log|WoodGrid|Wooden)', 'legno e graticcio: case nordiche, non sarde'),
    ('borgo', r'^(Roof_Tower|Roof_Dormer|Window_Roof|Prop_Wagon|Prop_Vine)', 'nordico o medievale'),
    ('oggetti', r'(Pistol|Revolver|Shotgun|FlareGun|BearTrap|Knife|Axe)', 'armi e trappole: non nel gioco'),
    ('mobili', r'^(Light_Ceiling|Light_Chandelier|Curtains)', 'senza soffitto non servono'),
]
USO = {}
for k, v in modelli.items():
    if isinstance(v, dict) and v.get('file') and v.get('kit'):
        m = re.search(r': (\w+),', v['kit'])
        if m: USO[m.group(1)] = k

def stona(r):
    for kit, rx, perche in STONA:
        if r['kit'] == kit and re.search(rx, r['nome']): return perche
    return ''

righe = []
for r in grezzo:
    s = stona(r)
    righe.append({'kit': r['kit'], 'nome': r['nome'], 'file': r['file'], 'triangoli': r['triangoli'], 'misure': r['misure'],
                  'stile_vecchio': r['stile_vecchio'], 'stona': s,
                  'uso': ('nel gioco: ' + USO[r['nome']]) if r['nome'] in USO else ('riserva' if r['stile_vecchio'] or s == '' else 'no'),
                  'miniatura': 'docs/catalogo/miniature/%s/%s.png' % (r['kit'], r['nome'])})
righe.sort(key=lambda r: (list(KIT).index(r['kit']), r['nome']))
json.dump({'_leggimi': "Catalogo dei pezzi dei kit di Quaternius (G0.10 parte 6), fatto da tools/catalogo_pezzi.py (Blender) e tools/catalogo_tavole.py. "
           "'file' è dentro scaricati/ (fuori da git). 'stile_vecchio': pacchetti a facce piatte, solo riserva. 'stona': perché non va a Ozieri. "
           "'uso': nel gioco (con il nome in data/modelli3d.json), riserva o no. Misure in m (larghezza, profondità, altezza).",
           'pezzi': righe}, open(os.path.join(R, 'data', 'catalogo_pezzi.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)

def font(n):
    for f in ('C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/arial.ttf'):
        if os.path.exists(f): return ImageFont.truetype(f, n)
    return ImageFont.load_default()
F = font(11); FT = font(26); FB = font(13)

def mini(r, lato=96):
    p = os.path.join(R, r['miniatura'])
    im = Image.open(p).convert('RGBA')
    if im.size[0] != lato:  # la prima volta: si riduce e si salva con tavolozza
        im = im.resize((lato, lato), Image.LANCZOS)
        im.quantize(128, method=Image.Quantize.FASTOCTREE).save(p, optimize=True)
        im = Image.open(p).convert('RGBA')
    return im

def tavola(titolo, voci, uscita, col=12):
    C, H = 112, 132
    righe_n = (len(voci) + col - 1) // col
    T = Image.new('RGB', (col * C + 20, righe_n * H + 60), '#efeae0'); g = ImageDraw.Draw(T)
    g.text((12, 14), titolo, fill='#222', font=FT)
    for i, r in enumerate(voci):
        x = 10 + (i % col) * C; y = 56 + (i // col) * H
        fondo = '#f6d6d0' if r['stona'] else ('#e3e0f0' if r['stile_vecchio'] else ('#d7efd2' if r['uso'].startswith('nel gioco') else '#faf8f2'))
        g.rectangle([x, y, x + C - 6, y + H - 6], fill=fondo, outline='#b14a3a' if r['stona'] else '#cfc8b8')
        T.paste(mini(r), (x + 5, y + 4), mini(r))
        g.text((x + 4, y + 100), r['nome'][:17], fill='#222', font=F)
        g.text((x + 4, y + 113), ('STONA · ' if r['stona'] else '') + '%d tri' % r['triangoli'], fill='#b14a3a' if r['stona'] else '#666', font=F)
    T.save(uscita, optimize=True)

for k, nome in KIT.items():
    v = [r for r in righe if r['kit'] == k]
    if v: tavola('%s · %d pezzi  (verde: nel gioco · rosso: stona · viola: stile vecchio, solo riserva)' % (nome, len(v)), v, os.path.join(D, k + '.png'))

# confronto: mobili e oggetti vecchio stile accanto ai pezzi MegaKit della stessa scala
pick = lambda kit, nomi: [r for n in nomi for r in righe if r['kit'] == kit and r['nome'] == n]
vecchi = pick('mobili', ['Chair_1', 'Table_RoundSmall', 'Couch_Medium1', 'Bookshelf', 'Kitchen_Fridge', 'Houseplant_3', 'Bed_Single', 'Trashcan_Green'])
nuovi = pick('borgo', ['Prop_Crate', 'Prop_Chimney', 'Prop_WoodenFence_Single', 'Prop_MetalFence_Ornament', 'Wall_Plaster_Window_Wide_Round', 'Balcony_Simple_Straight', 'Door_1_Round', 'Roof_RoundTile_2x1']) \
    + pick('citta', ['Prop_Bollard', 'Prop_Planter_Single', 'Prop_ACUnit']) + pick('natura', ['CommonTree_1', 'Bush_Common', 'Rock_Medium_1'])
C = 120
T = Image.new('RGB', (C * 8 + 220, 3 * 150 + 80), '#efeae0'); g = ImageDraw.Draw(T)
g.text((12, 12), 'Stile vecchio (sopra) accanto ai MegaKit (sotto): facce piatte e colori pieni contro texture dipinte e ombre morbide', fill='#222', font=FB)
for j, (lab, voci) in enumerate([('stile vecchio', vecchi), ('MegaKit', nuovi[:8]), ('MegaKit', nuovi[8:16])]):
    g.text((12, 60 + j * 150 + 50), lab, fill='#222', font=FB)
    for i, r in enumerate(voci):
        x = 200 + i * C; y = 44 + j * 150
        im = mini(r).resize((110, 110), Image.LANCZOS); T.paste(im, (x, y), im)
        g.text((x, y + 114), r['nome'][:18], fill='#333', font=F)
T.save(os.path.join(D, 'confronto-stile-vecchio.png'), optimize=True)
n = len(righe); print('CATALOGO %d pezzi · stonano %d · stile vecchio %d · nel gioco %d' % (n, sum(1 for r in righe if r['stona']), sum(1 for r in righe if r['stile_vecchio']), sum(1 for r in righe if r['uso'].startswith('nel gioco'))))
