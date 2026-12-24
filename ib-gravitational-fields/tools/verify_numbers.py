#!/usr/bin/env python3
"""Recompute every number the narration or the screen states. Exits 1 if any claim is off."""
from math import pi, sqrt
import sys
G, ME, RE, MM_ratio, d_moon = 6.67e-11, 5.97e24, 6.37e6, 81, 3.84e8
GM = G * ME
bad = 0
def check(name, value, claim, tol=0.01):
    global bad
    ok = abs(value - claim) <= tol * abs(claim); bad += not ok
    print(f"{'ok ' if ok else 'BAD'} {name:<52} {value:.5g}  (stated {claim:g})")
T_moon = 27.3 * 86400
a_moon = 4 * pi**2 * d_moon / T_moon**2
check("Moon's centripetal acceleration / m s^-2", a_moon, 0.00272)
check("apple / Moon acceleration", 9.81 / a_moon, 3600)
check("Moon distance in Earth radii", d_moon / RE, 60)
check("two 70 kg people, 1 m apart / N", G * 70 * 70, 3.3e-7)
check("  weight of a grain of sand 0.29 mm across (quartz) / N", 2650 * 4/3 * 3.14159 * 0.145e-3**3 * 9.81, 3.3e-7, .05)
check("G written out in full", G, 0.0000000000667)
check("60 x 60 dots", 60 * 60, 3600)
check("Mercury year / days", .2408 * 365.25, 88, .01); check("Venus year / days", .6152 * 365.25, 225, .01); check("Mars year / years", 1.881, 1.9, .02)
check("mass x2, distance x3", 2 / 3**2, 2 / 9)
check("ISS distance from centre / m", RE + 4.0e5, 6.77e6)
check("g at Earth's surface", GM / RE**2, 9.81)
check("ISS distance / Earth radius", 6.77e6 / RE, 1.06)
check("g at the ISS", GM / 6.77e6**2, 8.69)
check("g(ISS) as % of surface", 100 * GM / 6.77e6**2 / (GM / RE**2), 88.5)
check("g at 2 R", GM / (2 * RE)**2, 2.45); check("g at 3 R", GM / (3 * RE)**2, 1.09)
check("2M, 2R planet", 2 / 2**2, 0.5)
x = d_moon * sqrt(MM_ratio) / (1 + sqrt(MM_ratio))
check("zero-field point from Earth / m", x, 3.46e8)
check("Earth mass / Moon mass (7.35e22 kg)", ME / 7.35e22, 81)
check("fields equal there", (GM / x**2) / (GM / 81 / (d_moon - x)**2), 1, 1e-9)
check("ISS speed / m s^-1", sqrt(GM / 6.77e6), 7670)
r, T = 1.50e11, 3.16e7
MS = 4 * pi**2 * r**3 / (G * T**2)
check("mass of the Sun / kg", MS, 2.0e30); check("  against the accepted value", MS, 1.99e30)
check("one year / s", 365.25 * 86400, 3.16e7)
r3 = GM * 86400**2 / (4 * pi**2); rg = r3 ** (1 / 3)
check("geostationary r^3", r3, 7.53e22); check("geostationary r / m", rg, 4.22e7)
check("geostationary height / m", rg - RE, 3.59e7)
check("speed from 2 pi r / T", 2 * pi * rg / 86400, 3070); check("speed from sqrt(GM/r)", sqrt(GM / rg), 3070)
for n, a, t in [("Mercury", .387, .241), ("Venus", .723, .615), ("Earth", 1, 1), ("Mars", 1.524, 1.881), ("Jupiter", 5.203, 11.86), ("Saturn", 9.537, 29.45)]:
    check(f"{n}: T^2 / r^3 (yr, AU)", t * t / a**3, 1)
sys.exit(1 if bad else 0)
