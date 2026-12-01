// Converte la mappa della web app (tools/sorgente/data.json) in data/mappa.json per Godot.
// Uso: node tools/converti_mappa.mjs
// Coordinate in uscita: interi in MEZZI METRI rispetto all'origine (piazza Garibaldi). In Godot: px = valore * 20 (40 px/m).
import fs from 'fs';
const ROOT = new URL('..', import.meta.url).pathname.replace(/^\/(\w:)/, '$1');
const D = JSON.parse(fs.readFileSync(ROOT + 'tools/sorgente/data.json', 'utf8'));

const ORIG = [30342, 25262];            // piazza Garibaldi, metri
const OX = ORIG[0] * 2, OY = ORIG[1] * 2;
const BLOCCO = 500;                     // mezzi metri = 250 m

// larghezze come nella web app (core.js riga 1)
const RW = D.cls.map((k, i) => ({ primary: 7.5, primary_link: 5.5, secondary: 7, secondary_link: 5.5, tertiary: 6.5, unclassified: 5.5, residential: 5, living_street: 4.5, service: 3.5, pedestrian: 5 }[k] ?? D.rw[i]));

function dec(a, s) { const o = []; let x = 0, y = 0; for (let i = s; i + 1 < a.length; i += 2) { x += a[i]; y += a[i + 1]; o.push(x - OX, y - OY); } return o; }
function bb(p) { let a = 1e9, b = 1e9, c = -1e9, e = -1e9; for (let i = 0; i < p.length; i += 2) { a = Math.min(a, p[i]); c = Math.max(c, p[i]); b = Math.min(b, p[i + 1]); e = Math.max(e, p[i + 1]); } return [a, b, c, e]; }
// toglie il punto finale se ripete il primo e i punti doppi consecutivi (la triangolazione di Godot li rifiuta)
function pulisci(p, chiuso) {
  const o = [];
  for (let i = 0; i < p.length; i += 2) { const n = o.length; if (n && o[n - 2] === p[i] && o[n - 1] === p[i + 1]) continue; o.push(p[i], p[i + 1]); }
  if (chiuso && o.length > 2 && o[0] === o[o.length - 2] && o[1] === o[o.length - 1]) o.length -= 2;
  return o;
}
const key = (x, y) => Math.floor(x / BLOCCO) + ',' + Math.floor(y / BLOCCO);
const blocchi = {};
const blocco = k => blocchi[k] ??= { s: [], e: [] };

// aree: ordine di disegno della web app (AREA_ORDER), poi dalla più grande alla più piccola
const AREA_ORDER = { 9: 0, 13: 0.5, 12: 1, 3: 1, 10: 2, 11: 2, 1: 3, 2: 4, 7: 5, 4: 6, 6: 7, 5: 8, 0: 9, 8: 10 };
const aree = [];
for (const a of D.A) {
  const p = pulisci(dec(a, 1), true); if (p.length < 6) continue;
  // il parcheggio OSM dentro l'anello di piazza Garibaldi in realtà è piazza pedonale (shops.js placePiazzaGaribaldi)
  const q = bb(p), t = a[0] === 6 && Math.abs(q[0] / 2 + ORIG[0] - 30288) < 3 && Math.abs(q[3] / 2 + ORIG[1] - 25250) < 3 ? 13 : a[0];
  aree.push([t, ...p]);
}
for (const s of D.SQ || []) { const p = pulisci(dec(s, 0), true); if (p.length >= 6) aree.push([13, ...p]); }
const sup = p => { const b = bb(p.slice(1)); return (b[2] - b[0]) * (b[3] - b[1]); };
aree.sort((a, b) => AREA_ORDER[a[0]] - AREA_ORDER[b[0]] || sup(b) - sup(a));

const acque = D.WW.map(w => [w[0], ...pulisci(dec(w, 1), false)]);
const ferrovie = D.RL.map(r => [r[0], ...pulisci(dec(r, 1), false)]);

// strade: spezzate per blocco (ogni pezzo va nel blocco del punto medio dei suoi segmenti)
let nStrade = 0;
for (const r of D.R) {
  const p = pulisci(dec(r, 4), false); if (p.length < 4) continue;
  let cur = null, ck = null;
  for (let i = 2; i < p.length; i += 2) {
    const k = key((p[i - 2] + p[i]) / 2, (p[i - 1] + p[i + 1]) / 2);
    if (k !== ck) { if (cur) blocco(ck).s.push(cur); cur = [r[0], r[3] ? 1 : 0, p[i - 2], p[i - 1]]; ck = k; }
    cur.push(p[i], p[i + 1]);
  }
  blocco(ck).s.push(cur); nStrade++;
}
// edifici nel blocco del centro; le tettoie (D.RF) per ora restano fuori
let nEd = 0;
D.B.forEach((b, i) => {
  if (D.RF && i in D.RF) return;
  const p = pulisci(dec(b, 1), true); if (p.length < 6) return;
  const q = bb(p); blocco(key((q[0] + q[2]) / 2, (q[1] + q[3]) / 2)).e.push([b[0], ...p]); nEd++;
});

const out = { origine_m: ORIG, unita: 'mezzi metri dall\'origine', blocco: BLOCCO, classi: D.cls, larghezze_m: RW, aree, acque, ferrovie, blocchi };
fs.writeFileSync(ROOT + 'data/mappa.json', JSON.stringify(out));
console.log(`aree ${aree.length}, acque ${acque.length}, ferrovie ${ferrovie.length}, strade ${nStrade}, edifici ${nEd}, blocchi ${Object.keys(blocchi).length}, ${(fs.statSync(ROOT + 'data/mappa.json').size / 1e6).toFixed(1)} MB`);
