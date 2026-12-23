/* art.js: the things in the pictures, drawn like a screen-printed space poster: flat colour, coarse print dots for the shadows. */
'use strict';
let land = null;
const shadeMemo = {};
/* the shadow side of a ball: solid navy at the edge, breaking up into dots towards the light (light comes from the upper left) */
function shadeSprite(R) {
  if (shadeMemo[R]) return shadeMemo[R]; const n = R * 2 + 4, c = canvas(n, n), x = c.getContext('2d'), im = x.createImageData(n, n), rand = rng(R * 31 + 5), cell = R > 40 ? 2 : 1, m = Math.ceil(n / cell), nz = new Float32Array(m * m).map(rand), l = [-.55, -.58, .6];
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const a = (i + .5 - n / 2) / R, b = (j + .5 - n / 2) / R, q = a * a + b * b; if (q > 1) continue; const s = a * l[0] + b * l[1] + Math.sqrt(1 - q) * l[2], z = nz[(j / cell | 0) * m + (i / cell | 0)], k = (j * n + i) * 4;
    const d = clamp((.62 - s) / .75), e = clamp((R - Math.sqrt(q) * R)); let al = 0; if (z < d * d * 1.25) al = s < .05 ? .62 : .5; if (s < -.12) al = .62; if (al) { im.data[k] = 9; im.data[k + 1] = 24; im.data[k + 2] = 38; im.data[k + 3] = 255 * al * e; }
    else if (s > .9 && z > 1 - (s - .9) * 4) { im.data[k] = 255; im.data[k + 1] = 246; im.data[k + 2] = 220; im.data[k + 3] = 110 * e; }
  } x.putImageData(im, 0, 0); return shadeMemo[R] = c;
}
const bucket = r => Math.max(6, Math.round(Math.pow(1.25, Math.round(Math.log(r) / Math.log(1.25)))));
function shade(x, y, r, q) { const s = shadeSprite(bucket(Math.min(q || r, 1200))), R = (s.width - 4) / 2, k = r / R; g.drawImage(s, x - s.width / 2 * k, y - s.height / 2 * k, s.width * k, s.height * k); }
const craters = (() => { const R = rng(77), o = []; for (let i = 0; i < 26; i++) { const a = R() * TAU, d = Math.sqrt(R()) * .88; o.push([Math.cos(a) * d, Math.sin(a) * d, .04 + R() * R() * .16]); } return o; })();
const FLAT = { moon: '#d8cfb6', mercury: '#b8a28a', venus: '#ecc781', mars: '#dd6a40', jupiter: '#e0b083', saturn: '#e6c88e', ball: '#6fcaa4', ball2: '#4fae9a', rock: '#c9a27c' };
/* planet(kind, x, y, r, {rot: longitude in degrees, tilt, q: radius the dots are made for (when r is animated)}) */
function planet(kind, x, y, r, o = {}) {
  if (r <= .5) return;
  if (kind === 'earth') {
    disc(x, y, r, '#2b8796'); if (land) { const pr = d3.geoOrthographic().scale(r).translate([x, y]).rotate([o.rot || 0, o.tilt ?? -18]).clipAngle(90).precision(r > 200 ? .4 : 1), pa = d3.geoPath(pr, g); g.fillStyle = '#d9d69a'; g.beginPath(); pa(land); g.fill(); }
  } else {
    disc(x, y, r, FLAT[kind]); g.save(); g.beginPath(); g.arc(x, y, r, 0, TAU); g.clip();
    if (kind === 'moon' || kind === 'mercury') for (const [a, b, c] of craters) { disc(x + a * r, y + b * r, c * r, kind === 'moon' ? '#bdb398' : '#9c8872'); disc(x + (a + c * .18) * r, y + (b + c * .18) * r, c * r * .8, kind === 'moon' ? '#cdc3a9' : '#ab967e'); }
    if (kind === 'jupiter' || kind === 'saturn') for (const [a, b, c] of [[-.62, .16, '#c98d62'], [-.2, .2, '#c58255'], [.22, .1, '#f0cfa2'], [.45, .18, '#c98d62']]) { g.fillStyle = kind === 'saturn' ? ['#d3ae6f', '#f1d9a5'][+(a > .1 && a < .3)] : c; g.fillRect(x - r, y + a * r, 2 * r, b * r); }
    if (kind === 'jupiter') { g.fillStyle = '#b75a3c'; g.beginPath(); g.ellipse(x + r * .3, y + r * .34, r * .2, r * .11, 0, 0, TAU); g.fill(); }
    g.restore();
  } if (!o.flat) shade(x, y, r, o.q);
  if (kind === 'saturn') { g.strokeStyle = '#f3dfae'; g.lineWidth = r * .16; g.beginPath(); g.ellipse(x, y, r * 1.9, r * .5, -.25, -.25, Math.PI + .25); g.stroke(); }
}
function sun(x, y, r, glow = 1) { pen(glow, () => { for (const [k, a] of [[1.55, .1], [1.34, .16], [1.16, .26]]) pen(a, () => disc(x, y, r * k, '#ff9a3c')); }); disc(x, y, r, '#ffb53a'); g.save(); g.beginPath(); g.arc(x, y, r, 0, TAU); g.clip(); disc(x - r * .12, y - r * .14, r * .86, '#ffc85c'); if (r > 60) { g.fillStyle = grain('#ff8a34', .22, 3); g.beginPath(); g.arc(x, y, r, 0, TAU); g.arc(x - r * .12, y - r * .14, r * .78, 0, TAU, true); g.fill(); } g.restore(); }

function apple(x, y, r) { disc(x - r * .34, y, r * .74, '#e8503f'); disc(x + r * .34, y, r * .74, '#e8503f'); disc(x, y + r * .22, r * .72, '#e8503f'); g.fillStyle = '#ff9c86'; g.beginPath(); g.ellipse(x - r * .5, y - r * .22, r * .16, r * .3, .4, 0, TAU); g.fill(); line([[x, y - r * .5], [x + r * .12, y - r * 1.15]], '#6b3f2a', r * .16); g.fillStyle = '#9ccf6a'; g.beginPath(); g.ellipse(x + r * .5, y - r * 1.02, r * .42, r * .18, -.45, 0, TAU); g.fill(); }
function tree(x, y, h) { poly([[x - h * .045, y], [x - h * .025, y - h * .6], [x + h * .025, y - h * .6], [x + h * .045, y]], '#5f3a2c'); for (const [a, b, r] of [[-.2, -.62, .2], [.2, -.64, .2], [0, -.82, .25], [0, -.58, .2]]) disc(x + a * h, y + b * h, r * h, '#4f9468'); for (const [a, b, r] of [[-.24, -.68, .13], [-.04, -.9, .15]]) disc(x + a * h, y + b * h, r * h, '#78b77c'); for (const [a, b] of [[-.1, -.62], [.12, -.8], [.02, -.95]]) disc(x + a * h, y + b * h, h * .022, '#e8503f'); }
function cannon(x, y, s) { at(x, y, s, 0, () => { g.fillStyle = '#23272e'; g.beginPath(); g.roundRect(-20, -11, 46, 18, 8); g.fill(); g.fillStyle = '#ffb53a'; g.fillRect(20, -13, 6, 22); disc(-6, 10, 10, '#8a4a2e'); disc(-6, 10, 4, '#ffd9b8'); }); }
function person(x, y, h, col = C.A, o = {}) { at(x, y, h / 100, o.rot || 0, () => { disc(0, -88, 11, col); g.fillStyle = col; g.beginPath(); g.roundRect(-13, -74, 26, 42, 9); g.fill(); g.strokeStyle = col; g.lineCap = 'round'; g.lineWidth = 9; g.beginPath(); g.moveTo(-6, -36); g.lineTo(-8, -4); g.moveTo(6, -36); g.lineTo(8, -4); g.moveTo(-14, -66); g.lineTo(-20, -40); g.moveTo(14, -66); g.lineTo(20, -40); g.stroke(); }); }
function satellite(x, y, s, r = 0) { at(x, y, s, r, () => { g.fillStyle = '#4b79b8'; g.fillRect(-46, -11, 30, 22); g.fillRect(16, -11, 30, 22); g.strokeStyle = '#bcd6f5'; g.lineWidth = 2; for (const a of [-46, -36, -26, 16, 26, 36]) g.strokeRect(a, -11, 10, 22); g.fillStyle = C.ink; g.fillRect(-14, -14, 28, 28); disc(0, 0, 7, '#ff8a34'); }); }
function iss(x, y, s, r = 0) { at(x, y, s, r, () => { g.fillStyle = C.ink; g.fillRect(-60, -3, 120, 6); g.fillRect(-20, -9, 40, 18); g.fillRect(-7, -24, 14, 48); g.fillStyle = '#e08b3c'; for (const a of [-58, -42, 32, 48]) { g.fillRect(a, -34, 11, 28); g.fillRect(a, 6, 11, 28); } }); }
function spanner(x, y, s, r = 0) { at(x, y, s, r, () => { g.strokeStyle = '#cfd8dc'; g.lineWidth = 9; g.lineCap = 'butt'; g.beginPath(); g.moveTo(-26, 0); g.lineTo(26, 0); g.stroke(); for (const k of [-1, 1]) { g.lineWidth = 7; g.beginPath(); g.arc(k * 34, 0, 10, k > 0 ? .8 : .8 + Math.PI, (k > 0 ? .8 : .8 + Math.PI) + TAU - 1.6 - .0); g.stroke(); } }); }
function hammer(x, y, s) { at(x, y, s, 0, () => { g.fillStyle = '#b9794a'; g.fillRect(-6, -10, 12, 92); g.fillStyle = '#aab6bd'; g.beginPath(); g.roundRect(-40, -34, 80, 30, 5); g.fill(); g.fillStyle = '#7f8c94'; g.fillRect(-40, -12, 80, 8); }); }
function feather(x, y, s, r = 0) { at(x, y, s, r, () => { g.fillStyle = C.ink; g.beginPath(); g.moveTo(0, 62); g.bezierCurveTo(-34, 30, -30, -30, 6, -62); g.bezierCurveTo(30, -22, 30, 26, 0, 62); g.fill(); line([[0, 84], [2, 20], [6, -50]], '#b9a98a', 4); for (let i = 0; i < 5; i++) line([[1, 40 - i * 18], [-17, 26 - i * 18]], '#d8c9a5', 2.5); }); }
function astronaut(x, y, s, r = 0) { at(x, y, s, r, () => { g.strokeStyle = C.ink; g.lineCap = 'round'; g.lineWidth = 21; g.beginPath(); g.moveTo(-14, 22); g.lineTo(-30, 62); g.moveTo(14, 22); g.lineTo(36, 54); g.moveTo(-22, -14); g.lineTo(-54, -34); g.moveTo(22, -14); g.lineTo(56, 4); g.stroke(); g.fillStyle = '#c9bf9f'; g.beginPath(); g.roundRect(-34, -30, 68, 56, 14); g.fill(); g.fillStyle = C.ink; g.beginPath(); g.roundRect(-27, -32, 54, 66, 18); g.fill(); disc(0, -54, 29, C.ink); g.fillStyle = '#23424e'; g.beginPath(); g.roundRect(-20, -68, 40, 28, 13); g.fill(); g.fillStyle = '#ff8a34'; g.fillRect(-12, -8, 24, 13); }); }
