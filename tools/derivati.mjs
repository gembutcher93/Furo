// Calcoli lenti fatti una volta sola, con lo stesso codice di core.js della web app, e salvati in data/derivati.json.
// Uso: node tools/derivati.mjs   (dopo aver copiato data.json della web app in data/)
// - cut: indici delle strade di D.R (passaggi pedonali) che tagliano le case e vanno ridisegnate sopra i tetti
import fs from 'fs';
const ROOT = new URL('..', import.meta.url).pathname.replace(/^\/(\w:)/, '$1');
const D = JSON.parse(fs.readFileSync(ROOT + 'data/data.json', 'utf8'));
D.rw = D.cls.map((k, i) => ({ primary: 7.5, primary_link: 5.5, secondary: 7, secondary_link: 5.5, tertiary: 6.5, unclassified: 5.5, residential: 5, living_street: 4.5, service: 3.5, pedestrian: 5 }[k] ?? D.rw[i]));
const U = 5, PXM = 10, WX = D.W * PXM, WY = D.H * PXM;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
function dec(a, s) { const n = ((a.length - s) / 2) | 0, o = new Float32Array(n * 2); let x = 0, y = 0; for (let i = 0; i < n; i++) { x += a[s + 2 * i]; y += a[s + 2 * i + 1]; o[2 * i] = x * U; o[2 * i + 1] = y * U; } return o; }
function bbOf(p) { let x0 = 1e12, y0 = 1e12, x1 = -1e12, y1 = -1e12; for (let i = 0; i < p.length; i += 2) { const x = p[i], y = p[i + 1]; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } return [x0, y0, x1, y1]; }
function pip(p, x, y) { let c = false; const n = p.length / 2; for (let i = 0, j = n - 1; i < n; j = i++) { const xi = p[2 * i], yi = p[2 * i + 1], xj = p[2 * j], yj = p[2 * j + 1]; if (((yi > y) !== (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) c = !c; } return c; }
const BCS = 500, BGW = Math.ceil(WX / BCS) + 1, BGH = Math.ceil(WY / BCS) + 1, bgrid = new Map();
const cell = i => bgrid.get(i) || [];
function bgAdd(f) { const b = f.bb; for (let y = Math.max(0, Math.floor(b[1] / BCS)); y <= Math.min(BGH - 1, Math.floor(b[3] / BCS)); y++) for (let x = Math.max(0, Math.floor(b[0] / BCS)); x <= Math.min(BGW - 1, Math.floor(b[2] / BCS)); x++) { const k = y * BGW + x; if (!bgrid.has(k)) bgrid.set(k, []); bgrid.get(k).push(f); } return f; }
D.B.forEach((b, bi) => { if (D.RF && bi in D.RF) return; const p = dec(b, 1); bgAdd({ p, bb: bbOf(p) }); });
const PEDW = { steps: 15, footway: 12, path: 12, pedestrian: 12, cycleway: 12 };
const PEDFIX = [[30506, 25430, 23]];
const cut = [];
D.R.forEach((r, ri) => {
  const p = dec(r, 4), cls = D.cls[r[0]], w = D.rw[r[0]] * PXM, w0 = PEDW[cls]; if (!w0) return;
  let pw = Math.max(w0, cls === 'pedestrian' ? w / 2 : 0);
  for (const [x, y, ww] of PEDFIX) if (Math.hypot(p[0] - x * PXM, p[1] - y * PXM) < 15) pw = ww;
  let c = false;
  for (let i = 2; i < p.length && !c; i += 2) { const l = Math.hypot(p[i] - p[i - 2], p[i + 1] - p[i - 1]) || 1, nx = -(p[i + 1] - p[i - 1]) / l, ny = (p[i] - p[i - 2]) / l;
    for (let d = 0; d <= l && !c; d += 8) for (const s of [-1, 0, 1]) { const x = p[i - 2] + (p[i] - p[i - 2]) * d / l + nx * s * pw * .8, y = p[i - 1] + (p[i + 1] - p[i - 1]) * d / l + ny * s * pw * .8;
      for (const q of cell(Math.floor(y / BCS) * BGW + Math.floor(x / BCS))) { const b = q.bb; if (x >= b[0] && x <= b[2] && y >= b[1] && y <= b[3] && pip(q.p, x, y)) { c = true; break; } } } }
  if (c) cut.push(ri);
});
fs.writeFileSync(ROOT + 'data/derivati.json', JSON.stringify({ cut }));
console.log('strade che tagliano le case:', cut.length);
