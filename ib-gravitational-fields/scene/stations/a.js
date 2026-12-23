/* Stations 1 to 5: falling, the Moon test, Newton's law, scaling, point masses.
   Each station draws in its own 1920 x 1080 space. c('phrase') is the moment that phrase is spoken. */
'use strict';
const ST = {}, cues = id => (p, n) => cue(id, p, n), toward = (x, y, X, Y, len) => { const d = Math.hypot(X - x, Y - y) || 1; return [x + (X - x) / d * len, y + (Y - y) / d * len]; };
/* a pull: an arrow from (x, y) towards (X, Y), starting `from` px away from the middle */
function pull(x, y, X, Y, len, color, o = {}) { const [a, b] = toward(x, y, X, Y, o.from || 0), [c, d] = toward(x, y, X, Y, (o.from || 0) + len); arrow(a, b, c, d, color, o); return [c, d]; }

/* ---------- 1. Why doesn't the Moon fall? ---------- */
{
  const c = cues('falling'), E = [960, 600], R = 290, r0 = 380;
  /* cannonballs: the real motion under an inverse square pull, stepped with Runge-Kutta; speed in units of the circular speed */
  const shoot = v0 => { const GM = 1, f = ([x, y, u, v]) => { const d = Math.pow(x * x + y * y, 1.5); return [u, v, -GM * x / d, -GM * y / d]; }, h = TAU / 900; let s = [0, -1, v0, 0]; const o = [[0, -r0]]; for (let i = 0; i < 900; i++) { const k1 = f(s), k2 = f(s.map((a, j) => a + k1[j] * h / 2)), k3 = f(s.map((a, j) => a + k2[j] * h / 2)), k4 = f(s.map((a, j) => a + k3[j] * h)); s = s.map((a, j) => a + h / 6 * (k1[j] + 2 * k2[j] + 2 * k3[j] + k4[j])); if (Math.hypot(s[0], s[1]) * r0 < R) { const q = Math.atan2(s[1], s[0]); o.push([R * Math.cos(q), R * Math.sin(q)]); break; } o.push([s[0] * r0, s[1] * r0]); } return o.map(([x, y]) => [x + E[0], y + E[1]]); };
  const slow = shoot(.62), fast = shoot(.87), full = shoot(1), PER = 7.5;
  ST.falling = {
    cam() { const p = io((t - c('picture a cannon') + .5) / 3.2); return { x: mix(-10, 0, p), y: mix(-282, 0, p), z: Math.exp(mix(Math.log(4), 0, p)) }; }, rest: () => SC.falling.end - .3,
    draw() {
      const zo = io((t - c('picture a cannon') + .5) / 3.2), near = 1 - zo, late = now > SC.recap.start - 2, turn = late ? -.4 + Math.max(0, now - cue('recap', 'and the moon') + 2) * .05 : 0;
      /* the Moon, first in the sky above the tree, then out where it belongs */
      const dr = Q(c('it does'), 3); let mx = mix(1096 - 62 * dr, 1560 - 40 * L(c('picture a cannon'), SC.falling.end), zo), my = mix(186 + 20 * dr * dr, 236, zo) + 0, mr = mix(21, 66, zo); if (late) { const A = Math.atan2(my - E[1], mx - E[0]) - turn, D = Math.hypot(mx - E[0], my - E[1]); mx = E[0] + D * Math.cos(A); my = E[1] + D * Math.sin(A); }
      pen(near * P(c('it does'), .3), () => { line([[1096, 186], [1000, 186]], C.dim, 1.2, { dash: [3, 4], p: Q(c('it does'), 1.2) }); arrow(mx, my, mx, my + 38, C.F, { w: 2.6, p: P(c('it does') + .5) }); });
      pull(mx, my, ...E, 26, C.F, { w: 2.8, from: mr + 4, p: P(c('pulled by') + .2) * near * (1 - P(c('here is the surprise'), .5)) });
      ring(mx, my, mr * 1.22, C.ink, 1.4, { p: Q(c('the moon hangs'), .7) * (1 - P(c('pulled by'), .5)) }); planet('moon', mx, my, mr, { q: 84 });
      planet('earth', ...E, R, { rot: 20 - now * 1.2, flat: true }); pen(near, () => shade(...E, R, 1150)); pen(zo, () => shade(...E, R));
      /* the tree and its apple */
      pen(1 - P(c('picture a cannon') + .8, 1), () => { tree(902, 317, 74); const f0 = c('it falls') + .12, y = Math.min(309.5, 270 + .5 * 210 * Math.max(0, t - f0) ** 2), hit = f0 + Math.sqrt(2 * 39.5 / 210), b = t > hit ? 5 * Math.abs(Math.sin((t - hit) * 9)) * Math.exp(-(t - hit) * 5) : 0; apple(931, y - b, 4.6); if (t < f0) line([[931, 265], [927, 259]], '#6b3f2a', 1); pull(931, y - b, 931, 900, 22, C.F, { w: 2.6, p: P(f0) * (1 - P(c('picture a cannon') - .8)), from: 6 }); });
      /* the mountain and the cannon */
      const mt = Q(c('impossibly tall') - .3, 1.1); if (mt > 0) { const top = mix(R - 4, r0 - 14, mt); poly([[E[0] - 62 * mt, E[1] - R + 7], [E[0] - 26 * mt, E[1] - mix(R, top, .55)], [E[0] - 14 * mt, E[1] - top], [E[0] + 14 * mt, E[1] - top], [E[0] + 24 * mt, E[1] - mix(R, top, .6)], [E[0] + 66 * mt, E[1] - R + 8]], '#7a5a6b'); poly([[E[0] + 2, E[1] - top], [E[0] + 14 * mt, E[1] - top], [E[0] + 24 * mt, E[1] - mix(R, top, .6)], [E[0] + 66 * mt, E[1] - R + 8], [E[0] + 12, E[1] - R]], '#5a4055'); pen(P(c('picture a cannon') + 1), () => cannon(E[0] - 6, E[1] - r0 - 1, .8)); }
      const ball = (pts, k, trail) => { const n = Math.min(pts.length - 1, k), i = Math.floor(n), a = pts[i], b = pts[Math.min(i + 1, pts.length - 1)], q = [mix(a[0], b[0], n - i), mix(a[1], b[1], n - i)]; line([...pts.slice(0, i + 1), q], trail, 4, { dash: [3, 11] }); return q; };
      const shot = (pts, t0, keep) => { if (t < t0) return; const q = ball(pts, (t - t0) / PER * 900, C.ink); disc(...q, 9, '#ffb53a'); const land = t0 + (pts.length - 1) / 900 * PER; if (t > land) pen(1 - P(land, .7), () => ring(...q, 8 + 46 * P(land, .7), C.ink, 4)); };
      pen(1 - .75 * P(c('fire the ball fast enough'), .6), () => { shot(slow, c('fire a ball') + .2); shot(fast, c('fire it faster') + .1); });
      const rd = c('the ground curves away'); pen(win(rd - .3, c('fire the ball fast enough') + .2), () => { line([[E[0], E[1] - R], [E[0] + 400, E[1] - R]], C.dim, 4, { dash: [4, 10], p: Q(rd - .5, .9) }); for (let i = 1; i < 5; i++) { const x = 62 * i, y = E[1] - Math.sqrt(R * R - x * x); arrow(E[0] + x, E[1] - R, E[0] + x, y, C.r, { w: 6, p: P(rd + .3 + i * .12) }); } });
      const t3 = c('fire the ball fast enough') + .25; if (t > t3) {
        const k = (now - t3) / PER, i = (k % 1) * 900, q = ball(full, k < 1 ? i : 900, C.ink), j = Math.floor(i), b = k < 1 ? q : full[j]; pen(P(c('it is still falling'), .5), () => pull(...b, ...E, 74, C.F, { from: 12 }));
        disc(...b, 11, '#ffb53a'); pen(P(c('it is still falling'), .5) * (1 - P(c('that is an orbit') - .1, .3)), () => { const [lx, ly] = toward(...b, ...E, -58); label('still falling', lx + (b[0] > E[0] ? 90 : -90), ly, { size: 40, color: C.F }); });
        say('an orbit', E[0] + 505, E[1] + 40, c('that is an orbit') + .3, { a: late ? 0 : 1, size: 44, weight: 600 });
      }
      /* the apple and the Moon together */
      const sm = c('the apple and the moon'); pen(P(sm, .5) * (late ? 0 : 1), () => { const u = ((now - sm) % 2.2) / 1.5, y = 260 + 330 * Math.min(1, u) ** 2; pen(1 - clamp((u - 1) * 3), () => { apple(300, y, 34); pull(300, y, 300, 2000, 96, C.F, { from: 42 }); }); });
      pull(mx, my, ...E, 110, C.F, { from: mr + 8, p: P(c('and the moon') + .1, .5) }); const ol = c('so one law'); say('one law?', 300, 790, ol + .2, { a: late ? 0 : 1, size: 56, weight: 700, color: C.F });
    }
  };
}

/* ---------- 2. The Moon test ---------- */
{
  const c = cues('moontest'), E = [250, 300], u = 24, D = 60.3 * u;
  ST.moontest = {
    draw() {
      const s0 = SC.moontest.start, ph2 = c('now compare the two'), ph3 = c('this means that gravity');
      /* Earth and Moon, sizes and distance to one scale */
      pen(1 - P(ph3 - .4, .6), () => {
        const orb = c('the moon goes round'), w = -.09 + (now - s0) * .0026, mx = E[0] + D * Math.cos(w), my = E[1] + D * Math.sin(w); pen(.6 * P(orb, 1), () => { g.strokeStyle = C.ink; g.lineWidth = 3; g.setLineDash([4, 14]); g.beginPath(); g.arc(...E, D, -.18, .13); g.stroke(); g.setLineDash([]); });
        planet('earth', ...E, u, { rot: -now * 6 }); planet('moon', mx, my, u * .273, { q: 12 }); say('Earth', E[0], E[1] + 62, s0 + .2, { size: 34 }); say('Moon', mx + 26, my, s0 + .4, { size: 34, align: 'left' }); say('drawn to scale', 960, 400, orb + 1, { size: 32, color: C.dim, italic: true });
        pull(mx, my, ...E, 130, C.g, { from: 14, w: 9, p: P(c('centripetal acceleration'), .6) }); apple(E[0], E[1] - u - 13, 9); arrow(E[0] - 60, E[1] - 100, E[0] - 60, E[1] - 20, C.g, { w: 9, p: P(c('falls with'), .5) });
        const sx = Q(c('the moon is about sixty') - .1, 1.1); span(E[0], 150, E[0] + D, 150, C.r, { p: sx }); g.strokeStyle = C.r; g.lineWidth = 2; g.beginPath(); for (let i = 1; i < Math.floor(60 * sx); i++) { g.moveTo(E[0] + i * u, 143); g.lineTo(E[0] + i * u, 157); } g.stroke(); say('about 60 Earth radii', 960, 104, c('about sixty'), { size: 42, color: C.r, weight: 600 });
        const r1 = c('one earth radius'); if (t > r1) span(E[0], E[1] + 108, E[0] + u, E[1] + 108, C.r, { p: P(r1, .4), tick: 10 }); say('1 Earth radius', E[0] + 44, E[1] + 108, r1, { size: 34, color: C.r, align: 'left' });
        /* the two accelerations */
        const y1 = 590, dn = 1 - Q(ph2, .8), f = c('four pi squared'); pen(P(c('the apple') - .1, .5), () => apple(330, y1 - 6, 52)); eq('\\g{9.81}\\ \\mathrm{m\\,s^{-2}}', 330, y1 + 120, 72, { at: c('nine point eight one') - .3 });
        pen(1 - P(ph2 + .1, .5), () => { eq('\\g{a}=\\frac{\\k{p}{4\\pi^2}\\,\\k{r}{\\r{r}}}{\\k{T}{\\T{T}^2}}', 920, y1 + 40, 92, { at: f - .3, on: { p: f, r: c('times the radius'), T: c('divided by the period') } });
          eq('\\r{r}=3.84\\times10^{8}\\ \\mathrm{m}', 1210, y1 - 20, 60, { align: 'l', at: c('three hundred and eighty four') }); eq('\\T{T}=27.3\\ \\text{days}', 1210, y1 + 100, 60, { align: 'l', at: c('twenty seven point three') }); });
        pen(P(c('that gives zero') - .2, .5), () => planet('moon', 1570, y1 - 6 + 250 * dn, 52)); eq('\\g{0.0027}\\ \\mathrm{m\\,s^{-2}}', 1570, y1 + 120 + 250 * dn - 0, 72, { at: c('zero point') });
        /* the comparison */
        const th = c('three thousand six hundred'); span(560, y1 + 60, 1330, y1 + 60, C.g, { p: Q(th - .5, .8), w: 5 }); say('3600 times weaker', 945, y1 + 14, th, { size: 50, color: C.g, weight: 600, t1: c('and three thousand six hundred times') });
        say('60 times further', 600, 850, c('sixty times further'), { size: 50, color: C.r, weight: 600 }); say('3600 times weaker', 1280, 850, c('and three thousand six hundred times'), { size: 50, color: C.g, weight: 600 }); eq('\\g{3600}=\\r{60}^{2}', 945, 955, 84, { at: c('is sixty squared') - .5 });
      });
      /* double it, triple it: the arrows are drawn to scale */
      const q = ph3; if (t > q - .1) { const y = 380, bx = 330, st = 400; pen(P(q, .6), () => { planet('earth', bx, y, 160, { rot: -now * 6 });
        [[1, 1, q + .3, '1'], [2, .25, c('double the distance'), '\\frac14'], [3, 1 / 9, c('triple it'), '\\frac19']].forEach(([k, f, t0, s], i) => { const x = bx + k * st, a0 = i ? c(i > 1 ? 'pull drops to a ninth' : 'pull drops to a quarter') + .4 : t0; pen(P(t0, .4), () => { apple(x, y, 34); arrow(x - 48, y, x - 48 - 188 * f * P(a0, .5), y, C.F, { w: 14 }); }); eq('\\r{' + (k > 1 ? k : '') + 'r}', x, y + 262, 64, { at: t0 }); eq('\\F{' + s + '}', x, y - 130, 60, { at: a0 }); });
        span(bx, y + 205, bx + st * (1 + Q(c('double the distance'), .7) + Q(c('triple it'), .7)), y + 205, C.r, { p: Q(q + .3, .6), w: 5 }); eq('\\F{\\text{pull}}\\ \\propto\\ \\frac{1}{\\k{r}{\\r{r}^{2}}}', 960, 850, 116, { at: c('inverse square law') - .4, glow: { r: [c('square law'), c('double the distance')] } }); }); }
    }
  };
}

/* ---------- 3. Newton's law ---------- */
{
  const c = cues('law'), Y = 300, X1 = 480, X2 = 1440, K = 80;
  ST.law = {
    rest: () => c('the constant is called') - .1,
    draw() {
      const s0 = SC.law.start, ppl = c('two people of'), arr = c('now look at the arrows'), idea = c('put the two ideas'), d1 = c('double one of') + .3, d2 = c('double the other') + .3, f2 = c('so the force doubles'), f4 = c('and the force doubles again');
      pen(P(s0 + .1, .6) * (1 - P(ppl - .2, .5)), () => {
        const s1 = Q(d1, .8) * (1 - Q(idea, .8)), s2 = Q(d2, .8) * (1 - Q(idea, .8)), len = K * (1 + (Q(f2, .5) + 2 * Q(f4, .5)) * (1 - Q(idea, .8))) * mix(1, 1.9, Q(idea, .8));
        const pair = (x, s, k) => { if (s > 0) planet(k, x, Y - 78 * s, 72); planet(k, x, Y + 78 * s, 72); };
        const own = win(c('each feeling'), f2 - .1, .3); for (const k of [-1, 1]) pen(own, () => arrow(X1 + 84, Y + k * 78, X1 + 84 + K, Y + k * 78, C.F, { w: 14 }));
        pen(1 - win(c('like having two') - .1, f2 - .1, .3), () => arrow(X1 + 84, Y, X1 + 84 + len, Y, C.F, { w: 14, p: P(s0 + .8) })); arrow(X2 - 84, Y, X2 - 84 - len, Y, C.F, { w: 14, p: P(s0 + .8) }); pair(X1, s1, 'ball'); pair(X2, s2, 'ball2');
        pen(1 - s1, () => eq('\\M{m_1}', X1, Y - 118, 54, { at: s0 + .5 })); pen(1 - s2, () => eq('\\M{m_2}', X2, Y - 118, 54, { at: s0 + .5 })); pen(s1, () => eq('\\M{2m_1}', X1 - 150, Y, 54, { at: d1 })); pen(s2, () => eq('\\M{2m_2}', X2 + 150, Y, 54, { at: d2 }));
        pen(1 - Q(idea, .6), () => { eq('\\F{F}', 960, Y - 100, 64, { at: s0 + .9, t1: f2 - .1 }); eq('\\F{2F}', 960, Y - 100, 64, { at: f2, t1: f4 - .1 }); eq('\\F{4F}', 960, Y - 100, 64, { at: f4 }); });
        const ds = c('divided by the distance'); span(X1, Y + 122, X2, Y + 122, C.r, { p: Q(ds - .1, .9) }); eq('\\r{r}', 960, Y + 156, 54, { at: ds + .5 });
      });
      const pr = c('so the force is proportional'); eq('\\k{F}{\\F{F}}\\ \\propto\\ \\k{a}{\\M{m_1}}\\,\\k{b}{\\M{m_2}}', 960, 640, 110, { at: pr + .5, on: { F: pr, a: c('one mass multiplied'), b: c('by the other', 1) }, t1: idea });
      const e0 = c('the force equals'), up = Q(ppl - .1, .7); at(960, 670 - 0 * up, 1, 0, () => eq('\\k{F}{\\F{F}}=\\k{G}{G}\\,\\frac{\\k{a}{\\M{m_1}}\\,\\k{b}{\\M{m_2}}}{\\k{r}{\\r{r}^{2}}}', 0, 0, 120, { at: e0 + .3, on: { F: e0, G: c('a constant'), a: c('the product'), b: c('the two masses') + .1, r: c('the distance between') + .3 }, glow: { G: [c('the constant is called'), ppl - .4], r: [c('squared', 1), c('squared', 1) + 1] } }));
      say("Newton's universal law of gravitation", 960, 870, c("newton's universal"), { size: 46, weight: 600, t1: c('the constant is called') - .1 });
      eq('G=6.67\\times10^{-11}\\ \\mathrm{N\\,m^{2}\\,kg^{-2}}', 960, 880, 62, { at: c('the gravitational constant') - .2, t1: ppl - .2 });
      /* two people */
      pen(win(ppl - .1, arr - .3, .5), () => { person(790, 420, 270, C.M); person(1130, 420, 270, C.M); say('70 kg', 650, 300, c('seventy kilograms'), { size: 40, color: C.M }); say('70 kg', 1270, 300, c('seventy kilograms') + .2, { size: 40, color: C.M }); span(790, 462, 1130, 462, C.r, { p: Q(c('one metre apart'), .5) }); say('1 m', 1156, 462, c('one metre apart') + .3, { size: 38, color: C.r, align: 'left' }); arrow(866, 250, 896, 250, C.F, { w: 9, p: P(c('attract each other')) }); arrow(1054, 250, 1024, 250, C.F, { w: 9, p: P(c('attract each other')) }); eq('\\F{F}\\approx 3\\times10^{-7}\\ \\mathrm{N}', 960, 890, 70, { at: c('about three ten') }); });
      /* the Earth and the apple */
      pen(P(arr - .1, .5), () => { const go = Math.max(0, t - c('hardly accelerates') + .6), ax = 1420 - Math.min(210, 60 * go * go); planet('earth', 480, Y, 190, { rot: -now * 3 }); apple(ax, Y, 40); arrow(ax - 52, Y, ax - 52 - 230, Y, C.F, { w: 15, p: P(c('both bodies feel')) }); arrow(480 + 200, Y, 480 + 200 + 230, Y, C.F, { w: 15, p: P(c('both bodies feel') + .2) });
        eq('\\F{F}', 1290 - 0, Y - 82, 60, { at: c('the same size'), t1: c('hardly accelerates') - .7 }); eq('\\F{F}', 790, Y - 82, 60, { at: c('the same size') }); say('same size, opposite directions', 960, 890, c('opposite directions') - .4, { size: 44, color: C.F, weight: 600, t1: c("newton's third law") - .1 }); say("Newton's third law", 960, 890, c("newton's third law") + .3, { size: 44, weight: 600, t1: c('but the earth has far') }); });
      say('same force, much more mass, tiny acceleration', 960, 890, c('but the earth has far') + .5, { size: 44, weight: 600 });
    }
  };
}

/* ---------- 4. Scaling ---------- */
{
  const c = cues('scaling'), Y = 270;
  ST.scaling = {
    rest: () => c('two ninths of the old one$'),
    draw() {
      const s0 = SC.scaling.start, a = c('double one mass'), b = c('three times further'), nw = c('so the new force'), cl = c('the classic mistake'), mv = Q(b - .1, 1.3), gap = mix(430, 1290, mv), x1 = 960 - gap / 2, x2 = 960 + gap / 2, r1 = 50 * mix(1, 1.26, Q(a, .7)), f = 76 * mix(1, 2, Q(a + .5, .5)) * (430 / gap) ** 2;
      arrow(x1 + r1 + 8, Y, x1 + r1 + 8 + f, Y, C.F, { w: 14, p: P(s0 + .6) }); arrow(x2 - 58, Y, x2 - 58 - f, Y, C.F, { w: 14, p: P(s0 + .6) }); planet('ball', x1, Y, r1, { q: 50 }); planet('ball2', x2, Y, 50);
      eq('\\M{m_1}', x1, Y - 122, 60, { at: s0 + .4, t1: a }); eq('\\M{2m_1}', x1, Y - 122, 60, { at: a + .3 }); eq('\\M{m_2}', x2, Y - 122, 60, { at: s0 + .4 }); span(x1, Y + 112, x2, Y + 112, C.r, { p: P(s0 + .5) }); eq('\\r{r}', 960, Y + 160, 60, { at: s0 + .7, t1: b }); eq('\\r{3r}', 960, Y + 160, 60, { at: b + .5 });
      const y = 640, sh = Q(a - .6, .8), m1 = c('change the masses'), m2 = c('and the distance'); eq('\\F{F}=G\\,\\frac{\\k{a}{\\M{m_1}\\,\\M{m_2}}}{\\k{r}{\\r{r}^{2}}}', mix(960, 285, sh), y, 72, { at: s0 + .7, glow: { a: [m1, m2], r: [m2, m2 + 1.3] } });
      eq('\\F{F_{\\text{new}}}=G\\,\\frac{\\k{two}{(2\\M{m_1})\\,\\M{m_2}}}{\\k{nine}{(3\\r{r})^{2}}}', 865, y, 72, { at: a + .3, on: { two: c('the top of the fraction'), nine: c('the bottom is') }, glow: { two: [c('doubles'), c('the bottom is')], nine: [c('three squared'), nw] } });
      eq('=\\frac{2}{9}\\,\\F{F}', 1400, y, 92, { at: nw }); say('three squared is nine', 960, y + 134, c('three squared'), { size: 38, color: C.r, t1: cl - .2 });
      eq('\\frac{2}{3}\\,\\F{F}', 760, 900, 84, { at: cl + .5 }); cross(760, 900, 78, L(c('divide by three'), c('divide by three') + .7)); say('remember the square', 880, 900, c('instead of nine') - .2, { size: 46, align: 'left', color: C.r, weight: 600 });
    }
  };
}
