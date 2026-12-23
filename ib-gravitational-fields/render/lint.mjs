// Layout check. Draws the film every 0.4 s and reports text that overlaps other text, leaves the frame, or is too small.
// It also lists the background stars that ever sit behind text (a star next to a symbol can look like a decimal point) in
// scene/quiet.js, so that they are never drawn.   node render/lint.mjs [step]
import { createRequire } from 'node:module'; import fs from 'node:fs'; import { serve, ROOT } from './serve.mjs';
const { chromium } = createRequire(import.meta.url)('playwright'), step = +(process.argv[2] || .4), T = JSON.parse(fs.readFileSync(ROOT + '/audio/timings.json')), N = 4;
fs.writeFileSync(ROOT + '/scene/quiet.js', 'window.QUIET=[];\n'); const srv = await serve(), b = await chromium.launch(), all = [], errs = new Set();
const pages = await Promise.all(Array.from({ length: N }, async () => { const p = await b.newPage(); p.on('pageerror', e => errs.add('PAGE ' + e.message)); await p.goto(srv.url + '/scene/index.html'); await p.evaluate(() => window.ready); return p; }));
const list = []; for (let t = .2; t < T.duration; t += step) list.push(+t.toFixed(2));
await Promise.all(pages.map(async (p, k) => { const n = Math.ceil(list.length / N); for (let i = k * n; i < Math.min(list.length, (k + 1) * n); i += 40) all.push(...await p.evaluate(async l => { const o = []; for (const t of l) o.push(await lintAt(t)); return o; }, list.slice(i, Math.min(i + 40, (k + 1) * n)))); for (const e of await p.evaluate(() => cueErrors)) errs.add('CUE ' + e); }));
const stars = await pages[0].evaluate(() => stars.map(s => [s[0], s[1]])), quiet = new Set(), found = {};
const note = (k, t) => (found[k] ||= []).push(t), sc = t => T.scenes.findLast(s => s.start <= t).id;
for (const f of all.sort((a, b) => a.t - b.t)) {
  for (const q of f.boxes) { const x0 = (q.x - 960) / f.z + f.x, y0 = (q.y - 540) / f.z + f.y, w = q.w / f.z, h = q.h / f.z; if (f.z > .5) stars.forEach(([x, y], i) => { if (x > x0 - 16 && x < x0 + w + 16 && y > y0 - 10 && y < y0 + h + 10) quiet.add(i); }); }
  if (f.move || ['lookback', 'recap'].includes(sc(f.t))) continue; const B = f.boxes;
  B.forEach((q, i) => { if (q.x < 24 || q.y < 18 || q.x + q.w > 1896 || q.y + q.h > 1062) note(sc(f.t) + '  leaves the frame: ' + q.id, f.t); if (q.id[0] === '"' && q.px < 29.5) note(sc(f.t) + '  small text ' + q.px.toFixed(0) + ': ' + q.id, f.t);
    for (let j = i + 1; j < B.length; j++) { const r = B[j], ox = Math.min(q.x + q.w, r.x + r.w) - Math.max(q.x, r.x), oy = Math.min(q.y + q.h, r.y + r.h) - Math.max(q.y, r.y); if (ox > 3 && oy > 3) note(sc(f.t) + '  overlap: ' + q.id + '  X  ' + r.id, f.t); } });
}
fs.writeFileSync(ROOT + '/scene/quiet.js', 'window.QUIET=' + JSON.stringify([...quiet].sort((a, b) => a - b)) + ';\n');
for (const e of errs) console.log(e); const k = Object.keys(found); for (const f of k) console.log(f, ' ', found[f][0], '-', found[f].at(-1), `(${found[f].length})`);
console.log(`${list.length} frames checked, ${k.length} layout problems, ${errs.size} errors, ${quiet.size} stars hidden behind text`); await b.close(); srv.close(); process.exit(k.length || errs.size ? 1 : 0);
