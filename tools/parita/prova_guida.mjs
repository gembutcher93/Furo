// Prova automatica della Fase 1: in macchina, joystick tenuto a destra per 5 s, nella web app e in Godot.
// Deve fare la stessa cosa: girarsi verso destra (est, angolo 0) e andare dritta, senza girare in tondo.
// Uso: node tools/parita/prova_guida.mjs   (VERT=1: tutte e due in verticale)
import { execFileSync } from 'node:child_process';
const AT = [27766, 22791], ANG = -1.5708;
const web = JSON.parse(execFileSync('node', ['tools/parita/web.mjs', '-', JSON.stringify({ at: AT, ang: ANG, auto: true, joy: [1, 0], attesa: 5500, log: true })]).toString());
const godot = execFileSync('C:/Godot/Godot.exe', ['--path', '.', '--resolution', process.env.VERT === '1' ? '432x960' : '960x432', '--', '--at=' + AT, '--ang=' + ANG, '--fai=guida', '--joy=1,0', '--log=0.5', '--wait=330'], { encoding: 'utf8' })
  .split('\n').filter(l => l.startsWith('LOG')).map(l => { const m = l.match(/t=([\d.]+) x=([\d.-]+) y=([\d.-]+) a=([\d.-]+) v=([\d.-]+)/); return m.slice(1).map(Number); });
const last = a => a[a.length - 1];
const w = last(web.log), g = last(godot);
const giri = log => { let s = 0; for (let i = 1; i < log.length; i++) { let d = log[i][3] - log[i - 1][3]; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; s += Math.abs(d); } return s; };
console.log('web:   fine x=%s y=%s angolo=%s v=%s m/s, rotazione totale %s rad', w[1], w[2], w[3], w[4], giri(web.log).toFixed(2));
console.log('godot: fine x=%s y=%s angolo=%s v=%s m/s, rotazione totale %s rad', g[1], g[2], g[3], g[4], giri(godot).toFixed(2));
const ok = Math.abs(g[3]) < 0.05 && Math.abs(w[3]) < 0.05 && giri(godot) < 2 && Math.abs(g[2] - w[2]) < 3 && Math.abs(g[4] - w[4]) < 3;
console.log(ok ? 'OK: stessa guida, nessun giro in tondo' : 'DIVERSO');
process.exit(ok ? 0 : 1);
