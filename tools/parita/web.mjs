// Screenshot della web app (Resolza) con Playwright, telefono in orizzontale: 915×412 px CSS a densità 2,623 = 2400×1080 (VERT=1: in verticale).
// Uso: node tools/parita/web.mjs <uscita.png> '<json>'
//   json: { at:[x_m,y_m], ang, auto:true, vel:m/s, joy:[x,y], attesa:ms, js:"codice da eseguire dopo l'avvio" }
// Usa il Playwright installato nel repo della web app (non lo modifica).
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { join, extname } from 'node:path';
const WEB = process.env.WEB_DIR || 'C:/Users/morbo/OneDrive/Desktop/ResolzaGta/resolza-progetto/resolza';  // WEB_DIR: una copia (prova di porta_al_web)
const { chromium } = createRequire('C:/Users/morbo/OneDrive/Desktop/ResolzaGta/resolza-progetto/resolza/package.json')('playwright');
const [out, specJ] = process.argv.slice(2);
const S = JSON.parse(specJ || '{}');
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.webp': 'image/webp', '.svg': 'image/svg+xml', '.json': 'application/json' };
const srv = createServer(async (q, r) => { try { const p = decodeURIComponent(new URL(q.url, 'http://x').pathname), f = join(WEB, p === '/' ? 'index.html' : p);
  const body = await readFile(f); r.writeHead(200, { 'content-type': MIME[extname(f)] || 'application/octet-stream' }); r.end(body); } catch (e) { r.writeHead(404); r.end(); } });
await new Promise(res => srv.listen(0, '127.0.0.1', res));
const b = await chromium.launch();
const VERT = process.env.VERT === '1';  // telefono in verticale: 412×915 px CSS = 1080×2400
const pg = await b.newPage({ viewport: VERT ? { width: 412, height: 915 } : { width: 915, height: 412 }, deviceScaleFactor: VERT ? 1080 / 412 : 2400 / 915, hasTouch: true, isMobile: true });
const errs = []; pg.on('pageerror', e => errs.push(e.message));
await pg.goto('http://127.0.0.1:' + srv.address().port + '/'); await pg.waitForTimeout(1500);
await pg.evaluate(() => { try { localStorage.clear(); localStorage.setItem('furo_demo_fine', '1'); localStorage.setItem('furo_intro_vista', '1'); } catch (e) {} document.getElementById('boot')?.click(); });
await pg.waitForTimeout(300);
const r = await pg.evaluate(S => {
  endIntro(false); hideMenu(); player.name = 'Amsicora'; player.inv = {}; beginGame(S.passo ?? 6);
  if (S.at) { const x = S.at[0] * PXM, y = S.at[1] * PXM; const p = freeSpotNear(x, y); player.x = p.x; player.y = p.y; }
  if (S.ang !== undefined) player.a = S.ang;
  if (S.auto) { const c = makeCar(player.x, player.y, S.ang ?? 0, null, '#e8c13a'); cars.push(c); player.inCar = c; document.body.classList.add('incar');
    if (S.vel) { c.vx = Math.cos(c.a) * S.vel * PXM; c.vy = Math.sin(c.a) * S.vel * PXM; } }
  cam.x = player.x; cam.y = player.y; cam.z = baseZ * (player.inCar ? 1.05 : 1.75);
  if (S.joy) { joy.x = S.joy[0]; joy.y = S.joy[1]; joy.mag = Math.min(1, Math.hypot(joy.x, joy.y)); }
  let js = null; if (S.js) js = eval(S.js);
  return { baseZ, W, H, z: cam.z, js: window.__r };
}, S);
// prova di guida: registra posizione e angolo ogni mezzo secondo
const log = [];
const t0 = Date.now(), att = S.attesa ?? 2500;
while (Date.now() - t0 < att) {
  await pg.waitForTimeout(500);
  if (S.log) log.push(await pg.evaluate(() => { const o = player.inCar || player; return [+(performance.now() / 1000).toFixed(2), +(o.x / PXM).toFixed(1), +(o.y / PXM).toFixed(1), +o.a.toFixed(3), +(Math.hypot(o.vx || 0, o.vy || 0) / PXM).toFixed(1)]; }));
  if (S.joy) await pg.evaluate(S => { joy.x = S.joy[0]; joy.y = S.joy[1]; joy.mag = Math.min(1, Math.hypot(joy.x, joy.y)); }, S);
}
if (out && out !== '-') await pg.screenshot({ path: out });
r.js = await pg.evaluate(() => window.__r);
console.log(JSON.stringify({ ...r, log, errori: errs }));
await b.close(); srv.close();
