// G0.12: porta le correzioni fatte con l'editor di Godot nei dati (vedi docs/editor.md).
//   node tools/porta_al_web.mjs [ingresso] [--godot] [--web[=cartella]]
// ingresso: il pacchetto dell'editor (furo-correzioni-AAAA-MM-GG.zip), un .json col testo copiato da "Pacchetto" sul telefono, oppure le bozze del PC
//   (%APPDATA%/Godot/app_userdata/FURO/editor-correzioni.json, il default). Bozze = solo quelle dell'editor: si mettono sopra
//   data/correzioni.json di questo progetto (stesso id = la bozza sostituisce); il pacchetto ha già tutto.
// --godot  scrive data/correzioni.json qui (il gioco le ha per tutti, anche nell'APK)
// --web    scrive data/correzioni.json della web app (cartella di default: quella di Resolza sul PC di Gem; poi lì `node tools/build.mjs`)
// Senza --godot né --web dice solo cosa farebbe. Il web salta da solo quello che non conosce (pezzi, blocchi, portici, celle3d…).
import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';

const QUI = path.dirname(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')));
const WEB = 'C:/Users/morbo/OneDrive/Desktop/ResolzaGta/resolza-progetto/resolza';
const arg = process.argv.slice(2);
const opz = Object.fromEntries(arg.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const ingresso = arg.find(a => !a.startsWith('--')) || path.join(process.env.APPDATA || '', 'Godot/app_userdata/FURO/editor-correzioni.json');
if (!fs.existsSync(ingresso)) { console.error('non trovo ' + ingresso); process.exit(1); }

let testo;
if (ingresso.toLowerCase().endsWith('.zip')) testo = execFileSync(process.platform === 'win32' ? 'C:/Windows/System32/tar.exe' : 'unzip', process.platform === 'win32' ? ['-xOf', ingresso, 'correzioni.json'] : ['-p', ingresso, 'correzioni.json'], { encoding: 'utf8' });  // il tar di Windows 10 apre gli zip (quello di Git no)
else testo = fs.readFileSync(ingresso, 'utf8');
const nuove = JSON.parse(testo).correzioni || [];
const gioco = JSON.parse(fs.readFileSync(path.join(QUI, 'data/correzioni.json'), 'utf8'));
// pacchetto = ha già tutto (zip, o il testo copiato dal telefono e salvato in un .json): ci sono tutte le correzioni del gioco
const ids = new Set(nuove.map(c => c.id));
const pacchetto = ingresso.toLowerCase().endsWith('.zip') || gioco.correzioni.every(c => ids.has(c.id));
let tutte;
if (pacchetto) tutte = nuove;
else {
  tutte = gioco.correzioni.map(c => ({ ...c }));
  const per = new Map(tutte.map((c, i) => [c.id, i]));
  for (const b of nuove) per.has(b.id) ? (tutte[per.get(b.id)] = b) : tutte.push(b);
}
tutte = tutte.filter(c => !c.elimina_bozza);

// riassunto: cosa è nuovo o cambiato rispetto al gioco, e cosa il web non usa
const canon = v => Array.isArray(v) ? '[' + v.map(canon).join(',') + ']' : (v && typeof v === 'object') ? '{' + Object.keys(v).sort().map(k => JSON.stringify(k) + ':' + canon(v[k])).join(',') + '}' : JSON.stringify(v);  // Godot scrive le chiavi in un altro ordine
const vecchie = new Map(gioco.correzioni.map(c => [c.id, canon(c)]));
const cambiate = tutte.filter(c => vecchie.get(c.id) !== canon(c));
const SOLO_GODOT = c => ['blocchi', 'portico'].includes(c.tipo) || (c.tipo === 'oggetto' && !['panchina', 'lampione', 'fontana', 'albero', 'sbarra', 'paletti'].includes(c.cosa))
  || (c.tipo === 'terreno' && c.celle3d) || (c.tipo === 'edificio' && (c.tetto || c.intonaco || c.persiane)) || (c.tipo === 'strada' && (c.gradini || c.marciapiedi != null)) || (c.tipo === 'muro' && c.stile === 'siepe') || c.blocca;
console.log(`${tutte.length} correzioni in tutto, ${cambiate.length} nuove o cambiate rispetto a data/correzioni.json:`);
for (const c of cambiate) console.log(`  ${c.tipo.padEnd(9)} ${c.id}${c.cosa ? ' (' + c.cosa + (c.pezzo ? ' ' + c.pezzo : '') + ')' : ''}${c.elimina ? ' ELIMINA' : ''}${c.annullata ? ' annullata' : ''}${SOLO_GODOT(c) ? '  [nel web in parte o per niente]' : ''}${c.commento ? '  « ' + c.commento + ' »' : ''}`);

const scrivi = (f) => { fs.writeFileSync(f, JSON.stringify({ versione: 1, correzioni: tutte }, null, 1) + '\n'); console.log('scritto ' + f); };
if (opz.godot) scrivi(path.join(QUI, 'data/correzioni.json'));
if (opz.web) {
  const dir = opz.web === true ? WEB : opz.web;
  if (!fs.existsSync(path.join(dir, 'data'))) { console.error('nella cartella del web manca data/: ' + dir); process.exit(1); }
  scrivi(path.join(dir, 'data/correzioni.json'));
  console.log('poi nella web app: node tools/build.mjs (e i controlli di docs/correzioni.md)');
}
if (!opz.godot && !opz.web) console.log('(prova: niente scritto; --godot e/o --web per scrivere)');
