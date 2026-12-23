/* kit.js: time, words, type and marks. Everything is a pure function of the time t, so any frame can be
   drawn on its own, in any order, on any machine, and always comes out the same. No clocks, no Math.random. */
'use strict';
const W = 1920, H = 1080, cv = document.getElementById('c'), g = cv.getContext('2d', { willReadFrequently: true, alpha: false });
const C = { ink: '#fbeecb', dim: '#b9b199', F: '#ff7a62', g: '#ffc145', r: '#7cc6fe', v: '#b9e86b', T: '#cbabff', M: '#7fdcb4', A: '#ffd9b8', bad: '#ff5d5d', night: '#0b2229' };
let t = 0;                                            // the current time, set by world.js before anything is drawn

/* ---------- numbers ---------- */
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), mix = (a, b, p) => a + (b - a) * p, TAU = Math.PI * 2;
const io = p => (p = clamp(p)) < .5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2, out = p => 1 - Math.pow(1 - clamp(p), 3), sine = p => .5 - .5 * Math.cos(Math.PI * clamp(p));
const P = (t0, d = .6) => out((t - t0) / d), Q = (t0, d = 1) => io((t - t0) / d), L = (t0, t1) => clamp((t - t0) / (t1 - t0));   // eased out, eased in and out, linear
const win = (a, b, d = .5) => Math.min(P(a, d), 1 - P(b, d));                                                                     // visible from a to b
const rng = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let x = Math.imul(s ^ s >>> 15, 1 | s); x = x + Math.imul(x ^ x >>> 7, 61 | x) ^ x; return ((x ^ x >>> 14) >>> 0) / 4294967296; };

/* ---------- words -> times ---------- */
const SC = {}; TIMINGS.scenes.forEach((s, i) => SC[s.id] = { ...s, i });
const norm = s => s.toLowerCase().replace(/-/g, ' ').match(/[a-z']+/g) || [], cueMemo = {}, cueErrors = [];
/* cue('law', 'big g', 2): the moment the 2nd "big G" of that station starts. '$' at the end of the phrase gives the moment it ends. */
function cue(id, phrase, n = 1) {
  const key = id + '|' + phrase + '|' + n; if (key in cueMemo) return cueMemo[key];
  const end = phrase.endsWith('$'), p = norm(phrase), w = SC[id].words; let k = 0;
  for (let i = 0; i + p.length <= w.length; i++) if (p.every((x, j) => w[i + j][0] === x) && ++k === n) return cueMemo[key] = end ? w[i + p.length - 1][2] : w[i][1];
  cueErrors.push(key); return cueMemo[key] = SC[id].start + 1e6;
}

/* ---------- drawing state: pen(alpha, fn) nests transparency; at(x, y, scale, rot, fn) nests position ---------- */
let alpha = 1;
function pen(a, fn) { if (a <= .003) return; const o = alpha; alpha *= Math.min(1, a); g.save(); g.globalAlpha = alpha; fn(); g.restore(); alpha = o; }
function at(x, y, s, r, fn) { g.save(); g.translate(x, y); if (r) g.rotate(r); if (s !== 1) g.scale(s, s); fn(); g.restore(); }

/* ---------- lint: every piece of text reports its box in screen pixels ---------- */
let boxes = null;
function box(id, x, y, w, h, px) {
  if (!boxes || alpha < .25) return; const m = g.getTransform(), a = m.transformPoint(new DOMPoint(x, y)), b = m.transformPoint(new DOMPoint(x + w, y + h));
  if (Math.abs(m.b) < 1e-6) boxes.push({ id, x: a.x, y: a.y, w: b.x - a.x, h: b.y - a.y, px: px * m.a });
}

/* ---------- labels ---------- */
function label(s, x, y, o = {}) {
  const { size = 36, color = C.ink, align = 'center', weight = 500, a = 1, rise = 0, italic = false, track = 0 } = o; if (a <= .003) return 0;
  let w = 0; pen(a, () => {
    g.font = `${italic ? 'italic ' : ''}${weight} ${size}px Jost`; g.textAlign = align; g.textBaseline = 'alphabetic'; g.fillStyle = color; g.textRendering = 'geometricPrecision'; g.letterSpacing = track + 'px';
    w = g.measureText(s).width; const yy = y + size * .35 + rise * (1 - a);
    g.fillText(s, x, yy); box('"' + s + '"', align === 'center' ? x - w / 2 : align === 'right' ? x - w : x, yy - size * .74, w, size * .95, size);
  }); return w;
}
/* a label that comes in at time t0 (and may leave at t1) */
const say = (s, x, y, t0, o = {}) => label(s, x, y, { rise: 14, ...o, a: (o.a ?? 1) * (o.t1 ? win(t0, o.t1, .45) : P(t0, .45)) });

/* ---------- marks ---------- */
function line(pts, color, w = 4, o = {}) {              // o.p draws only the first part of the line
  const { p = 1, dash, cap = 'round', close } = o; if (p <= 0 || pts.length < 2) return;
  g.strokeStyle = color; g.lineWidth = w; g.lineCap = cap; g.lineJoin = 'round'; g.setLineDash(dash || []); g.beginPath();
  if (p >= 1) { pts.forEach((q, i) => i ? g.lineTo(q[0], q[1]) : g.moveTo(q[0], q[1])); if (close) g.closePath(); }
  else { let len = 0; for (let i = 1; i < pts.length; i++) len += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]); let left = len * p; g.moveTo(...pts[0]);
    for (let i = 1; i < pts.length && left > 0; i++) { const a = pts[i - 1], b = pts[i], d = Math.hypot(b[0] - a[0], b[1] - a[1]), k = Math.min(1, left / (d || 1)); g.lineTo(mix(a[0], b[0], k), mix(a[1], b[1], k)); left -= d; } }
  g.stroke(); g.setLineDash([]);
}
function disc(x, y, r, fill) { if (r <= 0) return; g.fillStyle = fill; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); }
function ring(x, y, r, color, w = 3, o = {}) { const { p = 1, from = -Math.PI / 2, dash } = o; if (p <= 0 || r <= 0) return; g.strokeStyle = color; g.lineWidth = w; g.setLineDash(dash || []); g.lineCap = 'butt'; g.beginPath(); g.arc(x, y, r, from, from + TAU * p); g.stroke(); g.setLineDash([]); }
function poly(pts, fill) { g.fillStyle = fill; g.beginPath(); pts.forEach((q, i) => i ? g.lineTo(q[0], q[1]) : g.moveTo(q[0], q[1])); g.closePath(); g.fill(); }
function arrow(x1, y1, x2, y2, color, o = {}) {         // a flat poster arrow whose tip is exactly (x2, y2)
  const { w = 9, p = 1 } = o, len = Math.hypot(x2 - x1, y2 - y1) * p; if (len < 1.5) return; const hd = Math.min(o.head || w * 3.1, len * (len < 34 ? .95 : .62)), ww = len < w * 2.6 ? 0 : Math.min(w, hd / 2.6);
  at(x1, y1, 1, Math.atan2(y2 - y1, x2 - x1), () => poly([[0, -ww / 2], [len - hd * .92, -ww / 2], [len - hd, -hd * .52], [len, 0], [len - hd, hd * .52], [len - hd * .92, ww / 2], [0, ww / 2]], color));
}
/* an arrowhead on its own, centred on (x, y), for field lines */
function tip(x, y, ang, color = C.g, s = 30) { at(x, y, 1, ang, () => poly([[s * .55, 0], [-s * .45, -s * .46], [-s * .3, 0], [-s * .45, s * .46]], color)); }
function span(x1, y1, x2, y2, color = C.r, o = {}) {    // a distance: thin line with end ticks, grows from the first point
  const { p = 1, w = 4, tick = 13 } = o; if (p <= 0) return; const a = Math.atan2(y2 - y1, x2 - x1), len = Math.hypot(x2 - x1, y2 - y1) * p;
  at(x1, y1, 1, a, () => { g.strokeStyle = color; g.lineWidth = w; g.lineCap = 'butt'; g.setLineDash(o.dash || []); g.beginPath(); g.moveTo(0, 0); g.lineTo(len, 0); g.stroke(); g.setLineDash([]); g.beginPath(); g.moveTo(0, -tick); g.lineTo(0, tick); g.moveTo(len, -tick); g.lineTo(len, tick); g.stroke(); });
}
function cross(x, y, s, p, color = C.bad, w = 11) { line([[x - s, y - s], [x + s, y + s]], color, w, { p: clamp(p * 2) }); line([[x + s, y - s], [x - s, y + s]], color, w, { p: clamp(p * 2 - 1) }); }
function under(x1, x2, y, t0, color, t1) { pen(t1 ? 1 - P(t1, .4) : 1, () => line([[x1, y], [x2, y]], color, 6, { p: Q(t0, .5) })); }

/* ---------- print grain ---------- */
function canvas(w, h) { const c = document.createElement('canvas'); c.width = Math.ceil(w); c.height = Math.ceil(h); return c; }
const grainMemo = {};
/* a tile of coarse print dots: `density` of the area is covered in `color` */
function grain(color, density, seed = 1) {
  const k = color + density + seed; if (grainMemo[k]) return grainMemo[k]; const c = canvas(512, 512), x = c.getContext('2d'), R = rng(seed * 7919 + 13); x.fillStyle = color;
  for (let j = 0; j < 256; j++) for (let i = 0; i < 256; i++) if (R() < density) x.fillRect(i * 2, j * 2, 2, 2);
  return grainMemo[k] = g.createPattern(c, 'repeat');
}

/* ---------- equations: KaTeX, turned into pictures so they can be drawn, clipped and moved like any other mark ----------
   \F{..} \g{..} \r{..} \v{..} \T{..} \M{..} \A{..} colour a quantity.  \k{name}{..} names a part, so that it can appear, glow or be
   cancelled on its own word. */
const eqs = {}, pending = []; let css = null;
const COL = { F: C.F, g: C.g, r: C.r, v: C.v, T: C.T, M: C.M, A: C.A, d: C.dim, X: C.bad };
const expand = s => s.replace(/\\frac/g, '\\dfrac').replace(/\\([FgrvTMAdX])\{/g, (m, k) => `\\textcolor{${COL[k]}}{`);
async function b64(u) { const b = await (await fetch(u)).blob(); return new Promise(r => { const f = new FileReader(); f.onload = () => r(f.result); f.readAsDataURL(b); }); }
async function loadCss() {
  let s = await (await fetch('/node_modules/katex/dist/katex.min.css')).text(); const keep = ['Main-Regular', 'Main-Bold', 'Math-Italic', 'Size1-Regular', 'Size2-Regular', 'Size3-Regular', 'AMS-Regular'];
  s = s.replace(/@font-face\{[^}]*\}/g, m => keep.some(k => m.includes('KaTeX_' + k)) ? m : ''); for (const k of keep) { const d = await b64(`/node_modules/katex/dist/fonts/KaTeX_${k}.woff2`); s = s.replace(new RegExp(`src:url\\(fonts/KaTeX_${k}\\.woff2\\)[^;}]*`), `src:url(${d}) format("woff2")`); } css = s;
}
async function shot(node, w, h, sc, extra) {
  const x = new XMLSerializer().serializeToString(node), svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w * sc}" height="${h * sc}" viewBox="0 0 ${w} ${h}"><foreignObject width="${w}" height="${h}"><div xmlns="http://www.w3.org/1999/xhtml"><style>${css}${extra}</style>${x}</div></foreignObject></svg>`;
  const im = new Image(); im.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg); await im.decode(); const c = canvas(w * sc, h * sc), q = c.getContext('2d', { willReadFrequently: true }); q.drawImage(im, 0, 0); return c;
}
async function build(e) {
  const d = document.createElement('div'), pad = 14, sc = 2; d.style.cssText = `font-size:${e.size}px;color:${C.ink};padding:${pad}px;display:inline-block;white-space:nowrap;line-height:1.2`;
  katex.render(expand(e.src), d, { displayMode: false, throwOnError: true, trust: true, strict: false, macros: { '\\k': '\\htmlClass{k-#1}{#2}' } }); d.querySelectorAll('.katex-mathml').forEach(n => n.remove());
  d.firstChild.style.fontSize = '1em'; document.getElementById('m').append(d); await document.fonts.ready; const b = d.getBoundingClientRect(); e.w = Math.ceil(b.width); e.h = Math.ceil(b.height);
  const names = [...new Set([...d.querySelectorAll('[class*="k-"]')].flatMap(n => [...n.classList].filter(c => c.startsWith('k-')).map(c => c.slice(2))))];
  if (!names.length) e.base = await shot(d, e.w, e.h, sc, ''); else {
    e.base = await shot(d, e.w, e.h, sc, names.map(n => `.k-${n},.k-${n} *{visibility:hidden}`).join(''));
    for (const n of names) e.parts[n] = { im: await shot(d, e.w, e.h, sc, `.katex *{visibility:hidden}.k-${n},.k-${n} *{visibility:visible}` + names.filter(m => m !== n && d.querySelector(`.k-${n} .k-${m}`)).map(m => `.k-${n} .k-${m},.k-${n} .k-${m} *{visibility:hidden}`).join('')) };
  }
  d.remove(); const ink = c => { const D = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let a = 1e9, b = 1e9, x = -1, y = -1; for (let j = 0; j < c.height; j++) for (let i = 0; i < c.width; i++) if (D[(j * c.width + i) * 4 + 3] > 40) { if (i < a) a = i; if (i > x) x = i; if (j < b) b = j; if (j > y) y = j; } return x < 0 ? [0, 0, 0, 0] : [a / sc, b / sc, (x - a + 1) / sc, (y - b + 1) / sc]; };
  let u = names.map(n => e.parts[n].r = ink(e.parts[n].im)); u.push(ink(e.base)); u = u.filter(r => r[2] > 0); const x0 = Math.min(...u.map(r => r[0])), y0 = Math.min(...u.map(r => r[1])); e.ink = [x0, y0, Math.max(...u.map(r => r[0] + r[2])) - x0, Math.max(...u.map(r => r[1] + r[3])) - y0]; e.sc = sc; e.ready = true;
}
const NIL = { ready: false, x: 0, y: 0, w: 1, h: 1, part: () => ({ x: 0, y: 0, w: 1, h: 1, cx: 0, cy: 0 }) };
/* eq(source, x, y, size, options): y is the vertical middle of the ink.
   at: time it writes itself on, d: how long that takes; t1: time it leaves; on: {part: time}; glow: {part: [from, to]}; cut: {part: time} strikes a part out; fade: {part: time} */
function eq(src, x, y, size, o = {}) {
  const key = src + '@' + size; let e = eqs[key]; if (!e) { e = eqs[key] = { src, size, parts: {}, ready: false }; pending.push(e); } if (!e.ready) return NIL;
  const t0 = o.at ?? -1e9, a = (o.a ?? 1) * (o.t1 ? 1 - P(o.t1, .45) : 1), [ix, iy, iw, ih] = e.ink, X = (o.align === 'l' ? x : o.align === 'r' ? x - iw : x - iw / 2) - ix, Y = y - iy - ih / 2, s = e.sc;
  const res = { ready: true, x: X + ix, y: Y + iy, w: iw, h: ih, part: n => { const r = (e.parts[n] || {}).r || e.ink; if (!e.parts[n]) cueErrors.push('no part ' + n + ' in ' + src); return { x: X + r[0], y: Y + r[1], w: r[2], h: r[3], cx: X + r[0] + r[2] / 2, cy: Y + r[1] + r[3] / 2 }; } };
  const seen = t >= t0 || Object.values(o.on || {}).some(k => t >= k); if (a <= .003 || !seen) return res;
  const wipe = p => clamp((p * (iw + 60) + ix) / e.w), im = (c, x2, dy) => { if (x2 > 0) g.drawImage(c, 0, 0, c.width * x2, c.height, X, Y + dy, e.w * x2, e.h); }, d = o.d ?? clamp(iw / 900, .35, 1.1), pr = sine((t - t0) / d);
  pen(a, () => {
    if (t >= t0) im(e.base, wipe(pr), 0);
    for (const n in e.parts) { const tn = (o.on || {})[n], q = e.parts[n], r = q.r; let pa = tn === undefined ? (t >= t0 ? 1 : 0) : P(tn, .4); if (!pa) continue;
      const gl = (o.glow || {})[n], k = gl ? win(gl[0], gl[1], .35) : 0, fd = (o.fade || {})[n]; if (fd !== undefined) pa *= 1 - P(fd, .5); const ct = (o.cut || {})[n]; if (ct !== undefined) pa *= mix(1, .38, P(ct + .25, .4));
      if (k > 0) pen(k * .22, () => { g.fillStyle = C.ink; g.beginPath(); g.roundRect(X + r[0] - 9, Y + r[1] - 9, r[2] + 18, r[3] + 18, 12); g.fill(); });
      pen(pa, () => im(q.im, tn === undefined ? wipe(pr) : 1, tn === undefined ? 0 : (1 - P(tn, .4)) * 12));
      if (ct !== undefined && t > ct) line([[X + r[0] - 6, Y + r[1] + r[3] + 6], [X + r[0] + r[2] + 6, Y + r[1] - 6]], C.bad, 6, { p: Q(ct, .4) });
    }
    if (t >= t0 + d * .6) box('eq ' + src.slice(0, 40), X + ix, Y + iy, iw, ih, size);
  }); return res;
}
