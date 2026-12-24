/* Stations 5 to 8: point masses, the field, the Earth's surface, field lines. */
'use strict';

/* ---------- 5. When is a planet a point? ---------- */
{
  const c = cues('pointmass'), E = [520, 480], R = 270, X = 1290;
  /* the Earth cut into pieces: rings and wedges, each with its own small shift when it breaks apart */
  const bits = (() => { const o = [], R0 = rng(9); for (let i = 0; i < 5; i++) { const n = [1, 6, 11, 16, 21][i]; for (let j = 0; j < n; j++) o.push({ a: i ? i - .5 : 0, b: i + .5, u: j / n * TAU, v: (j + 1) / n * TAU, k: R0() }); } return o; })();
  ST.pointmass = {
    rest: () => c('never from the surface$'),
    draw() {
      const s0 = SC.pointmass.start, br = c('break the earth into'), nt = c('newton found'), un = c('for a uniform sphere'), ms = c('this means we always'), q2 = c('so when can we'), mk = c('and here is the most'), as = Q(c('if all the mass'), .9), gone = 1 - P(q2 - .4, .6);
      pen(gone, () => {
        const op = Q(br, .9) * (1 - Q(un + .2, 1)), sh = 1 - as; pen(1 - op, () => planet('earth', ...E, R, { rot: -now * 1.5 }));
        const w0 = c('is between two points'); pen(win(w0, c('some of it is right') - .3), () => { disc(700, 130, 13, C.M); disc(1220, 130, 13, C.M); span(722, 130, 1198, 130, C.r, { p: Q(w0, .6), tick: 0 }); eq('\\r{r}', 960, 82, 64, { at: w0 + .4 }); });
        pen(op, () => { for (const b of bits) { const m = (b.u + b.v) / 2, d = (b.a + b.b) / 2 * R / 4.5, x = E[0] + Math.cos(m) * d * .16 * op, y = E[1] + Math.sin(m) * d * .16 * op; g.beginPath(); if (b.a === 0) g.arc(x, y, R / 9, 0, TAU); else { g.arc(x, y, b.b * R / 4.5 - 2, b.u + .006, b.v - .006); g.arc(x, y, b.a * R / 4.5 + 2, b.v - .006, b.u + .006, true); } g.closePath(); g.fillStyle = ['#2f7d72', '#3c9484', '#4aa892', '#2b8796'][b.k * 4 | 0]; g.fill(); } });
        apple(X, E[1], 34);
        /* which distance? */
        const w1 = c('the distance in this law'), w2 = c('right under your feet'), w3 = c('the far side'), w4 = c('so which distance'), dq = 1 - P(br - .2, .4); pen(dq, () => { span(E[0] + R, E[1] - 60, X, E[1] - 60, C.r, { p: Q(w2, .6) }); span(E[0] - R, E[1] + 60, X, E[1] + 60, C.r, { p: Q(w3, .8) }); disc(E[0] + R, E[1] - 60, 9 * P(w2), C.r); disc(E[0] - R, E[1] + 60, 9 * P(w3), C.r); });
        eq('\\r{r}=\\,?', X + 180, E[1], 84, { at: w4, t1: br - .2 }); 
        /* near pieces pull hard, far pieces weakly, side pieces cancel in pairs */
        const nr = c('the near pieces'), fr = c('the far pieces'), sd = c('and the pieces on either side'), cn = c('cancel in pairs'), sc = 1.36e7; pen(op, () => {
          const F = (px, py, t0, col = C.F, k = 1) => { const dx = X - px, dy = E[1] - py, d2 = dx * dx + dy * dy, d = Math.sqrt(d2), len = sc * 3.1 / d2 * k; const p = P(t0, .5); disc(px, py, 10 * p, C.ink); arrow(X - 40, E[1] + (py - E[1]) * .12, X - 40 - dx / d * len * p, E[1] + (py - E[1]) * .12 - (E[1] - py) / d * len * p, col, { w: 9 }); };
          line([[E[0] + 250, E[1]], [X - 40, E[1]]], C.F, 14, { dash: [2, 22], p: P(nr, .5) }); arrow(X - 44, E[1], X - 44 - 190 * P(nr), E[1], C.F, { w: 18 }); disc(E[0] + 262, E[1], 15 * P(nr), C.F); say('strong', E[0] + 420, E[1] - 52, nr + .3, { size: 40, color: C.F, t1: sd - .2 });
          pen(1 - P(sd - .1, .4), () => { arrow(X - 44, E[1] + 70, X - 44 - 62 * P(fr), E[1] + 70, C.F, { w: 9 }); disc(E[0] - 262, E[1] + 20, 15 * P(fr), C.F); line([[E[0] - 262, E[1] + 20], [X - 110, E[1] + 70]], C.F, 3, { dash: [2, 16], p: P(fr, .7) }); say('weak', X - 80, E[1] + 124, fr + .3, { size: 40, color: C.F }); });
          const go = Math.max(0, t - cn - .5), th = Math.PI / 2 - .62 * (1 - Math.cos(go * 1.15)) / 2 * 2 * clamp(go) + .5 * Math.sin(go * 1.15) * 0; for (const k of [-1, 1]) { const px = E[0] + 262 * Math.cos(th), py = E[1] + k * 262 * Math.sin(th), a = Math.atan2(py - E[1], px - X), L0 = 150 * ((X - E[0]) ** 2 + 262 ** 2) / ((X - px) ** 2 + (py - E[1]) ** 2), tx = X - 44 + Math.cos(a) * L0, ty = E[1] + k * 16 + Math.sin(a) * L0; disc(px, py, 15 * P(sd), C.F); line([[px, py], [X - 44, E[1] + k * 16]], C.F, 3, { dash: [2, 16], p: P(sd, .7) }); arrow(X - 44, E[1] + k * 16, X - 44 + (tx - X + 44) * P(sd + .3), E[1] + k * 16 + (ty - E[1] - k * 16) * P(sd + .3), C.F, { w: 10 }); const sp = c('partly sideways'); pen(1 - P(cn + .5, .5) * .5, () => arrow(tx, E[1] + k * 16, tx, ty, k * 1 > 0 ? C.T : C.T, { w: 9, p: P(sp) })); }
          say('these cancel', 1050, E[1] + 190, cn, { size: 40, color: C.T });
        });
        /* everything at the centre */
        if (as > 0) { pen(as * .62, () => disc(...E, R + 1, '#17405a')); for (let i = 0; i < 24; i++) { const a = i / 24 * TAU, d = mix(R, 26, as); pen(1 - as * .9, () => arrow(E[0] + Math.cos(a) * (d + 60), E[1] + Math.sin(a) * (d + 60), E[0] + Math.cos(a) * d, E[1] + Math.sin(a) * d, C.M, { w: 6 })); } disc(...E, 24 * as, C.M); ring(...E, R, C.M, 3, { dash: [6, 12] }); }
        const tot = c('the total pull'); pen(P(tot, .4), () => arrow(X - 48, E[1], X - 48 - 230, E[1], C.F, { w: 18, p: P(tot) }));
        span(E[0], E[1] + 330, X, E[1] + 330, C.r, { p: Q(c('distance from the centre') - .1, .8), w: 5 }); eq('\\r{r}', (E[0] + X) / 2, E[1] + 384, 72, { at: c('distance from the centre') + .4 }); const ns = c('never from the surface'); pen(P(ns, .3), () => { span(E[0] + R, E[1] - 330, X, E[1] - 330, C.dim, { p: Q(ns, .5) }); cross((E[0] + R + X) / 2, E[1] - 330, 30, L(ns + .4, ns + 1)); });
        for (const [x, y, t0] of [[E[0], 1, ms + .4], [X, 1, ms + .8]]) line([[x, E[1] + (x === X ? 60 : 30)], [x, E[1] + 330]], C.r, 3, { dash: [3, 10], p: P(t0, .5) });
      });
      /* two conditions */
      const c1 = c('either it is a uniform'), c2 = c('or its size is'); pen(win(q2, mk - .3, .5), () => { say('when does it count as a point mass?', 960, 130, q2 + .1, { size: 56, weight: 600 }); pen(1 - P(c1 - .5, .4), () => { const k = Q(q2 + 1, 2), r = 270 * Math.pow(.055, k); planet('earth', 960, 560, r, { rot: -now * 8, q: 270 }); pen(k, () => disc(960, 560, 15, C.M)); ring(960, 560, 270, C.dim, 3, { dash: [6, 12], p: Q(q2 + 1, .8) }); });
        pen(P(c1, .5), () => { disc(480, 470, 170, '#3c9484'); g.fillStyle = grain('#2c6f69', .3, 5); g.beginPath(); g.arc(480, 470, 170, 0, TAU); g.fill(); disc(480, 470, 12, C.M); }); pen(P(c('and we are outside'), .4), () => { apple(800, 470, 26); span(480, 700, 800, 700, C.r, { p: Q(c('and we are outside'), .6) }); }); say('a uniform sphere, seen from outside', 520, 830, c1 + .4, { size: 42 });
        pen(P(c2, .5), () => { disc(1230, 470, 26, '#c9a27c'); poly([[1206, 460], [1222, 440], [1246, 446], [1258, 470], [1244, 494], [1214, 490]], '#c9a27c'); disc(1690, 470, 34, C.M); shade(1690, 470, 34); }); span(1230, 560, 1690, 560, C.r, { p: Q(c('compared with the distance'), .7) }); say('tiny compared with the distance', 1460, 830, c2 + .4, { size: 42 }); });
      /* height is not distance */
      if (t > mk - .3) pen(P(mk, .6), () => { const e = [960, 1330], Rr = 800, h = 400 / 6370 * Rr * 2.2, st = c('a satellite at a height'), sy = e[1] - Rr - h, add = c('you have to add'); planet('earth', ...e, Rr, { rot: -now * .6 }); pen(.66 * P(add - .2, .6), () => disc(...e, Rr + 1, '#0f3a4e')); disc(960, 1078, 0, C.r);
        satellite(960, sy, 1, 0); span(860, e[1] - Rr, 860, sy, C.r, { p: P(st + .3) }); eq('\\r{h}=400\\ \\mathrm{km}', 820, (sy + e[1] - Rr) / 2 - 4, 60, { at: c('four hundred kilometres'), align: 'r' });
        span(960, e[1] - Rr, 960, 1100, C.r, { p: Q(add, .9), tick: 13 }); eq('\\r{R}=6370\\ \\mathrm{km}', 1000, 760, 64, { at: c('six thousand three hundred'), align: 'l' }); say('height', 1100, 200, mk + 2.4, { size: 58, weight: 600, align: 'left', a: 1 - .6 * P(add) }); const nh = c('instead of distance'); cross(1184, 204, 46, L(nh, nh + .6) * (1 - 0)); eq('\\r{r}=\\r{R}+\\r{h}', 1100, 340, 84, { at: add + .3, align: 'l' }); eq('=6770\\ \\mathrm{km}', 1420, 340, 66, { at: c('six thousand three hundred') + 2.4, align: 'l' }); });
    }
  };
}

/* ---------- 6. From force to field ---------- */
{
  const c = cues('field'), E = [430, 480], R = 150;
  const spots = (() => { const o = []; for (let k = 0; k < 4; k++) { const r = 235 + k * 118, n = 10 + k * 6; for (let i = 0; i < n; i++) { const a = (i + k * .5) / n * TAU, x = E[0] + r * Math.cos(a), y = E[1] + r * Math.sin(a); if (x > 40 && x < 1010 && y > 50 && y < 960 && !(x > 780 && y > 210 && y < 330)) o.push([x, y, r]); } } return o; })();
  ST.field = {
    rest: () => c('from its centre$') + 1,
    draw() {
      const s0 = SC.field.start, tk = c('take the apple away'), fd = c('there is a gravitational field'), ts = c('we place a small'), bg = c('but a bigger test'), dv = c('we divide the force'), df = c('that is gravitational field'), nw = c('now put'), mn = c('on the moon a hammer'), un = c('it also explains'), sh = 0, T1 = [900, 300];
      const main = 1 - P(mn - .5, .6); pen(main, () => {
        planet('earth', ...E, R, { rot: -now * 4 }); pen(1 - P(tk + .3, .8), () => { apple(...T1, 34); pull(...T1, ...E, 130, C.F, { from: 44 }); }); 
        pen(win(c('is there still something'), fd - .1), () => ring(...T1, 52, C.dim, 4, { dash: [7, 9] }));
        for (const [x, y, r] of spots) { const p = P(fd + (r - 235) / 480, .6) * (1 - .55 * P(ts - .3)); pen(p, () => { const [a, b] = toward(x, y, ...E, 92 * (200 / r) ** 2 + 6); arrow(x, y, a, b, C.g, { w: 8 }); }); }
        say('gravitational field', 1130, 150, fd + .3, { size: 56, weight: 600, color: C.g, align: 'left', t1: ts - .2 }); say('a region where a mass feels a force', 1130, 226, c('a region of space'), { size: 40, align: 'left', t1: ts - .2 });
        /* one place, two test masses: twice the mass, twice the force, same ratio */
        const T2 = [T1[0] - 40, T1[1] + 0], big = Q(bg, .6), small = c('it has to be small'), en = P(ts, .5) * (1 - 0); pen(en, () => { pull(...T2, ...E, 100 * (1 + big), C.F, { from: 24 + 8 * big, w: 13 }); planet('ball', ...T2, 20 + 8 * big, { q: 24 }); ring(...T2, 44, C.ink, 4, { p: win(small, small + 2.2) }); });
        eq('\\M{m}', T2[0] + 62, T2[1] - 30, 60, { at: ts + .2, t1: bg }); eq('\\M{2m}', T2[0] + 82, T2[1] - 30, 60, { at: bg + .3 }); eq('\\F{F}', T2[0] - 150, T2[1] - 44, 60, { at: c('see how hard'), t1: bg }); eq('\\F{2F}', T2[0] - 170, T2[1] - 54, 60, { at: c('bigger force') });
        const xR = 1440; eq('\\g{g}=\\frac{\\k{F}{\\F{F}}}{\\k{m}{\\M{m}}}', xR, 250, 100, { at: dv, on: { F: dv, m: c('by the test mass') }, glow: { F: [c('the force per unit'), c('per unit mass')], m: [c('per unit mass'), c('experienced by')] } });
        ['the force per unit mass', 'experienced by a small point mass', 'placed at that point'].forEach((s, i) => say(s, xR, 450 + i * 62, [c('the force per unit'), c('experienced by'), c('placed at that point')][i], { size: 46, weight: 500, t1: nw - .3 })); say('gravitational field strength', xR, 86, df + .3, { size: 44, weight: 600, color: C.g });
        eq('\\frac{\\F{F}}{\\M{m}}=\\frac{\\F{2F}}{\\M{2m}}', xR, 540, 84, { at: c('by the test mass') + .3, t1: c('the force per unit') - .3 });
        /* the derivation */
        const cx = c('and it cancels'), lf = c('what is left depends'); eq('\\g{g}=\\frac{1}{\\k{b}{\\M{m}}}\\cdot\\k{G}{G}\\,\\frac{\\k{M}{\\M{M}}\\,\\k{a}{\\M{m}}}{\\k{r}{\\r{r}^{2}}}', xR, 520, 88, { at: nw + .2, on: { G: c('big g'), M: c("times the planet's mass"), a: c('times the test mass'), r: c('over the distance squared'), b: c('divide by the test mass') }, cut: { a: cx, b: cx + .3 } });
        const res = eq('\\g{g}=G\\,\\frac{\\k{M}{\\M{M}}}{\\k{r}{\\r{r}^{2}}}', xR, 815, 116, { at: lf - .9, glow: { M: [c('only on the planet'), c('and on how far')], r: [c('and on how far'), c('from its centre$')] } }); const bx = P(c('from its centre'), .5); pen(bx, () => { g.strokeStyle = C.g; g.lineWidth = 5; g.beginPath(); g.roundRect(res.x - 44, res.y - 30, res.w + 88, res.h + 60, 26); g.stroke(); });
      });
      /* hammer and feather on the Moon, falling at the Moon's real 1.62 m/s2 (1 m = 330 px) */
      if (t > mn - .5) pen(P(mn - .3, .7) * (1 - P(c('a newton per kilogram') - .7, .5)), () => { const gy = 830, f0 = c('hit the ground') - 1.05, hh = 480, h2 = c('the hammer is pulled harder') + .2, up = io((t - h2) / 1), sl = clamp((t - h2 - 1.3) / 4.3) ** 2, y = t < h2 ? Math.min(gy, gy - hh + .5 * 1.62 * 330 * 1.6 * Math.max(0, t - f0) ** 2) : gy - hh * up * (1 - sl), hx = 700, fx = 1120; planet('moon', 960, gy + 2290, 2300, { flat: true }); g.fillStyle = grain('#8f866f', .16, 8); g.beginPath(); g.arc(960, gy + 2330, 2300, 0, TAU); g.fill();
        hammer(hx, y - 80, 1.1); feather(fx, y - 92, 1.05); const hd = c('the hammer is pulled harder'), hv = c('but it is harder'); arrow(hx + 90, y - 205, hx + 90, y, C.F, { w: 17, p: P(hd) }); arrow(fx + 80, y - 120, fx + 80, y - 80, C.F, { w: 9, p: P(hd + .3) }); say('more force', hx - 90, 440, hd + .2, { size: 44, color: C.F, align: 'right' }); say('more mass', hx - 90, 510, hv, { size: 44, color: C.M, align: 'right' }); say('same acceleration', 910, 74, c('the same acceleration') + 0, { size: 54, weight: 600, color: C.g }); });
      /* the units */
      pen(P(un, .4), () => { eq('\\k{a}{1\\ \\frac{\\F{\\mathrm{N}}}{\\M{\\mathrm{kg}}}}\\k{b}{\\;=\\;1\\ \\frac{\\mathrm{kg}\\ \\mathrm{m\\,s^{-2}}}{\\mathrm{kg}}}\\k{c}{\\;=\\;\\g{1\\ \\mathrm{m\\,s^{-2}}}}', 960, 500, 110, { at: 1e8, on: { a: c('a newton per kilogram'), b: c('is the same as') - .1, c: c('a metre per second') } }); });
    }
  };
}

/* ---------- 7. The surface, and the space station ---------- */
{
  const c = cues('surface'), e = [520, 600], R = 340, h = R * 400 / 6370;
  ST.surface = {
    rest: () => c('that is almost ninety') + 2,
    cam() { const a = io((t - c('now climb to') + .1) / 2.2) * (1 - io((t - c('so why do') + .3) / 2)); return { x: mix(0, -250, a), y: mix(0, -170, a), z: mix(1, 1.32, a) }; },
    draw() {
      const s0 = SC.surface.start, cl = c('now climb to'), wy = c('so why do'); const early = 1 - P(wy - .3, .6);
      pen(early, () => { planet('earth', ...e, R, { rot: -now * 2, q: 420 }); 
        const zz = P(cl - .2, .5); pen(1 - zz, () => { eq('\\M{M}=5.97\\times10^{24}\\ \\mathrm{kg}', 1420, 170, 66, { at: c('five point nine seven') - .2 }); eq('\\r{R}=6.37\\times10^{6}\\ \\mathrm{m}', 1420, 280, 66, { at: c('six point three seven') - .2 }); span(...e, e[0] + R, e[1], C.r, { p: Q(c('the radius is'), .7), w: 6 }); 
          eq('\\g{g}=\\k{G}{G}\\,\\frac{\\k{M}{\\M{M}}}{\\k{r}{\\r{R}^{2}}}', 1420, 480, 100, { at: c('big g') - .3, on: { G: c('big g'), M: c('times the mass'), r: c('divided by the radius') } }); eq('=\\ \\g{9.81}\\ \\mathrm{N\\,kg^{-1}}', 1420, 720, 100, { at: c('gives nine') }); });
        /* the station, height to scale */
        const w = -Math.PI / 2 + .1 + Math.sin(0) + (now - cl) * .012, ix = e[0] + (R + h) * Math.cos(w), iy = e[1] + (R + h) * Math.sin(w); pen(P(cl, .6), () => { pen(.7, () => ring(...e, R + h, C.ink, 2.5, { dash: [3, 9], p: Q(cl + .2, 1.6) })); iss(ix, iy, .34, w + Math.PI / 2); });
        say('400 km up', e[0] - 130, 108, c('four hundred kilometres'), { size: 36, color: C.r, align: 'right' }); const pc = c('six percent further'); span(e[0], e[1], e[0], e[1] - R - h, C.r, { p: Q(c('measured from the centre'), .8) }); say('only 6% further out', e[0] - 130, 162, pc - .3, { size: 36, color: C.r, align: 'right' });
        const b0 = c('so the field strength'), by = 560, bh = 34; pen(P(cl + .4, .5), () => { const col = (x, v, t0, s, n) => { const H1 = v * bh * Q(t0, .9); g.fillStyle = C.g; g.fillRect(x, by - H1, 120, H1); g.fillStyle = grain('#c98a1e', .35, 4); g.fillRect(x + 78, by - H1, 42, H1); say(s, x + 60, by - v * bh - 32, t0 + .5, { size: 38, color: C.g, weight: 600 }); say(n, x + 60, by + 36, t0, { size: 32 }); }; col(930, 9.81, cl + .6, '9.81', 'ground'); col(1110, 8.69, b0 + .4, '8.7', 'station'); line([[915, by], [1245, by]], C.ink, 4); say('N/kg', 1262, by - 100, b0 + .6, { size: 32, align: 'left', color: C.g }); say('almost 90%', 1080, by + 92, c('almost ninety'), { size: 40, weight: 600, color: C.g }); });
      });
      /* free fall together */
      if (t > wy - .4) pen(P(wy - .1, .7), () => { const E2 = [960, 1500], R2 = 760, fr = c('are falling together'), nm = c('it is not because'); planet('earth', ...E2, R2, { rot: -now * 2 }); const a = -.42 + .84 * L(wy - .4, SC.surface.end + 1), ro = 1130, x = E2[0] + ro * Math.sin(a), y = E2[1] - ro * Math.cos(a); pen(.7, () => { g.strokeStyle = C.ink; g.lineWidth = 3; g.setLineDash([4, 14]); g.beginPath(); g.arc(...E2, ro, -Math.PI / 2 - .8, -Math.PI / 2 + .8); g.stroke(); g.setLineDash([]); });
        at(x, y, 1, a, () => { g.fillStyle = '#17364a'; g.beginPath(); g.roundRect(-250, -150, 500, 290, 44); g.fill(); g.strokeStyle = C.ink; g.lineWidth = 9; g.stroke(); g.fillStyle = '#e08b3c'; for (const k of [-1, 1]) { g.fillRect(k * 262 - (k < 0 ? 150 : 0), -70, 150, 56); g.fillRect(k * 262 - (k < 0 ? 150 : 0), 8, 150, 56); } astronaut(-90 + 12 * Math.sin(now * .7), 4 + 9 * Math.sin(now * .9), .95, -.2 + .12 * Math.sin(now * .5)); apple(110 + 10 * Math.sin(now * .6 + 1), -46 + 10 * Math.sin(now * .8 + 2), 24);
          arrow(-90, 70, -90, 70 + 150, C.g, { w: 13, p: P(fr) }); arrow(110, 0, 110, 150, C.g, { w: 13, p: P(fr + .2) }); arrow(0, 146, 0, 296, C.g, { w: 13, p: P(fr + .4) }); });
        say('all falling, with the same acceleration', 960, 90, c('with the same acceleration') - .2, { size: 48, weight: 600, color: C.g, t1: c('nothing presses') - .2 }); say('free fall', 960, 90, c('they are in free fall') + .3, { size: 60, weight: 700, color: C.g }); say('no contact forces, so they feel weightless', 960, 90, c('nothing presses'), { size: 48, weight: 600, t1: c('they are in free fall') - .1 }); });
    }
  };
}

/* ---------- 8. Field lines ---------- */
{
  const c = cues('lines'), E = [960, 540], R = 120;
  ST.lines = {
    margin: 200, rest: () => c('far out they spread') + 2,
    draw() {
      const s0 = SC.lines.start, wl = c('with field lines'), ea = c('each line shows'), rd = c('every line points'), hw = c('and this is where'), zm = c('now zoom in'), sk = c('when you sketch'), N = 16, sh = Q(hw - .1, 1.2), cx = mix(E[0], 560, sh), cy = 520;
      const z = Q(zm, 4.2), late = 1 - P(sk - .4, .6);
      if (z < 1) pen(1 - clamp((z - .9) * 10), () => { const k = Math.exp(Math.log(520) * z), r = R * k, x = mix(cx, 960, Math.min(1, z * 2)), y = mix(cy, 760 + r, z), P0 = z > 0 ? 1 - clamp((z - .35) * 4) : 1;
        /* the lines run in from far away and stop at the surface */
        for (let i = 0; i < N; i++) { const a = i / N * TAU - Math.PI / 2, T0 = i === 3 ? wl + .1 : i === 13 ? ea + .1 : i === 6 ? ea + 1 : i === 10 ? ea + 1.8 : rd - .5 + i * .07, p = clamp((t - T0) / 1.25) ** 2, r2 = R * 3.55 * k; if (!p) continue; const far = [x + Math.cos(a) * r2, y + Math.sin(a) * r2], near = [x + Math.cos(a) * r, y + Math.sin(a) * r]; pen(P0, () => { line([far, near], C.g, 5, { p }); const m = mix(r2, r, .42), q = mix(r2, r, .5); if (p > .6) tip(x + Math.cos(a) * m, y + Math.sin(a) * m, a + Math.PI); if (p < 1) { const hx = mix(far[0], near[0], p), hy = mix(far[1], near[1], p); pull(hx, hy, x, y, 74, C.F, { from: 18, w: 11 }); planet('ball', hx, hy, 15); } }); }
        /* now and then a small mass falls along a line, faster and faster */
        if (t > rd + 2.2) pen(P0, () => { for (let j = 0; j < 4; j++) { const T = (t - rd - 2.2 - j * .8) / 3.2; if (T < 0) continue; const i = [1, 9, 5, 14, 11, 3, 7, 15, 2, 12][(Math.floor(T) * 4 + j) % 10], f = Math.min(1, (T % 1) / .62) ** 2, a = i / N * TAU - Math.PI / 2, d = mix(R * 3.55, R + 12, f) * k, q = T % 1; pen(clamp(q * 12) * clamp((.68 - q) * 16), () => planet('ball', x + Math.cos(a) * d, y + Math.sin(a) * d, 13)); } });
        planet('earth', x, y, r, { rot: -now * 2 * (1 - z), flat: true }); pen(P0, () => shade(x, y, r, Math.min(r, 700))); });
      if (z > .35 && late > 0) pen(clamp((z - .4) * 3) * late, () => { const k = Math.exp(Math.log(520) * z), r = R * k, x = 960, y = mix(cy, 760 + r, z); if (z > .62) { pen(clamp((z - .62) * 6), () => { poly([[-200, 760], [2200, 760], [2200, 1300], [-200, 1300]].map(([a, b]) => [a, b + (1 - z) * 0]), '#2f6a55'); g.fillStyle = grain('#245343', .3, 6); g.fillRect(-200, 820, 2400, 460); tree(300, 768, 190); person(520, 768, 120, C.A); }); }
        /* neighbouring lines, a fixed spacing on the screen, straightening as the zoom goes on */
        for (let i = -8; i <= 8; i++) { const a = i * 118 / r, L1 = r + 570; line([[x + Math.sin(a) * L1, y - Math.cos(a) * L1], [x + Math.sin(a) * r, y - Math.cos(a) * r]], C.g, 5); const m = r + 300; tip(x + Math.sin(a) * m, y - Math.cos(a) * m, a + Math.PI / 2); }
        const tb = c('this is a uniform field') + .2; if (t > tb) { const PB = 2.7, n = Math.floor((t - tb) / PB), v = Math.min(1, ((t - tb) % PB) / 2), at0 = v => [575 + 900 * v, 655 - 4 * 340 * v * (1 - v) + 105 * v * v]; for (let i = 0; i <= 10; i++) if (i / 10 <= v) disc(...at0(i / 10), 6, C.A); const [bx, by] = at0(v); arrow(bx, by + 18, bx, by + 118, C.F, { w: 12, p: v < 1 ? 1 : 0 }); disc(bx, by, 19, '#e8503f'); shade(bx, by, 19); } });
      const nz = 1 - P(zm - .1, .5); pen(nz, () => {
        pen(1 - sh, () => { 
          say('radial field', 1500, 190, c('this is called a radial'), { size: 58, weight: 600, color: C.g }); const st = c('close in'), wk = c('far out'); pen(win(st, hw - .3), () => ring(...E, 172, C.ink, 5, { dash: [10, 10], p: Q(st, .7) })); pen(win(wk, hw - .3), () => ring(...E, 392, C.ink, 5, { dash: [10, 10], p: Q(wk, .8) })); say('crowded: strong', 1420, 380, c('so the field is strong') - .6, { size: 46, align: 'left' }); line([[1406, 384], [1112, 452]], C.ink, 3, { p: P(c('so the field is strong') - .6) }); say('spread out: weak', 1420, 720, c('so the field is weak') - .6, { size: 46, align: 'left' }); line([[1410, 722], [1322, 694]], C.ink, 3, { p: P(c('so the field is weak') - .6) }); });
        /* same lines, four times the area */
        pen(sh, () => { const s1 = c('every sphere around'), db = c('double the radius'), f4 = c('four times the area'), r1 = 190; ring(cx, cy, r1, C.r, 5, { p: Q(s1, .8) }); ring(cx, cy, r1 * 2, C.r, 5, { p: Q(db, .9) }); span(cx, cy, cx + r1 * Math.cos(-.2), cy + r1 * Math.sin(-.2), C.r, { p: P(s1 + .4), tick: 0 }); eq('\\r{r}', cx + r1 + 34, cy - 42, 56, { at: s1 + .5 }); eq('\\r{2r}', cx + 2 * r1 + 50, cy - 84, 56, { at: db + .5 });
          const px = 1300, S = 150, y1 = 250, y2 = 560; pen(P(s1 + .3, .5), () => { g.fillStyle = '#2f6f9c'; g.fillRect(px, y1 - S / 2, S, S); const R0 = rng(21); for (let i = 0; i < 16; i++) disc(px + 22 + (i % 4) * 35, y1 - S / 2 + 22 + (i >> 2) * 35, 7, C.g); }); say('16 lines', px + S + 40, y1 - 24, s1 + .8, { size: 40, align: 'left', color: C.g }); say('area 1', px + S + 40, y1 + 34, s1 + .8, { size: 40, align: 'left', color: C.r });
          pen(P(db + .3, .5), () => { g.fillStyle = '#2f6f9c'; const n = Q(f4 - .2, .8); g.fillRect(px, y2 - S / 2 + 0, S * (1 + n), S * (1 + n)); g.strokeStyle = C.night; g.lineWidth = 4; if (n > .95) { g.beginPath(); g.moveTo(px + S, y2 - S / 2); g.lineTo(px + S, y2 + 1.5 * S); g.moveTo(px, y2 + S / 2); g.lineTo(px + 2 * S, y2 + S / 2); g.stroke(); } const sp = Q(c('the same lines are spread'), 1); pen(P(c('the same lines are spread') - .2, .4), () => { for (let i = 0; i < 16; i++) disc(px + mix(22, 37, sp) + (i % 4) * mix(35, 75, sp), y2 - S / 2 + mix(22, 37, sp) + (i >> 2) * mix(35, 75, sp), 7, C.g); }); });
          say('area 4', px + 2 * S + 40, y2 + 34, f4, { size: 40, align: 'left', color: C.r }); say('16 lines', px + 2 * S + 40, y2 + 92, c('the same lines are spread'), { size: 40, align: 'left', color: C.g }); eq('\\g{g}\\ \\to\\ \\frac{\\g{g}}{4}', px + 170, 900, 84, { at: c('a quarter as strong') - .4 }); }); });
      say('uniform field', 960, 120, c('this is a uniform field') + .2, { size: 58, weight: 600, color: C.g, t1: sk - .4 }); eq('\\g{g}=9.81\\ \\mathrm{N\\,kg^{-1}}\\ \\text{everywhere here}', 960, 930, 60, { at: c('treat the field strength'), t1: sk - .4 });
      /* three rules for a sketch */
      if (t > sk - .4) pen(P(sk - .1, .6), () => { const a1 = c('the arrows point'), a2 = c('the lines meet'), a3 = c('and they never cross'), y = 430; [[340, a1], [960, a2], [1580, a3]].forEach(([x, t0], k) => { if (k < 2) planet('earth', x, y, 100, { rot: -now * 2 }); pen(P(t0 - .1, .5), () => { if (k < 2) { for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; line([[x + Math.cos(a) * 240, y + Math.sin(a) * 240], [x + Math.cos(a) * 100, y + Math.sin(a) * 100]], C.g, 5); if (k === 0) tip(x + Math.cos(a) * 172, y + Math.sin(a) * 172, a + Math.PI, C.g, 34); else { const n = [Math.cos(a), Math.sin(a)], q = [-n[1], n[0]], p = (u, v) => [x + n[0] * (100 + u) + q[0] * v, y + n[1] * (100 + u) + q[1] * v]; line([p(22, 0), p(22, 22), p(0, 22)], C.ink, 4, { p: P(a2 + .6 + i * .03) }); } } } else { line([[x - 190, y - 150], [x + 190, y + 150]], C.g, 5); line([[x + 190, y - 150], [x - 190, y + 150]], C.g, 5); tip(x - 110, y - 87, Math.atan2(150, 190)); tip(x + 110, y - 87, Math.PI - Math.atan2(150, 190)); cross(x, y, 74, L(a3 + .7, a3 + 1.3)); } }); });
        say('towards the mass', 340, 770, a1 + .3, { size: 46 }); say('at right angles', 960, 770, a2 + .8, { size: 46 }); say('never crossing', 1580, 770, a3 + .4, { size: 46 }); });
    }
  };
}
