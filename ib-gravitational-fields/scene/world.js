/* world.js: one big poster. Stations stand in a ring round the Sun and the camera travels from one to the next. */
'use strict';
const CX = 2500, CY = 1700, cell = (i, j) => [(i - 2) * CX, (j - 1.5) * CY];
const PLACE = { falling: cell(0, 0), moontest: cell(1, 0), law: cell(2, 0), scaling: cell(3, 0), pointmass: cell(4, 0), field: cell(4, 1), surface: cell(4, 2), lines: cell(4, 3), graph: cell(3, 3), between: cell(2, 3), orbit: cell(1, 3), kepler1: cell(0, 3), kepler2: cell(0, 2), kepler3: cell(0, 1), sun: [-800, 0], geo: [1700, 0] };
const SUN = [0, 0, 520], order = TIMINGS.scenes.map(s => s.id), LEAD = 1.15, LAG = 1.05;
let now = 0;                                          // real time: endless motion (spinning, orbiting) uses this, everything else uses t

/* ---------- camera ---------- */
const HOME = { x: 0, y: 0, z: 1 }, POSTER = { x: 0, y: 0, z: .1545 };
function shotOf(id) { const s = ST[id] || {}, p = PLACE[id] || [0, 0]; t = now; const c = s.cam ? s.cam() : HOME; return s.world ? c : { x: p[0] + c.x, y: p[1] + c.y, z: c.z }; }
function camera() {
  const i = Math.max(0, TIMINGS.scenes.findLastIndex(s => s.start <= now)), a = TIMINGS.scenes[i], b = TIMINGS.scenes[i + 1]; let from = null, to = null, p = 0;
  if (b && now > b.start - LEAD) { from = a.id; to = b.id; p = (now - b.start + LEAD) / (LEAD + LAG); } else if (i && now < a.start + LAG) { from = order[i - 1]; to = a.id; p = (now - a.start + LEAD) / (LEAD + LAG); }
  if (!from) return { ...shotOf(a.id), move: 0 };
  const A = shotOf(from), B = shotOf(to), k = mix(sine(p), io(p), .45), far = Math.hypot(A.x - B.x, A.y - B.y), dip = far > 1500 && !(ST[from] || {}).world && !(ST[to] || {}).world ? .3 * Math.sin(Math.PI * k) : 0;
  return { x: mix(A.x, B.x, k), y: mix(A.y, B.y, k), z: Math.exp(mix(Math.log(A.z), Math.log(B.z), k) - dip), move: 1 };
}

/* ---------- backdrop ---------- */
const BANDS = [[9999, '#0e3a47'], [5700, '#114552'], [4750, '#19405a'], [3850, '#27375f'], [2950, '#3a3062'], [2150, '#4f2d5c'], [1450, '#662d50'], [900, '#7d3446']];
const stars = (() => { const R = rng(4242), hide = new Set(window.QUIET || []), o = []; for (let i = 0; i < 5200; i++) o.push([(R() - .5) * 15500, (R() - .5) * 9000, 1 + R() * R() * 2.4, R(), R()]); return o.filter((s, i) => !hide.has(i)); })();
function star(x, y, r, big) { if (!big) return g.fillRect(x - r, y - r, r * 2, r * 2); poly([[x, y - r * 6], [x + r, y - r], [x + r * 6, y], [x + r, y + r], [x, y + r * 6], [x - r, y + r], [x - r * 6, y], [x - r, y - r]], g.fillStyle); }
const tone = (h, k) => '#' + [1, 3, 5].map(i => Math.round(clamp(parseInt(h.slice(i, i + 2), 16) * k, 0, 255)).toString(16).padStart(2, '0')).join('');
function backdrop(c) {
  const vw = W / c.z / 2, vh = H / c.z / 2; g.fillStyle = BANDS[0][1]; g.fillRect(c.x - vw, c.y - vh, vw * 2, vh * 2);
  const dist = (x, y) => Math.hypot(x, y * 1.55), near = c.x - vw < 0 && c.x + vw > 0 && c.y - vh < 0 && c.y + vh > 0 ? 0 : dist(clamp(0, c.x - vw, c.x + vw), clamp(0, c.y - vh, c.y + vh)), farr = Math.max(...[-1, 1].flatMap(a => [-1, 1].map(b => dist(c.x + a * vw, c.y + b * vh))));
  const el = r => { g.beginPath(); g.ellipse(0, 0, r, r / 1.55, 0, 0, TAU); };
  for (let i = 1; i < BANDS.length; i++) { const [r, col] = BANDS[i]; if (near > r + 330) continue; g.fillStyle = col; el(r); g.fill(); if (farr < r - 40) continue;
    if (c.z > .3) for (const [k, d] of [[0, .5], [95, .32], [200, .16]]) { g.strokeStyle = grain(col, d, i); g.lineWidth = 105; el(r + 50 + k); g.stroke(); } }
  for (const [x, y, r, a, b] of stars) { if (Math.abs(x - c.x) > vw + 20 || Math.abs(y - c.y) > vh + 20 || dist(x, y) < 800) continue; const big = a > .965, tw = .72 + .28 * Math.sin(now * (.5 + b) + a * 40); g.globalAlpha = (big ? .7 : .22 + .4 * b) * tw; g.fillStyle = '#fbeecb'; star(x, y, r * (c.z < .3 ? 2 : 1), big); } g.globalAlpha = 1;
}
/* dust close to the camera: only there while it travels, and it slides past faster than the map, which gives the flight depth */
const dust = (() => { const R = rng(99), o = []; for (let i = 0; i < 46; i++) o.push([R(), R(), R(), R()]); return o; })();
function specks(c) { const e = .05, k = now; now = k - e; const b = camera(); now = k; const v = Math.hypot(c.x - b.x, c.y - b.y) * c.z / e, a = clamp((v - 250) / 1500) * .3; if (a <= .01) return; pen(a, () => { g.fillStyle = '#fbeecb'; g.strokeStyle = '#fbeecb'; g.lineCap = 'round'; for (const [x, y, d, q] of dust) { const s = 1.5 + d * 1.3, X = (((x * 2300 - c.x * c.z * s) % 2300) + 2300) % 2300 - 190, Y = (((y * 1400 - c.y * c.z * s) % 1400) + 1400) % 1400 - 160, l = Math.min(.007, 13 / v) * s; g.lineWidth = 2 + 3 * q * d; g.beginPath(); g.moveTo(X, Y); g.lineTo(X + (c.x - b.x) * c.z / e * l, Y + (c.y - b.y) * c.z / e * l); g.stroke(); } }); }
/* the dotted trail that joins the stations on the poster */
const trail = Object.keys(PLACE).map(k => PLACE[k]);
function track() { const seen = order.filter(id => PLACE[id] && SC[id].start <= now + 1.2); for (let i = 1; i < seen.length; i++) { const a = PLACE[seen[i - 1]], b = PLACE[seen[i]], h = Math.abs(a[1] - b[1]) < 5, d = Math.sign(h ? b[0] - a[0] : b[1] - a[1]), m = seen[i] === 'sun' || seen[i] === 'geo'; if (m) continue; const p = i === seen.length - 1 ? clamp((now - SC[seen[i]].start + LEAD) / 1.9) : 1; pen(.5, () => line(h ? [[a[0] + d * 1000, a[1]], [b[0] - d * 1000, b[1]]] : [[a[0], a[1] + d * 600], [b[0], b[1] - d * 600]], C.g, 8, { dash: [2, 26], p })); } }

/* ---------- one frame ---------- */
const visible = (p, c, m = 0) => Math.abs(p[0] - c.x) < W / 2 / c.z + 960 + m && Math.abs(p[1] - c.y) < H / 2 / c.z + 540 + m;
let cam = null;
function paint() {
  alpha = 1; g.setTransform(1, 0, 0, 1, 0, 0); cam = camera(); g.setTransform(cam.z, 0, 0, cam.z, W / 2 - cam.x * cam.z, H / 2 - cam.y * cam.z);
  backdrop(cam); track(); if (Math.abs(cam.x) < W / 2 / cam.z + 900 && Math.abs(cam.y) < H / 2 / cam.z + 900) sun(...SUN);
  for (const id of Object.keys(PLACE)) { const s = SC[id], d = ST[id]; if (!d || now < s.start - LEAD || !visible(PLACE[id], cam, d.margin || 0)) continue;
    t = now > s.end + LAG + .1 ? (d.rest ? d.rest() : s.end - .2) : now; const [x, y] = PLACE[id]; g.save(); g.translate(x - W / 2, y - H / 2); d.draw(); g.restore(); }
  t = now; for (const id of ['lookback', 'recap']) if (ST[id] && ST[id].draw && now >= SC[id].start - LEAD && now < SC[id].end + LAG) { g.save(); ST[id].draw(cam); g.restore(); }
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; alpha = 1; specks(cam); const v = Math.min(clamp(now / 1.2), clamp((TIMINGS.duration - now) / 1.6)); if (v < 1) { g.globalAlpha = 1 - v; g.fillStyle = '#081a20'; g.fillRect(0, 0, W, H); g.globalAlpha = 1; }
}
/* draw the frame at time s; equations are typeset the first time they are needed, then the frame is drawn again */
async function renderAt(s) { now = s; paint(); while (pending.length) { const todo = pending.splice(0); for (const e of todo) await build(e); now = s; paint(); } }
async function lintAt(s) { await renderAt(s); boxes = []; paint(); const b = boxes; boxes = null; return { t: s, move: cam.move, x: cam.x, y: cam.y, z: cam.z, boxes: b }; }
window.ready = (async () => {
  const fw = [300, 400, 500, 600, 700, 800]; for (const w of fw) for (const st of ['normal', 'italic']) { const f = new FontFace('Jost', `url(/node_modules/@fontsource/jost/files/jost-latin-${w}-${st}.woff2)`, { weight: '' + w, style: st }); await f.load(); document.fonts.add(f); }
  const j = await (await fetch('/node_modules/world-atlas/land-110m.json')).json(); land = topojson.feature(j, j.objects.land); await loadCss(); return true;
})();
