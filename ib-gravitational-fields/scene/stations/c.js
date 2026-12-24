/* Stations 9 to 13: the graph, between two bodies, looking back, orbits, Kepler's first law. */
'use strict';

/* ---------- 9. Field strength against distance ---------- */
{
  const c = cues('graph'), O = [270, 850], u = 250, k = 600 / 9.81, X = r => O[0] + r * u, Y = v => O[1] - v * k;
  ST.graph = {
    rest: () => c('it never reaches zero$'),
    draw() {
      const s0 = SC.graph.start, pl = c('you can compare planets'), dim = 1 - Q(pl - .1, .8);
      pen(dim, () => {
        g.save(); g.beginPath(); g.rect(-60, 0, 2000, O[1]); g.clip(); planet('earth', O[0], O[1], u, { rot: -now * 2 }); g.restore();
        line([[O[0], O[1]], [1840, O[1]]], C.ink, 5, { p: Q(s0 + .3, 1) }); line([[O[0], O[1]], [O[0], 150]], C.ink, 5, { p: Q(s0 + .3, 1) }); eq('\\g{g}\\,/\\,\\mathrm{N\\,kg^{-1}}', O[0] + 24, 128, 48, { at: s0 + .8, align: 'l' }); say('distance from the centre', 1840, O[1] + 118, c('distance from the centre'), { size: 38, color: C.r, align: 'right', t1: c('be careful') - .2 });
        for (let i = 1; i <= 6; i++) { line([[X(i), O[1] - 11], [X(i), O[1] + 11]], C.ink, 4, { p: P(s0 + .8 + i * .08) }); eq('\\r{' + (i > 1 ? i : '') + 'R}', X(i), O[1] + 48, 46, { at: s0 + .8 + i * .08 }); }
        const pts = []; for (let r = 1; r <= 6.2; r += .02) pts.push([X(r), Y(9.81 / r / r)]); const w = [c('at the surface'), c('at two earth radii'), c('at three earth radii'), c('the curve falls quickly'), c('it never reaches')], q = t < w[3] ? .0 : Q(w[3], 2.6); line(pts, C.g, 9, { p: q });
        [[1, '9.81', w[0]], [2, '\\frac14', w[1], c('it is a quarter')], [3, '\\frac19', w[2], c('it is a ninth')]].forEach(([r, s, t0, t2]) => { const y = Y(9.81 / r / r); line([[X(r), O[1]], [X(r), y]], C.dim, 3, { dash: [4, 10], p: Q(t0, .5) }); disc(X(r), y, 15 * P(t0 + .4), C.g); eq('\\g{' + s + '}', X(r) + 34, y - (r > 1 ? 66 : 18), 56, { at: t2 || c('nine point eight one'), align: 'l' }); });
        say('never quite zero', 1600, 720, w[4], { size: 42, color: C.g }); const b = c('two earth radii', 2), h = c('is only one earth radius'); span(X(0), O[1] + 100, X(2), O[1] + 100, C.r, { p: Q(b, .6), w: 5 }); say('2R from the centre', X(2) + 26, O[1] + 100, b + .3, { size: 38, color: C.r, align: 'left' }); span(X(1), O[1] + 158, X(2), O[1] + 158, C.A, { p: Q(h, .5), w: 5 }); say('only 1R above the ground', X(2) + 26, O[1] + 158, h + .3, { size: 38, color: C.A, align: 'left' });
      });
      if (t > pl - .2) pen(P(pl + .2, .6), () => { const im = c('imagine a planet'), tm = c('with twice the mass'), tr = c('and twice the radius'), y = 480, m2 = c('the mass doubles'), r2 = c('the radius divides'), h = c('is half of ours'), gr = mix(1, 2, Q(tr, .9)); planet('earth', 300, y, 120, { rot: -now * 4 }); say('Earth', 300, y + 300, pl + .4, { size: 42 });
        pen(P(im, .5), () => { planet('mars', 850, y, 120 * gr, { q: 240 }); }); eq('\\textcolor{#5a2316}{2M}', 850, y, 76, { at: tm }); span(850, y + 270, 850 + 240 * Q(tr + .1, .8), y + 270, C.r); eq('\\r{2R}', 970, y + 318, 60, { at: tr + .5 }); 
        eq('\\g{g}=\\frac{G\\,\\k{m}{\\M{(2M)}}}{\\k{r}{\\r{(2R)}^{2}}}=\\frac{\\k{a}{2}}{\\k{b}{4}}\\,\\k{e}{\\g{g_{\\text{Earth}}}}', 1500, 400, 60, { at: tr + .9, on: { m: m2, r: r2, a: m2 + .5, b: c('by four'), e: c('so the field at its surface') } }); eq('=\\ \\frac12\\,\\g{g_{\\text{Earth}}}', 1500, 620, 84, { at: h - .3 });
        const ar = c('so the field at its surface'); arrow(300, y - 290, 300, y - 130, C.g, { w: 15, p: P(ar) }); arrow(850, y - 330, 850, y - 250, C.g, { w: 15, p: P(ar + .2) }); say('more mass, weaker surface gravity', 960, 960, c('a more massive planet') + .2, { size: 50, weight: 600 }); });
    }
  };
}

/* ---------- 10. Between the Earth and the Moon ---------- */
{
  const c = cues('between'), Y = 300, E = [200, Y], D = 1520, x = u => E[0] + u * D / 10;
  ST.between = {
    rest: () => c('kilometres from the earth$') + .5,
    draw() {
      const s0 = SC.between.start, tv = c('travel from'), bk = c('the earth pulls you'), fw = c('the moon pulls you'), one = c('at one point'), st = c('set the two field'), n9 = c('nine parts to the earth'), u = mix(mix(2, 4.2, Q(tv, 2.2)), 9, io((t - fw - .1) / (one + 1.4 - fw)));
      planet('earth', ...E, 128, { rot: -now * 3 }); planet('moon', x(10), Y, 35); say('Earth', E[0], Y + 162, s0 + .4, { size: 38 }); say('Moon', x(10), Y + 82, s0 + .5, { size: 38 }); line([[x(1), Y], [x(9.7), Y]], C.dim, 2.5, { dash: [2, 14], p: Q(s0 + .4, 1.2) });
      pen(1 - P(tv - .5, .6), () => { for (let j = 0; j < 10; j++) for (let i = 0; i < 20; i++) { const X = 60 + i * 95, Yy = 70 + j * 104, a = (E[0] - X) / 152, b = (Y - Yy) / 152, e = (x(10) - X) / 152, d1 = a * a + b * b, d2 = e * e + b * b; if (d1 < 1.1 || d2 < .12 || (Math.abs(X - E[0]) < 130 && Yy > 380 && Yy < 500) || (Math.abs(X - x(10)) < 90 && Yy > 340 && Yy < 420)) continue; const add = P(s0 + 1.9 + .06 * i, .9), gx = 81 * a / Math.pow(d1, 1.5) + add * e / Math.pow(d2, 1.5), gy = 81 * b / Math.pow(d1, 1.5) + add * b / Math.pow(d2, 1.5), m = Math.hypot(gx, gy), l = clamp(30 + 17 * Math.log(m), 20, 82), p = P(s0 + .3 + Math.sqrt(d1) * .12, .6); pen(p * .85, () => arrow(X - gx / m * l / 2, Yy - gy / m * l / 2, X + gx / m * l / 2, Yy + gy / m * l / 2, C.g, { w: 7 })); } });
      const px = x(u), gE = Math.min(330, 62 * 81 / u / u), gM = 62 / (10 - u) ** 2; pen(P(tv - .2, .5), () => { arrow(px - 24, Y, px - 24 - gE, Y, C.g, { w: 13, p: P(bk - .1) }); arrow(px + 24, Y, px + 24 + gM, Y, C.g, { w: 13, p: P(fw) }); disc(px, Y, 17, C.A); shade(px, Y, 17); });
      eq('\\g{g_{\\text{Earth}}}', px - 24 - Math.min(gE, 200) / 2 - 24, Y - 66, 48, { at: bk + .2, t1: st - .1 }); eq('\\g{g_{\\text{Moon}}}', px + 80, Y - 66, 48, { at: fw + .5, t1: st - .1 });
      const z = c('the resultant field is zero'); pen(win(z, st + 1), () => ring(x(9), Y, 44, C.ink, 5, { p: Q(z, .5) })); eq('\\g{g}=0', x(9), Y - 130, 64, { at: z, t1: 1e8 }); const no = c('and remember'), rr = c('both fields are still'); pen(P(rr, .4), () => ring(x(9), Y, 94, C.g, 5, { p: Q(rr, .6) }));
      /* the resultant field, traced as the probe travels */
      pen(1 - P(st - .3, .5), () => { const y0 = 930, f = v => y0 - Math.abs(81 / v / v - 1 / (10 - v) ** 2) * 15.5, ax = Q(tv - .4, 1); line([[x(1.6), 590], [x(1.6), y0], [x(10), y0]], C.ink, 4, { p: ax }); say('resultant field strength', x(5.8), y0 + 46, tv, { size: 38, color: C.g }); if (t > tv) { const p = []; for (let v = 2; v < u; v += .04) p.push([x(v), f(v)]); p.push([px, f(u)]); line(p, C.g, 7); line([[px, Y + 30], [px, f(u) - 12]], C.dim, 3, { dash: [3, 12] }); disc(px, f(u), 13, C.A); } });
      /* the algebra */
      const y = 700, G = c('big g cancels'), r1 = c('the squares of the distances'), r2 = c('the distances themselves'), ck = 1 - P(n9 + 5.4, .5) * 0; pen(ck, () => { eq('\\frac{\\k{a}{G}\\,\\k{M}{\\M{M_{\\text{Earth}}}}}{\\k{r}{\\r{r_{\\text{E}}}^{2}}}=\\frac{\\k{b}{G}\\,\\k{m}{\\M{M_{\\text{Moon}}}}}{\\k{s}{\\r{r_{\\text{M}}}^{2}}}', 345, y, 62, { at: st, on: { M: c("the earth's mass"), r: c('over its distance'), m: c("the moon's mass"), s: c('over its distance', 2), a: c("the earth's mass") - .2, b: c("the moon's mass") - .2 }, cut: { a: G, b: G + .2 } });
        eq('\\frac{\\r{r_{\\text{E}}}^{2}}{\\r{r_{\\text{M}}}^{2}}=\\frac{\\M{M_{\\text{Earth}}}}{\\M{M_{\\text{Moon}}}}=\\k{n}{81}', 985, y, 62, { at: c('the earth has eighty') - .2, on: { n: c('have a ratio of eighty') } }); eq('\\frac{\\r{r_{\\text{E}}}}{\\r{r_{\\text{M}}}}=\\k{n}{9}', 1580, y, 62, { at: r2 - .3, on: { n: c('a ratio of nine') } }); });
      /* ten equal parts */
      const q1 = Q(n9, .9), q2 = Q(c('and one part to'), .4), yb = Y + 222; pen(P(n9 - .1, .3), () => { for (let i = 0; i < 9; i++) if (q1 * 9 > i) { g.fillStyle = i % 2 ? '#5aa6da' : C.r; g.fillRect(x(i) + 1, yb - 11, (D / 10 - 2) * Math.min(1, q1 * 9 - i), 22); } g.fillStyle = C.T; g.fillRect(x(9) + 1, yb - 11, (D / 10 - 2) * q2, 22); }); say('9 parts', x(5), yb + 48, n9 + .4, { size: 42, color: C.r, weight: 600 }); say('1 part', x(9.5), yb + 48, c('and one part to') + .2, { size: 42, color: C.T, weight: 600 });
      eq('\\r{r_{\\text{E}}}=\\k{a}{0.9\\times3.84\\times10^{8}\\ \\mathrm{m}}\\k{b}{\\;=\\;3.46\\times10^{8}\\ \\mathrm{m}}', 960, 890, 72, { at: c('so the point is nine') - .1, on: { a: c('nine tenths'), b: c('about three hundred and forty') } }); say('equal and opposite, so they cancel', 960, 985, c('they cancel out') - .4, { size: 44, color: C.g, weight: 600 });
    }
  };
}

/* ---------- 11. Looking back: the camera flies over the stations again ---------- */
{
  const c = cues('lookback');
  ST.lookback = {
    world: true,
    cam() { const p = n => PLACE[n], K = [[SC.lookback.start, 3700, 1500, .3], [c("newton's law"), ...p('law'), .8], [c('divide by the small'), ...p('field'), .8], [c('measure every distance'), ...p('pointmass'), .8], [c('and when there are'), ...p('between'), .8], [c("now let's set") - .2, 0, 2100, .3]]; let q = K[0]; for (let i = 1; i < K.length; i++) { const p0 = io((now - K[i][0] + .9) / 1.9); if (p0 <= 0) break; const dz = i === 1 || i === 5 ? 0 : .45 * Math.sin(Math.PI * p0); q = [0, mix(q[1], K[i][1], p0), mix(q[2], K[i][2], p0), Math.exp(mix(Math.log(q[3]), Math.log(K[i][3]), p0) - dz)]; } return { x: q[1], y: q[2], z: q[3] }; }
  };
}

/* ---------- 12. Gravity holds the orbit ---------- */
{
  const c = cues('orbit'), E = [520, 520], r1 = 290, r2 = 440;
  ST.orbit = {
    draw() {
      const s0 = SC.orbit.start, cf = c('needs a centripetal force'), og = c('the only force is gravity'), wr = c('so gravity is'), big = c('and a bigger radius'), wn = c('there is one thing to watch'), a = -.9 - (now - s0) * TAU / 15, X = E[0] + r1 * Math.cos(a), Y = E[1] + r1 * Math.sin(a), tan = (ang, L0) => [Math.sin(ang) * L0, -Math.cos(ang) * L0];
      planet('earth', ...E, 112, { rot: now * 4 }); ring(...E, r1, C.ink, 3, { dash: [4, 13], p: Q(s0 + .3, 1.4) });
      const ns = c('but there is no string'), nw = win(ns - .1, og - .2, .3); pen(nw, () => { line([[X, Y], E], C.ink, 4, { dash: [9, 9] }); planet('earth', ...E, 112, { rot: now * 4 }); cross(mix(X, E[0], .32), mix(Y, E[1], .32), 26, L(ns + .3, ns + .8)); });
      pull(X, Y, ...E, 130, C.F, { from: 26, w: 13, p: P(cf, .5) * (1 - nw) }); const [vx, vy] = tan(a, 130), [ox, oy] = tan(a, 34); arrow(X + ox, Y + oy, X + ox + vx, Y + oy + vy, C.v, { w: 11, p: P(s0 + 1.6) * (1 - P(ns - .1)) + P(c('we are left with'), .5) * (1 - P(wn - .1)) });
      satellite(X, Y, .85, a + Math.PI / 2); say('gravity', 1430, 130, og + .5, { size: 64, weight: 600, color: C.F, t1: wr + .1 });
      const sp = c('a lost spanner'); pen(P(sp, .5), () => { const b = a + 1.3; spanner(E[0] + r1 * Math.cos(b), E[1] + r1 * Math.sin(b), .8, b); const [px, py] = tan(b, 108), [qx, qy] = tan(b, 30); pen(1 - P(wn - .1), () => arrow(E[0] + r1 * Math.cos(b) + qx, E[1] + r1 * Math.sin(b) + qy, E[0] + r1 * Math.cos(b) + qx + px, E[1] + r1 * Math.sin(b) + qy + py, C.v, { w: 9 })); });
      pen(P(big, .6), () => { ring(...E, r2, C.r, 3, { dash: [4, 13], p: Q(big, 1.2) }); const b = 2.2 - (now - big) * TAU / 15 * Math.pow(r1 / r2, 1.5), x = E[0] + r2 * Math.cos(b), y = E[1] + r2 * Math.sin(b), k = Math.sqrt(r1 / r2), [px, py] = tan(b, 130 * k), [qx, qy] = tan(b, 34); satellite(x, y, .85, b + Math.PI / 2); pull(x, y, ...E, 130 * (r1 / r2) ** 2, C.F, { from: 26, w: 11, p: P(c('further out gravity')) }); pen(1 - P(wn - .1), () => arrow(x + qx, y + qy, x + qx + px, y + qy + py, C.v, { w: 11 })); });
      const xR = 1440, m = c("the satellite's mass cancels"), r = c('one radius cancels'), b2 = c('big g', 2); pen(1 - P(wn, .5) * .0, () => {
        eq('\\frac{\\k{G}{G}\\,\\k{M}{\\M{M}}\\,\\k{m}{\\M{m}}}{\\k{r}{\\r{r}^{2}}}=\\frac{\\k{n}{\\M{m}}\\,\\k{v}{\\v{v}^{2}}}{\\k{s}{\\r{r}}}', xR, 220, 104, { at: wr + 2, on: { G: c('big g'), M: c("times the planet's mass"), m: c("times the satellite's mass"), r: c('over the radius squared'), n: c("equals the satellite's"), v: c('times its speed'), s: c('over the radius', 2) }, cut: { m, n: m + .3, s: r }, glow: { r: [r, r + 1.2] } });
        const left = c('we are left with'); eq('\\k{v}{\\v{v}^{2}}=\\frac{\\k{G}{G\\,\\M{M}}}{\\k{r}{\\r{r}}}', xR, 510, 116, { at: left + .4, on: { v: left + .3, G: b2, r: c('over the radius', 3) }, glow: { r: [big, c('further out gravity')] } });
        say('no satellite mass in it', xR, 692, c("doesn't depend on"), { size: 44, color: C.M, t1: big - .1 }); say('further out, slower', xR, 692, c('means a slower speed') - .2, { size: 44, color: C.r, weight: 600 }); eq('\\text{station:}\\ \\ \\v{v}=7.7\\ \\mathrm{km\\,s^{-1}}', xR, 795, 68, { at: c('for the space station') + .3 }); });
      const nd = c("don't draw an extra"); say('extra centripetal force', xR, 900, nd, { size: 46, color: C.dim }); cross(xR, 900, 34, L(nd + 1.1, nd + 1.7)); say('one arrow: gravity', xR, 980, c('there is only one arrow'), { size: 50, weight: 600, color: C.F });
    }
  };
}

/* ---------- 13. Kepler's first law ---------- */
/* a planet on an ellipse round a focus, at mean anomaly M: Kepler's equation, solved by Newton's method */
function kepler(M, e) { let E = M; for (let i = 0; i < 12; i++) E -= (E - e * Math.sin(E) - M) / (1 - e * Math.cos(E)); return E; }
function ellipse(x, y, a, b, color, w, o = {}) { const p = []; for (let i = 0; i <= 160; i++) { const q = (o.from || 0) + i / 160 * TAU; p.push([x + a * Math.cos(q), y + b * Math.sin(q)]); } line(p, color, w, o); }
{
  const c = cues('kepler1'), O = [960, 450];
  ST.kepler1 = {
    draw() {
      const s0 = SC.kepler1.start, ev = c('every planet moves'), an = c('an ellipse has two'), pin = c('pin the two ends'), dr = c('and the pencil draws'), so = c('the sun sits'), oth = c('at the other focus'), tg = c('bring the two foci'), re = c('real planets'), cal = c('we can treat'), rd = Q(tg, 2.4), e = mix(.6, .017, rd), a = mix(475, 370, rd), b = a * Math.sqrt(1 - e * e), f = a * e, F1 = [O[0] - f, O[1]], F2 = [O[0] + f, O[1]];
      const hide = 1 - win(an - .1, so - .1, .5), M = (now - s0) * TAU / 11, Ec = kepler(M, e), px = O[0] - a * Math.cos(Ec), py = O[1] + b * Math.sin(Ec);
      /* Kepler's measurements: sight lines from the moving Earth to Mars, one dot each time, then the curve that fits them */
      const obs = 1 - P(ev - .3, .6), wE = (now - s0) * TAU / 5.85 + 1, eX = F1[0] - 100 * Math.cos(wE), eY = F1[1] + 100 * Math.sin(wE); pen(P(s0 + .5, .5) * obs, () => { ring(...F1, 100, C.dim, 2.5, { dash: [3, 10] }); const k = ((now - s0) / .5) % 1; pen(.25 + .75 * (1 - k), () => line([[eX, eY], [px, py]], C.g, 3)); planet('earth', eX, eY, 15, { rot: now * 20 }); say('Earth', F1[0], F1[1] + 146, s0 + .8, { size: 34 }); });
      for (let i = 1; i <= 22; i++) { const q = kepler(i / 22 * TAU, .6), ti = s0 + i * .5; pen(P(ti, .2) * (1 - P(ev + 1.6, .8)), () => { disc(O[0] - 475 * Math.cos(q), O[1] + 380 * Math.sin(q), 9, C.A); if (P(ti, .6) < .98) ring(O[0] - 475 * Math.cos(q), O[1] + 380 * Math.sin(q), 9 + 34 * P(ti, .6), C.A, 3 * (1 - P(ti, .6))); }); } say('Johannes Kepler', 960, 960, c('johannes kepler'), { size: 54, weight: 600, t1: ev - .2 });
      pen(.28 * (1 - hide), () => ellipse(...O, a, b, C.A, 3));
      pen(hide, () => ellipse(...O, a, b, C.A, 5, { p: Q(ev, 1.6), from: Math.PI })); 
      pen(P(s0 + .3, .5) * hide, () => sun(...F1, 46)); pen(P(s0 + .5, .5) * hide, () => planet(rd > .5 ? 'earth' : 'mars', px, py, 26, { rot: now * 20 }));
      say('Every planet moves in an ellipse, with the Sun at one focus.', 960, 960, ev + .3, { size: 48, weight: 500, t1: re - .2 });
      /* two pins, a string and a pencil */
      pen(1 - hide, () => { const u = Q(dr - .5, 3.6) * TAU - 2.2, X = O[0] + a * Math.cos(u), Y = O[1] + b * Math.sin(u), pts = []; for (let i = 0; i <= 160; i++) { const q = -2.2 + (u + 2.2) * i / 160; pts.push([O[0] + a * Math.cos(q), O[1] + b * Math.sin(q)]); } if (u > -2.19) line(pts, C.A, 5); 
        pen(P(pin + .4, .5), () => { line([F1, [X, Y], F2], C.ink, 4); const w = P(c('with a pencil') - .2, .4); if (w > 0) pen(w, () => at(X, Y, 1, Math.atan2(Y - O[1], X - O[0]) - Math.PI / 2 + .35, () => { poly([[0, 0], [9, 24], [9, 104], [-9, 104], [-9, 24]], '#ffc145'); poly([[0, 0], [9, 24], [-9, 24]], '#f3dfae'); poly([[0, 0], [3.4, 9], [-3.4, 9]], '#23272e'); })); }); });
      const fo = c('called foci'); for (const F of [F1, F2]) pen(1 - rd, () => { const on = P(an + .8) * (F === F1 ? 1 - P(so - .2, .3) : 1); disc(...F, 15 * on, C.v); if (on > .5) for (const d of [0, .9]) { const q = (t - an - 1 - d) / 1.3; if (q > 0 && q < 1) ring(...F, 15 + 60 * out(q), C.v, 5 * (1 - q)); } }); pen(1 - rd, () => { say('focus', F1[0], F1[1] + 62, fo, { size: 40, color: C.v, t1: so }); say('focus', F2[0], F2[1] + 62, fo + .1, { size: 40, color: C.v, t1: so }); ring(...F2, 34, C.ink, 4, { p: Q(oth, .6) }); say('nothing here', F2[0], F2[1] + 74, c('there is nothing') - .1, { size: 38 }); const nc = c('not at the centre'); cross(...O, 26, L(nc, nc + .6)); say('centre', O[0], O[1] - 58, nc, { size: 38, color: C.dim, t1: oth + .6 }); });
      const nr = c("the earth's orbit"); pen(P(nr, .5), () => { ring(...O, a, C.ink, 3, { dash: [3, 12] }); }); say("the Earth's real orbit, and a perfect circle", 960, 960, nr, { size: 46, t1: cal - .4 }); say('for calculations, orbits are circles', 960, 960, cal, { size: 50, weight: 600 });
    }
  };
}
