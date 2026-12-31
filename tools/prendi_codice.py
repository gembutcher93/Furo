#!/usr/bin/env python
"""0.13.6: mette nel gioco il codice fatto con "⬇ Pacchetto" dell'editor (docs/editor.md, CLAUDE.md).
  python tools/prendi_codice.py codice.txt            controlla che sia intero e dice cosa cambierebbe (non scrive niente)
  python tools/prendi_codice.py codice.txt --scrivi   salva una copia di data/correzioni.json in tools/copie/, scrive e lancia la prova automatica
  --senza-prova: non lancia la prova. "-" al posto del file: legge dall'ingresso. Va bene il testo incollato, anche con altre parole attorno.
Il codice FURO-ED1 è lo stato completo: SOSTITUISCE data/correzioni.json. I formati vecchi (JSON, zip della G0.12) valgono ancora:
lì le correzioni con lo stesso id si sostituiscono e le altre restano."""
import base64, gzip, hashlib, io, json, os, re, shutil, subprocess, sys, time, zipfile
from pathlib import Path
QUI = Path(__file__).resolve().parent.parent; DATI = Path(os.environ.get('FURO_DATI', QUI / 'data/correzioni.json'))  # FURO_DATI: per provarlo su una copia
TIPI = {'edificio', 'strada', 'area', 'muro', 'oggetto', 'porta', 'portico', 'terreno', 'blocchi', 'attivita', 't_piano', 't_muro', 't_togli', 't_varco', 't_strada', 't_naturale'}

def leggi(b):
    """-> (correzioni, completo?, testata)"""
    if b[:2] == b'PK':
        return json.loads(zipfile.ZipFile(io.BytesIO(b)).read('correzioni.json'))['correzioni'], False, 'zip della G0.12'
    t = b.decode('utf-8-sig')
    m = re.search(r'FURO-ED(\d+)\|([^|]*)\|([^|]*)\|\s*(\d+)\s*\|\s*([0-9a-f]{12})\s*\|([A-Za-z0-9+/=\s]+?)\|FINE', t)
    if m:
        if m[1] != '1': raise ValueError(f'formato {m[1]}: questo script conosce solo il numero 1')
        dati = re.sub(r'\s', '', m[6])
        if hashlib.md5(dati.encode()).hexdigest()[:12] != m[5]: raise ValueError('il codice è arrivato rotto (il controllo non torna): rifarsi mandare il file')
        l = json.loads(gzip.decompress(base64.b64decode(dati)))['correzioni']
        if len(l) != int(m[4]): raise ValueError(f'in testata {m[4]} modifiche, dentro {len(l)}')
        return l, True, f'fatto con la {m[2]}, {m[3]}, {m[4]} modifiche'
    if 'FURO-ED' in t: raise ValueError('il codice è arrivato a metà (manca la testata o la fine "|FINE"): rifarsi mandare il file')
    i = t.find('{')
    if i < 0: raise ValueError('non è un codice dell\'editor')
    return json.loads(t[i:t.rfind('}') + 1])['correzioni'], False, 'JSON della G0.12'

def canon(v):
    if isinstance(v, bool) or v is None or isinstance(v, str): return v
    if isinstance(v, (int, float)): return round(float(v), 6)
    if isinstance(v, list): return [canon(x) for x in v]
    return {k: canon(x) for k, x in sorted(v.items())}
def numeri(v):  # 3.0 -> 3, come nel file
    if isinstance(v, float) and v.is_integer(): return int(v)
    if isinstance(v, list): return [numeri(x) for x in v]
    if isinstance(v, dict): return {k: numeri(x) for k, x in v.items()}
    return v
def dice(c):
    p = c.get('pos') or c.get('porta') or c.get('da') or (c.get('rif') or {}).get('centro') or (c.get('punti') or c.get('poligono') or [[0, 0]])[0]
    s = f"{'scala' if c.get('classe') == 'steps' else c.get('tipo')} {c.get('id')}" + (f' a {p[0]:.0f}, {p[1]:.0f}' if p and p[0] else '')
    for k in ('quota', 'quota2', 'alza', 'larghezza', 'gradini', 'come', 'quote'):
        if c.get(k) is not None: s += f', {k} {c[k]}'
    return s + (' (tolto dalla mappa)' if c.get('elimina') else '') + (f' «{c["commento"]}»' if c.get('commento') else '')

def main():
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    if not arg: print(__doc__); return 2
    try:
        l, tutto, testa = leggi(sys.stdin.buffer.read() if arg[0] == '-' else Path(arg[0]).read_bytes())
        for c in l:
            if not isinstance(c, dict) or not c.get('id') or c.get('tipo') not in TIPI: raise ValueError('modifica che non conosco: ' + json.dumps(c)[:120])
        if len({c['id'] for c in l}) != len(l): raise ValueError('due modifiche con lo stesso id')
    except Exception as e: print('ROTTO, non ho toccato niente:', e); return 1
    print('Codice intero:', testa)
    vec = json.loads(DATI.read_text(encoding='utf8')); V = {c['id']: c for c in vec['correzioni']}
    if not tutto: N = dict(V); N.update({c['id']: c for c in l}); l = list(N.values()); print('Formato vecchio: si somma a quello che c\'è')
    l = [c for c in l if not c.get('annullata') and not c.get('elimina_bozza')]; N = {c['id']: c for c in l}
    nuove = [c for i, c in N.items() if i not in V]; via = [c for i, c in V.items() if i not in N]; camb = [c for i, c in N.items() if i in V and canon(c) != canon(V[i])]
    for t, q in (('NUOVE', nuove), ('CAMBIATE', camb), ('TOLTE', via)):
        print(f'{t}: {len(q)}'); [print('  -', dice(c)) for c in q]
    print(f'uguali: {len(N) - len(nuove) - len(camb)}, in tutto {len(N)}')
    if '--scrivi' not in sys.argv: print('Non ho scritto niente: aggiungi --scrivi'); return 0
    if not (nuove or via or camb): print('È già quello del gioco'); return 0
    copie = QUI / 'tools/copie'; copie.mkdir(exist_ok=True); cp = copie / time.strftime('correzioni-%Y-%m-%d-%H%M%S.json'); shutil.copy2(DATI, cp); print('Copia del vecchio:', cp)
    tmp = DATI.with_suffix('.tmp'); tmp.write_text(json.dumps({**vec, 'correzioni': [numeri(c) for c in l]}, ensure_ascii=False, indent=1) + '\n', encoding='utf8', newline='\n'); json.loads(tmp.read_text(encoding='utf8')); tmp.replace(DATI)
    print('Scritto data/correzioni.json')
    if '--senza-prova' in sys.argv: return 0
    print('Prova automatica (circa 3 minuti)…', flush=True)
    r = subprocess.run(['sh', 'tools/autoprova.sh'], cwd=QUI).returncode
    print('TUTTO A POSTO' if r == 0 else f'CI SONO PROBLEMI (sopra). Per tornare indietro: copiare {cp} su data/correzioni.json'); return r
if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf8'); sys.exit(main())
