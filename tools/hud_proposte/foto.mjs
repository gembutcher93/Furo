// Fotografa le tre proposte dell'HUD (G0.13): node tools/hud_proposte/foto.mjs → docs/prova13/hud-proposte/
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';
import path from 'node:path'; import fs from 'node:fs';
const { chromium } = createRequire('C:/Users/morbo/OneDrive/Desktop/ResolzaGta/resolza-progetto/resolza/package.json')('playwright');
const qui = path.dirname(fileURLToPath(import.meta.url)), out = path.join(qui, '../../docs/prova13/hud-proposte');
fs.mkdirSync(out, { recursive: true });
const b = await chromium.launch();
for (const o of ['o', 'v']) {
  const pg = await b.newPage({ viewport: o === 'o' ? { width: 915, height: 412 } : { width: 412, height: 915 }, deviceScaleFactor: 2 });
  for (const p of ['A', 'B', 'C']) for (const s of ['gioco', 'pausa']) {
    await pg.goto(pathToFileURL(path.join(qui, 'hud.html')).href + `?p=${p}&o=${o}&s=${s}`);
    await pg.evaluate(() => document.fonts.ready); await pg.waitForTimeout(150);
    await pg.screenshot({ path: path.join(out, `${p}-${s}-${o === 'o' ? 'orizzontale' : 'verticale'}.png`) });
  }
}
await b.close(); console.log('ok');
