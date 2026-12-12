// Copia da Resolza (la web app, solo lettura) i dati che Godot legge, così le modifiche del web si portano con un comando.
// Uso:  node tools/sincronizza_web.mjs [cartella di Resolza]   (poi node tools/derivati.mjs se è cambiato data.json)
// {{SUPIO}} si sostituisce come fa tools/build.mjs del web. I codici in chiaro (build/qr/codici.txt) non si copiano mai.
import { readFileSync, writeFileSync, existsSync, readdirSync, mkdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const WEB = process.argv[2] || 'C:/Users/morbo/OneDrive/Desktop/ResolzaGta/resolza-progetto/resolza';
const SUPIO = (readFileSync(join(WEB, 'tools/build.mjs'), 'utf8').match(/const SUPIO = '([^']*)'/) || [, 'Supio'])[1];
const FILE = { // web → godot
  'src/data.json': 'data/data.json', 'data/fermate.json': 'data/fermate.json', 'data/correzioni.json': 'data/correzioni.json',
  'src/battute.json': 'data/battute.json', 'src/ritratti.json': 'data/ritratti.json', 'src/crediti.json': 'data/crediti.json',
  'src/radio.json': 'data/radio.json', 'src/codici-vero.json': 'data/codici-vero.json', 'src/panorama.json': 'data/panorama.json',
  'src/interni.json': 'data/interni.json', 'src/oggetti.json': 'data/oggetti.json',
};
let cambiati = 0;
for (const [w, g] of Object.entries(FILE)) {
  const src = join(WEB, w), dst = join(ROOT, g);
  if (!existsSync(src)) { console.log('manca nel web:', w); continue; }
  const t = readFileSync(src, 'utf8').replaceAll('{{SUPIO}}', SUPIO);
  JSON.parse(t); // deve essere JSON valido
  const prima = existsSync(dst) ? readFileSync(dst, 'utf8') : null;
  if (prima === t) continue;
  writeFileSync(dst, t); cambiati++; console.log('aggiornato', g);
}
// ritratti disegnati (0.32): assets/ritratti/*.png
{const d = join(WEB, 'assets/ritratti'), o = join(ROOT, 'assets/ritratti');
  if (existsSync(d)) { mkdirSync(o, { recursive: true });
    for (const f of readdirSync(d)) { if (!f.endsWith('.png')) continue; const b = readFileSync(join(d, f)), q = join(o, f);
      if (existsSync(q) && readFileSync(q).equals(b)) continue; writeFileSync(q, b); cambiati++; console.log('aggiornato assets/ritratti/' + f); } } }
const ver = readFileSync(join(WEB, 'src/version.txt'), 'utf8').trim();
console.log(`web ${ver}: ${cambiati} file cambiati` + (cambiati ? ' (se è cambiato data.json: node tools/derivati.mjs)' : ''));
