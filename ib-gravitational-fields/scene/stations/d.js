/* Stations 14 to 18: Kepler's second and third laws, weighing the Sun, the geostationary satellite, the whole poster. */
'use strict';

/* ---------- 14. Kepler's second law ---------- */
{
  const c = cues('kepler2'), O = [960, 430];
  ST.kepler2 = {
    rest: () => c('their areas are exactly') + 1,
    draw() {
      const s0 = SC.kepler2.start, t1 = c('watch the planet close') + .5, t2 = c('and now watch it far') + .6, PER = 2 * (t2 - t1), half = Math.PI / 7, yy = c('why does that happen'), inn = c('when the planet is heading'), ot = c('when it is heading outwards'), ci = c('in a circular orbit'), rd = Q(ci - .1, 1.6);
      const e = .6 * (1 - rd), a = mix(500, 370, rd), b = a * Math.sqrt(1 - e * e), S = [O[0] - a * e, O[1]], pos = M => { const E = kepler(M, e); return [O[0] - a * Math.cos(E), O[1] + b * Math.sin(E)]; };
      /* the clock of the orbit: steady while the areas are swept, slowed down to look at the pull */
      const w = TAU / PER, free = x => -half + (x - t1) * w, My = free(yy), up = x => { const n = Math.ceil((My - x) / TAU); return x + n * TAU; }, A1 = up(Math.PI * 1.42) + (up(Math.PI * 1.42) - My < 1 ? TAU : 0), A2 = A1 + Math.PI * .98;
      let M = t < yy ? free(t) : mix(My, A1, Q(yy, inn - yy + .2)) + .045 * Math.max(0, t - inn); if (t > ot - .5) M = mix(A1 + .045 * (ot - .5 - inn), A2, Q(ot - .5, 1.6)) + .045 * Math.max(0, t - ot + .5); if (t > ci - .1) M += (t - ci + .1) ** 2 / (t - ci + 1.6) * .75;
      const [px, py] = pos(M), d = 1e-3, q1 = pos(M - d), q2 = pos(M + d), V = [(q2[0] - q1[0]) / 2 / d, (q2[1] - q1[1]) / 2 / d], vl = Math.hypot(...V), vh = [V[0] / vl, V[1] / vl];
      const sector = (m0, m1, col) => { if (m1 <= m0) return; const p = [S]; for (let i = 0; i <= 60; i++) p.push(pos(mix(m0, m1, i / 60))); poly(p, col); };
      pen(1 - rd, () => { sector(-half, Math.min(half, Math.max(-half, free(t))), '#d98f6a'); sector(Math.PI - half, Math.min(Math.PI + half, Math.max(Math.PI - half, free(t))), '#e2a77a'); });
      ellipse(...O, a, b, C.A, 5, { p: Q(s0 + .2, 1.2), from: Math.PI }); pen(1 - .0, () => line([S, [px, py]], C.ink, 3, { p: P(c('a line from the sun'), .6) * (1 - P(yy - .2)) })); sun(...S, 42);
      const cw = c('short and wide'), cl = c('long and thin'), eq1 = c('their areas are exactly'); pen(1 - P(yy - .2, .4), () => { say('short and wide', 230, 250, cw - .2, { size: 40 }); line([[330, 280], [500, 380]], C.ink, 3, { p: P(cw - .1) }); say('long and thin', 1660, 250, cl - .2, { size: 40 }); line([[1560, 280], [1330, 400]], C.ink, 3, { p: P(cl - .1) }); for (const X of [S[0] - 100, S[0] + 640]) say('A', X, 430, eq1 - .2, { size: 78, weight: 700, color: '#5a2316' }); });
      const vv = c('the planet has to move'), va = P(vv, .5) * (1 - P(yy - .1, .4)) + P(inn - .3, .4), vs = vl / (a / (1 - .6)) ; arrow(px + vh[0] * 30, py + vh[1] * 30, px + vh[0] * (30 + vs * 210), py + vh[1] * (30 + vs * 210), C.v, { w: 11, p: va * (1 - 0) });
      say('fast', 250, 640, c('move fast') + .1, { size: 48, weight: 600, color: C.v, t1: yy - .2 }); say('slow', 1640, 640, c('and slowly') + .1, { size: 48, weight: 600, color: C.v, t1: yy - .2 });
      /* the pull, and the part of it along the path */
      const D = Math.hypot(S[0] - px, S[1] - py), u = [(S[0] - px) / D, (S[1] - py) / D], F = 190, al = (u[0] * vh[0] + u[1] * vh[1]) * F, look = P(c('look at the pull') - .1, .5); arrow(px + u[0] * 30, py + u[1] * 30, px + u[0] * (30 + F), py + u[1] * (30 + F), C.F, { w: 13, p: look });
      const cp = c('gravity pulls partly forwards'), bp = c('gravity pulls partly backwards'), sh = (t > cp && t < ot - .6) ? P(cp, .4) : (t > bp ? P(bp, .4) * (1 - P(ci - .2, .4)) : 0); if (sh > 0) pen(sh, () => { const ex = [px + u[0] * 30 + vh[0] * al, py + u[1] * 30 + vh[1] * al], n = [-vh[1] * 0, 0]; line([[px + u[0] * (30 + F), py + u[1] * (30 + F)], [px + vh[0] * al * 1.0 + u[0] * 30, py + vh[1] * al + u[1] * 30]], C.dim, 3, { dash: [6, 8] }); arrow(px + u[0] * 30, py + u[1] * 30, ...ex, C.ink, { w: 12 }); });
      say('pulled partly forwards: speeding up', 960, 930, c('so it speeds up') - .8, { size: 48, weight: 600, color: C.ink, t1: ot - .4 }); say('pulled partly backwards: slowing down', 960, 930, c('so it slows down') - .8, { size: 48, weight: 600, color: C.ink, t1: ci - .3 });
      const ra = c('at right angles'); if (t > ra) pen(P(ra, .4), () => line([[px + u[0] * 58, py + u[1] * 58], [px + (u[0] + vh[0]) * 58, py + (u[1] + vh[1]) * 58], [px + vh[0] * 58, py + vh[1] * 58]], C.ink, 4)); say('steady speed', 960, 930, c('so the speed never'), { size: 50, weight: 600, color: C.v });
      planet(rd > .5 ? 'earth' : 'mars', px, py, 26, { rot: now * 20 });
      say('A line from the Sun to the planet sweeps out equal areas in equal times.', 960, 975, c('a line from the sun') + .1, { size: 48, t1: yy - .1 });
    }
  };
}

/* ---------- 15. Kepler's third law ---------- */
{
  const c = cues('kepler3'), PL = [['mercury', .387, .2408, 15], ['venus', .723, .6152, 24], ['earth', 1, 1, 25], ['mars', 1.524, 1.881, 19], ['jupiter', 5.203, 11.862, 46], ['saturn', 9.537, 29.447, 38]], NAME = { mercury: 'Mercury', venus: 'Venus', earth: 'Earth', mars: 'Mars', jupiter: 'Jupiter', saturn: 'Saturn' };
  ST.kepler3 = {
    draw() {
      const s0 = SC.kepler3.start, dv = c('we can derive it'), sf = c('start from the orbit'), op = c('in one period'), pi = c('put that in'), rr = c('now rearrange'), ev = c('everything in that'), pt = c('plot it for'), lw = c('the square of the period');
      /* the pattern first: bigger orbit, longer year */
      pen(1 - P(sf - .4, .5), () => { const S = [960, 640]; sun(...S, 34); [['mercury', 95, .387, 11], ['venus', 140, .723, 17], ['earth', 190, 1, 18], ['mars', 255, 1.524, 14]].forEach(([k, r, au, z], i) => { g.strokeStyle = C.dim; g.lineWidth = 2.5; g.beginPath(); g.ellipse(...S, r * 2.4, r * .95, 0, 0, TAU); g.stroke(); const a = -(now - s0) * 1.3 / Math.pow(au, 1.5) + i * 1.7; planet(k, S[0] + 2.4 * r * Math.cos(a), S[1] + .95 * r * Math.sin(a), z, { rot: now * 20 }); });
        eq('\\k{T}{\\T{T}^{2}}\\ \\propto\\ \\k{r}{\\r{r}^{3}}', 960, 200, 150, { at: c('is proportional to'), on: { T: lw, r: c('the cube of the') } }); });
      pen(P(sf - .1, .4) * (1 - P(pt - .4, .5)), () => {
        eq('\\k{v}{\\v{v}^{2}}=\\frac{\\k{G}{G\\,\\M{M}}}{\\k{r}{\\r{r}}}', 330, 210, 100, { at: c('the speed squared') + .5, on: { v: c('the speed squared'), G: c('equals big g'), r: c('over the radius') } }); const cc = c('one circumference'), sp = c('so its speed is');
        eq('\\v{v}=\\frac{\\k{a}{2\\pi\\,\\r{r}}}{\\k{T}{\\T{T}}}', 850, 210, 100, { at: sp, on: { a: c('two pi times'), T: c('divided by the period') } }); const S = [1530, 220]; pen(P(sf + .3, .5), () => { const u = Q(op + .2, 3) * TAU - Math.PI / 2; ring(...S, 145, C.dim, 3); g.strokeStyle = C.v; g.lineWidth = 9; g.beginPath(); g.arc(...S, 145, -Math.PI / 2, u); g.stroke(); sun(...S, 26); line([S, [S[0] + 145 * Math.cos(u), S[1] + 145 * Math.sin(u)]], C.r, 4); planet('earth', S[0] + 145 * Math.cos(u), S[1] + 145 * Math.sin(u), 22, { rot: now * 20 }); });
        eq('\\frac{\\k{a}{4\\pi^{2}\\,\\r{r}^{2}}}{\\k{T}{\\T{T}^{2}}}=\\frac{\\k{G}{G\\,\\M{M}}}{\\k{r}{\\r{r}}}', 960, 520, 104, { at: c('four pi squared') - .1, on: { a: c('four pi squared'), T: c('over period squared'), G: c('equals big g', 2), r: c('over the radius', 2) } });
        const h = eq('\\k{T}{\\T{T}^{2}}=\\k{f}{\\frac{4\\pi^{2}}{G\\,\\M{M}}}\\;\\k{r}{\\r{r}^{3}}', 960, 830, 128, { at: rr + .9, on: { T: c('the period squared equals'), f: c('equals four pi squared'), r: c('all times the radius') }, glow: { f: [ev, c('so the period squared')] } }); say('the same for every planet', 1395, 830, c('the same for every'), { size: 40, align: 'left' }); 
        const fin = c('so the period squared'); eq('\\T{T}^{2}\\propto\\r{r}^{3}', 270, 830, 84, { at: fin });
      });
      /* the graph: real planets, and the axes really zoom out */
      if (t > pt - .3) pen(P(pt, .5), () => {
        const O = [330, 860], z1 = Q(c('zoom out to jupiter') - .1, 1.8), z2 = Q(c('and then to saturn') - .1, 1.6), mx = Math.exp(mix(mix(Math.log(4.2), Math.log(165), z1), Math.log(1000), z2)), Wd = 820, Hd = 690, X = v => O[0] + v / mx * Wd, Y = v => O[1] - v / mx * Hd;
        line([[O[0], O[1] - Hd - 30], O, [O[0] + Wd + 40, O[1]]], C.ink, 5); const step = mx < 12 ? 1 : mx < 60 ? 10 : mx < 300 ? 50 : 250; for (let i = 1; i * step < mx * 1.0; i++) { const v = i * step; line([[X(v), O[1] - 9], [X(v), O[1] + 9]], C.ink, 3); line([[O[0] - 9, Y(v)], [O[0] + 9, Y(v)]], C.ink, 3); if (X(v) - O[0] > 70) { label('' + v, X(v), O[1] + 40, { size: 32 }); label('' + v, O[0] - 24, Y(v), { size: 32, align: 'right' }); } }
        eq('\\r{r}^{3}\\,/\\,\\mathrm{AU}^{3}', O[0] + Wd - 60, O[1] + 100, 50, { at: pt }); eq('\\T{T}^{2}\\,/\\,\\mathrm{years}^{2}', O[0] + 30, O[1] - Hd - 45, 50, { at: pt, align: 'l' }); line([O, [X(mx), Y(mx)]], C.T, 8, { p: Q(c('a straight line') - .1, 1) });
        const cu = [c('mercury'), c('venus'), c('earth', 1), c('mars'), c('zoom out to jupiter') + .8, c('and then to saturn') + .7]; PL.forEach(([k, r, T, z], i) => { const x = X(r ** 3), y = Y(T * T), far = i < 4 ? 1 - .999 * z1 : i === 4 ? 1 - .35 * z2 : 1, s = P(cu[i], .4) * (i < 4 ? mix(1, .3, z1) : 1); if (s > .01 && x < O[0] + Wd + 60) { planet(k, x, y, z * s, { rot: now * 20, q: z }); say(NAME[k], x + z + 18, y + 26, cu[i], { size: 34, align: 'left', a: i < 4 ? 1 - clamp(z1 * 5) : 1 }); } });
        const gr = c('the gradient is'), rn = c('so from the gradient'), bt = c('but only compare'); const h0 = [X(mx * .3), Y(mx * .3)], h1 = [X(mx * .62), Y(mx * .62)]; pen(win(gr, bt - .1, .4), () => line([h0, [h1[0], h0[1]], h1], C.ink, 4, { dash: [8, 8], p: Q(gr, .8) })); eq('\\text{gradient}=\\frac{4\\pi^{2}}{G\\,\\k{M}{\\M{M}}}', 1590, 230, 62, { at: c('the gradient is four') + .3, glow: { M: [rn + .8, bt] } }); eq('\\M{M_{\\text{Sun}}}', 1590, 400, 92, { at: rn + 1 }); 
        const mo = c("you can't put the moon"); pen(P(mo, .4), () => planet('moon', 1500, 640, 44)); cross(1500, 640, 50, L(c('on this line') - .1, c('on this line') + .5)); say('orbits the Earth, not the Sun', 1530, 742, c('because the moon'), { size: 40 }); say('same central body only', 1530, 540, bt + .3, { size: 44, weight: 600 });
      });
    }
  };
}

/* ---------- 16. Weighing the Sun: the station stands next to the big Sun of the poster ---------- */
{
  const c = cues('sun'), S = [1760, 540];
  ST.sun = {
    draw() {
      const s0 = SC.sun.start, a = Math.PI + .05 - (now - s0) * .0022, R = 1530, ex = S[0] + R * Math.cos(a), ey = S[1] + R * Math.sin(a), rd = c("the earth's orbit has a radius"), T = c('the period is one year'), res = c('that gives two');
      pen(.6, () => { g.strokeStyle = C.ink; g.lineWidth = 3; g.setLineDash([4, 13]); g.beginPath(); g.arc(...S, R, Math.PI - .4, Math.PI + .4); g.stroke(); g.setLineDash([]); }); planet('earth', ex, ey, 44, { rot: now * 20 });
      const q = Q(rd, 1.1), k0 = 52 / R, k1 = 1 - 520 / R, on = k => [mix(ex, S[0], k), mix(ey, S[1], k)], qq = mix(k0, 1, q); if (q > 0) { line([on(k0), on(Math.min(qq, k1))], C.r, 6); if (qq > k1) line([on(k1), on(qq)], '#1c4f7d', 6); } disc(...S, 15 * P(rd + .9), '#1c4f7d');
      eq('\\k{M}{\\M{M}}=\\frac{\\k{a}{4\\pi^{2}}\\,\\k{r}{\\r{r}^{3}}}{\\k{G}{G}\\,\\k{T}{\\T{T}^{2}}}', 690, 260, 124, { at: c('rearrange for') + .6, on: { M: c('for the mass'), a: c('four pi squared'), r: c('times the radius cubed'), G: c('over big g'), T: c('times the period squared') } });
      eq('\\r{r}=1.5\\times10^{11}\\ \\mathrm{m}', 420, 690, 68, { at: c('one point five') - .3 }); eq('\\T{T}=3.16\\times10^{7}\\ \\mathrm{s}', 930, 690, 68, { at: c('three point one six') - .3 }); eq('\\M{M_{\\text{Sun}}}=2.0\\times10^{30}\\ \\mathrm{kg}', 670, 830, 104, { at: res });
      say('the mass in the middle, not the mass going round', 640, 975, c('an orbit tells you') + .3, { size: 46, weight: 600 }); const nv = c("the earth's own mass"); pen(win(nv, c('an orbit tells you') + 3), () => { ring(ex, ey, 66, C.M, 5, { p: Q(nv, .6) }); }); eq('\\M{m}\\,?', ex + 130 * 0 + 10, ey - 112, 64, { at: nv, t1: c('an orbit tells you') });
      const mid = c('of the thing in the middle'); pen(P(mid, .5), () => { g.strokeStyle = '#1c4f3d'; g.lineWidth = 0; }); eq('\\textcolor{#17404f}{M}', 1560, 380, 120, { at: mid });
    }
  };
}

/* ---------- 17. A satellite that stays still ---------- */
{
  const c = cues('geo'), E = [540, 520], R = 68, ro = R * 42.2 / 6.37;
  ST.geo = {
    draw() {
      const s0 = SC.geo.start, sp = (now - s0) * TAU / 24, a = -.5 - sp, x = E[0] + ro * Math.cos(a), y = E[1] + ro * Math.sin(a), px = E[0] + R * Math.cos(a), py = E[1] + R * Math.sin(a), st = c('some satellites stay'), dy = c('the period must be'), xR = 1440;
      ring(...E, ro, C.ink, 3, { dash: [4, 13], p: Q(s0 + .3, 1.6) }); planet('earth', ...E, R, { rot: 90 + sp * 180 / Math.PI + 57, tilt: -90 }); say('seen from above the North Pole', 540, 1015, s0 + 1, { size: 34, color: C.dim, italic: true });
      pen(P(st, .5), () => { line([[px, py], [x, y]], C.v, 4, { dash: [8, 10], p: P(c('above the same point'), .7) }); disc(px, py, 11, C.v); satellite(x, y, .95, a + Math.PI / 2); });
      const hi = c('so how high'), tr = c('but that is measured'), ta = c('take away the radius'), n = (p, q) => [E[0] + p * Math.cos(q), E[1] + p * Math.sin(q)], b = a + .16; pen(P(c('the radius is four'), .4), () => { const q = a - .22, A = n(0, q), B = n(ro, q); span(...A, ...mixp(A, B, Q(c('the radius is four'), .8)), C.r, { w: 5 }); }); pen(P(ta, .4), () => { const A = n(R, b), B = n(ro, b); span(...A, ...mixp(A, B, Q(ta + .5, .8)), C.A, { w: 5 }); });
      eq('\\k{r}{\\r{r}^{3}}=\\frac{\\k{G}{G}\\,\\k{M}{\\M{M}}\\,\\k{T}{\\T{T}^{2}}}{\\k{p}{4\\pi^{2}}}', xR, 150, 88, { at: c('big g') - .4, on: { r: c('for the radius cubed'), G: c('big g'), M: c("times the earth's mass"), T: c('times the period squared'), p: c('over four pi') } });
      eq('\\T{T}=1\\ \\text{day}\\k{s}{\\;=\\;86\\,400\\ \\mathrm{s}}', xR, 320, 64, { at: dy + .3, on: { s: c('is eighty six') } }); eq('\\r{r}^{3}=7.5\\times10^{22}\\ \\mathrm{m^{3}}', xR, 430, 64, { at: c('seven point five') - .4 }); eq('\\r{r}=4.2\\times10^{7}\\ \\mathrm{m}', xR, 540, 72, { at: c('the radius is four') });
      eq('\\text{height}=\\r{r}-\\r{R}\\k{h}{\\;\\approx\\;36\\,000\\ \\mathrm{km}}', xR, 660, 68, { at: ta, on: { h: c('the height is') } }); const ck = c('one circumference'); eq('\\v{v}=\\frac{2\\pi\\,\\r{r}}{\\T{T}}\\k{s}{\\;=\\;3.1\\ \\mathrm{km\\,s^{-1}}}', 1302, 815, 56, { at: ck, on: { s: c('three point one') - .2 } }); eq('\\v{v}=\\sqrt{\\frac{G\\M{M}}{\\r{r}}}', 1752, 815, 52, { at: c('the orbit equation') }); 
      say('slower than the station, because it is further out', xR, 965, c('that is slower'), { size: 40, weight: 600, color: C.v });
    }
  };
}
const mixp = (A, B, p) => [mix(A[0], B[0], p), mix(A[1], B[1], p)];

/* ---------- 18. The whole poster ---------- */
{
  const c = cues('recap');
  ST.recap = {
    world: true,
    cam() { const m = c('and the moon') - .5, p = io((now - m) / 3.4), F = PLACE.falling; return { x: mix(0, F[0], io(p * 1.15)), y: mix(0, F[1], io(p * 1.15)), z: Math.exp(mix(Math.log(POSTER.z), 0, p)) }; },
    draw() {
      const s0 = SC.recap.start, T = c('and the moon') - .4; t = now; pen(1 - P(T + 1.4, .8), () => {
        const a = P(c('the whole story$') + .2, 1); label('GRAVITATIONAL FIELDS', 0, -1420, { size: 560, weight: 700, a, track: 30 }); label('IB Physics, topic D.1', 0, -960, { size: 230, weight: 400, a: P(c('the whole story$') + .9, 1), color: C.A });
        const y = 1330, s = 300; eq('\\F{F}=G\\frac{\\M{m_1}\\M{m_2}}{\\r{r}^{2}}', -2900, y, s, { at: c('and the pull falls') }); eq('\\g{g}=\\frac{\\F{F}}{\\M{m}}', -950, y, s, { at: c('divide that force') + .2 }); eq('\\v{v}^{2}=\\frac{G\\M{M}}{\\r{r}}', 900, y, s, { at: c('and you have orbits') - .8 }); eq('\\T{T}^{2}\\propto\\r{r}^{3}', 2900, y, s, { at: c("kepler's third") }); });
    }
  };
}
