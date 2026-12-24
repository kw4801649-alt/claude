#!/usr/bin/env python3
"""The music and the sound effects, composed for this film.

Every scene has its own key, speed and instruments. Bars are stretched a little so that a new section begins exactly when the
camera arrives, and the harmony comes home on the word that gives the result (the `home` phrases below). One melody, a slow
falling line, is heard at the first orbit, at Newton's law, in the look-back and at the end.

Sampled instruments: MuseScore General (MIT licence) played by FluidSynth. Writes audio/music.wav and audio/effects.wav."""
import json, subprocess, sys, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from common import AUDIO
SR = 48000; SF = next((p for p in ("/usr/share/sounds/sf3/MuseScore_General_Full.sf3", "/usr/share/sounds/sf3/MuseScore_General.sf3", "/usr/share/sounds/sf2/FluidR3_GM.sf2") if __import__("os").path.exists(p)), None)
T = json.loads((AUDIO/"timings.json").read_text()); SC = {s["id"]: s for s in T["scenes"]}; END = T["duration"]; R = np.random.default_rng(1687)
def cue(sc, phrase, n=1):
    """the moment a phrase is spoken ('$' at the end: the moment it ends)"""
    p = phrase.rstrip("$").lower().replace("-", " ").split(); w = SC[sc]["words"]; k = 0
    for i in range(len(w)-len(p)+1):
        if all(w[i+j][0] == p[j] for j in range(len(p))):
            k += 1
            if k == n: return w[i+len(p)-1][2] if phrase.endswith("$") else w[i][1]
    raise SystemExit(f"not in the narration: {sc}: {phrase}")

# ---------- harmony: (semitones above the key note, notes of the chord) ----------
CH = {"I": (0, [0, 4, 7, 14]), "IM": (0, [0, 4, 7, 11]), "ii": (2, [0, 3, 7, 10]), "iii": (4, [0, 3, 7, 10]), "IV": (5, [0, 4, 7, 14]), "IVM": (5, [0, 4, 7, 11]), "V": (7, [0, 4, 7, 12]), "Vs": (7, [0, 5, 7, 14]), "vi": (9, [0, 3, 7, 10]), "bVII": (10, [0, 4, 7, 14]),
      "i": (0, [0, 3, 7, 14]), "III": (3, [0, 4, 7, 14]), "iv": (5, [0, 3, 7, 10]), "v": (7, [0, 3, 7, 10]), "VI": (8, [0, 4, 7, 11]), "VII": (10, [0, 4, 7, 14]), "IVd": (5, [0, 4, 7, 9])}
THEME = [("I", [(7, 2), (4, 1), (2, 1)]), ("IV", [(0, 3), (2, 1)]), ("vi", [(4, 2), (2, 1), (0, 1)]), ("V", [(2, 4)]), ("I", [(7, 2), (9, 1), (7, 1)]), ("IV", [(9, 2), (7, 1), (5, 1)]), ("V", [(4, 1), (2, 2), (-1, 1)]), ("I", [(0, 4)])]
MAJ, MIN = ("Vs", "I"), ("VII", "i")
# scene: key (MIDI), length of a bar in s, beats, chord loop, (bar before home, home), home phrases, layers of each stretch between them ('theme:x' = instrument x plays the melody)
SCORE = {
 "falling":   (50, 4.0, 4, ["I", "IVM", "vi", "Vs"], MAJ, ["it does", "picture a cannon", "fire the ball fast enough", "that is an orbit"], ["warm piano", "warm", "warm harp bass", "pad harp bass cello", "pad harp bass theme:piano"]),
 "moontest":  (47, 3.8, 4, ["i", "VI", "III", "VII"], MIN, ["now compare the two", "is sixty squared"], ["warm mar bass", "pad mar bass piz", "pad harp bass piz"]),
 "law":       (50, 4.0, 4, ["I", "IVM", "vi", "Vs"], MAJ, ["put the two ideas", "this is newton's universal", "now look at the arrows"], ["warm piano bass", "pad piano bass cello", "pad harp bass theme:horn", "warm piano bass"]),
 "scaling":   (55, 3.2, 4, ["I", "vi", "IV", "Vs"], MAJ, ["so the new force"], ["mar piz bass", "mar piz bass warm"]),
 "pointmass": (52, 4.2, 4, ["i", "iv", "VI", "VII"], ("VII", "III"), ["newton found", "and here is the most common"], ["warm vib bass", "pad harp cello bass", "warm vib bass piz"]),
 "field":     (55, 4.4, 4, ["IM", "ii", "IVM", "Vs"], MAJ, ["there is a gravitational", "that is gravitational field", "what is left", "on the moon"], ["choir", "pad cel bass choir", "pad harp cel bass", "pad harp bass cello", "choir vib bass"]),
 "surface":   (50, 4.0, 4, ["I", "iii", "IVM", "Vs"], MAJ, ["gives nine point", "so why do"], ["warm piano bass", "pad piano bass cello", "choir cel warm"]),
 "lines":     (57, 4.0, 4, ["I", "IV", "vi", "Vs"], MAJ, ["so the field is a quarter", "now zoom in", "this is a uniform"], ["harp warm bass", "harp pad bass", "pad cello bass", "harp warm bass piano"]),
 "graph":     (52, 3.6, 4, ["i", "III", "VII", "iv"], MIN, ["you can compare"], ["mar warm bass", "mar piz warm bass"]),
 "between":   (47, 4.2, 4, ["i", "VI", "iv", "VII"], ("VII", "III"), ["the resultant field is zero", "about three hundred and forty six"], ["warm vib cello", "piano warm bass", "piano pad bass cello"]),
 "lookback":  (50, 2.6, 4, [c for c, _ in THEME], MAJ, [], ["pad harp bass theme:flute"]),
 "orbit":     (55, 2.7, 3, ["I", "IVM", "ii", "Vs", "iii", "vi", "IV", "Vs"], MAJ, ["we are left with", "there is one thing"], ["harp warm bass", "harp pad bass cello", "harp warm bass"]),
 "kepler1":   (50, 3.4, 4, ["i", "VII", "IVd", "i", "III", "VII", "iv", "v"], ("v", "i"), ["the sun sits", "real planets"], ["gtr", "gtr cello bass", "gtr warm bass"]),
 "kepler2":   (50, 2.6, 3, ["i", "VII", "IVd", "i", "III", "VII", "iv", "v"], ("v", "i"), ["but their areas", "why does that", "in a circular orbit"], ["gtr cello bass", "gtr pad bass", "gtr piz bass cello", "gtr pad bass"]),
 "kepler3":   (47, 3.6, 4, ["i", "VI", "III", "VII"], ("VII", "III"), ["start from the", "all times the radius", "a straight line"], ["harp warm bass", "piano piz bass warm", "pad harp bass horn cello", "pad harp bass"]),
 "sun":       (45, 4.4, 4, ["I", "bVII", "IV", "I"], ("bVII", "I"), ["two times ten to the thirty", "notice what is"], ["pad horn bass", "pad horn bass harp", "warm harp bass"]),
 "geo":       (55, 3.0, 3, ["IM", "iii", "IVM", "Vs"], MAJ, ["and the height is", "the orbit equation"], ["cel warm bass", "cel pad bass harp", "pad harp bass cello"]),
 "recap":     (50, 3.35, 4, [c for c, _ in THEME], MAJ, ["and the moon"], ["pad harp bass cello theme:flute theme:horn", "warm piano"]),
}
# instrument: (GM programme, loudness of the layer in dB, how it plays)
INS = {"pad": (48, -22, "hold"), "warm": (89, -26, "hold"), "choir": (52, -27, "hold"), "bass": (43, -24, "bass"), "cello": (42, -24, "line"), "horn": (60, -25, "line"), "flute": (73, -22, "line"), "piano": (0, -19, [0, 2, 3, 4, 5, 4, 3, 2]), "harp": (46, -20, [0, 1, 2, 3, 4, 5, 4, 2]),
       "cel": (8, -25, [4, None, 6, None, 5, None, 7, None]), "mar": (12, -23, [0, 2, 1, 3, 2, 4, 1, 3]), "piz": (45, -24, [0, None, None, 2, None, None, 1, None]), "vib": (11, -24, [3, None, None, 5, None, None, None, None]), "gtr": (24, -18, [0, 2, 3, 4, 3, 2, 4, 3])}
notes = {k: [] for k in INS}; plan = []; hits = []
def put(ins, t, d, p, v): notes[ins].append((max(0, t + R.normal(0, .007)), d, int(p), int(np.clip(v + R.normal(0, 4), 12, 112))))
def voicing(root, tones, prev, lo, hi):
    """the chord spread close to the one before it, so that the inner voices move by small steps"""
    pcs = [(root+x) % 12 for x in tones]; best = None
    for base in range(lo, hi-8):
        v = sorted({next(p for p in range(base+3*i, base+3*i+24) if p % 12 == pc) for i, pc in enumerate(pcs)})
        if len(v) < 3 or v[-1] > hi: continue
        c = sum(min(abs(a-b) for b in prev) for a in v) + .3*abs(np.mean(v)-(lo+hi)/2) + (4 if v[-1]-v[0] < 7 else 0)
        if best is None or c < best[0]: best = (c, v)
    return best[1]
def compose():
    prev = [54, 57, 62, 66]; line = {"cello": 55, "horn": 57}
    for sc, (key, bar, beats, loop, (dom, home), marks, layers) in SCORE.items():
        a = SC[sc]["start"]; b = next((s["start"] for s in T["scenes"] if s["start"] > a), END); ts = [a] + [cue(sc, m) for m in marks] + [b]; assert ts == sorted(ts) and len(layers) == len(ts)-1, sc; hits.extend((t, key, home) for t in ts[1:-1])
        for k, (t0, t1, lay) in enumerate(zip(ts, ts[1:], layers)):
            n = max(1, round((t1-t0)/bar)); L = (t1-t0)/n; lay = lay.split(); mel = [x[6:] for x in lay if x.startswith("theme:")]; lay = [x for x in lay if ":" not in x]
            for i in range(n):
                th = bool(mel); name = THEME[i % 8][0] if th else home if i == 0 and k else dom if i == n-1 and n > 1 else loop[i % len(loop)]
                if th and i == n-1 and n % 8: name = dom if sc != "recap" else "V"
                last = sc == "recap" and k == len(marks); name = "I" if last else name              # the film ends at home
                r, tones = CH[name]; root = key+r; t = t0+i*L; v = voicing(root, tones, prev, 52, 74); prev = v; lift = i/max(1, n-1)*8; plan.append((round(t, 2), sc, name, round(L, 2)))
                bass = root - 12 if root-12 >= 36 else root
                while bass > 47: bass -= 12
                run = sorted({p for o in (-12, 0, 12, 24) for p in (root+x+o for x in tones) if 48 <= p <= 90}); run = [p for p in run if p >= 50]
                for ins in lay:
                    how = INS[ins][2]
                    if how == "hold":
                        for p in v: put(ins, t-.05, L+.25, p, 58+lift)
                    elif how == "bass": put(ins, t, L*.96, bass, 62+lift)
                    elif how == "line":                                         # one long note, the nearest chord note above or below the last
                        c = [p for p in range(48, 68) if (p-root) % 12 in [x % 12 for x in tones] and p != line.get(ins)]; p = min(c, key=lambda p: abs(p-line.get(ins, 57)) + (0 if (p-root) % 12 in (3, 4, 7) else 2)); line[ins] = p; put(ins, t, L*.98, p, 60+lift)
                    else:
                        m = len(how) if beats == 4 else 6
                        for j in range(m):
                            q = how[j % len(how)]
                            if q is None: continue
                            shift = {"cel": 3, "mar": 0, "piz": 0}.get(ins, 0); p = run[min(q+shift, len(run)-1)]; put(ins, t+j*L/m, L/m*(3.2 if ins in ("piano", "harp", "gtr", "cel", "vib") else 1), p, (66 if j == 0 else 54 + 5*(j % 2 == 0))+lift*.7)
                for ins in mel:
                    x = t
                    for s, d in THEME[i % 8][1]:
                        if last or i >= n - (0 if n % 8 == 0 else 1) and n % 8: s, d = (CH[name][0] % 12 if CH[name][0] < 6 else CH[name][0]-12, 4) if x == t else (None, 0)
                        if s is not None: put(ins, x, d*L/4*.97, key + s + (24 if ins == "flute" else 12 if ins in ("piano",) else 12), 70)
                        x += d*L/4
    # the last chord: home, low and wide, left to ring
    t = cue("recap", "it is still falling")
    for ins, ps in (("pad", [50, 57, 62, 66]), ("harp", [38, 45, 50, 54, 57, 62, 66, 69, 74, 78]), ("bass", [38])):
        for j, p in enumerate(ps): put(ins, t + (.11*j if ins == "harp" else 0), END-t, p, 62)
    # a harp roll and a bell on every homecoming
    for t, key, home in hits:
        r, tones = CH[home]; ps = [p for p in sorted({key+r+x+o for x in tones for o in (0, 12, 24)}) if p >= 55][:7]
        for j, p in enumerate(ps): put("harp", t+.045*j, 2.5, p, 60+3*j)
        put("cel", t+.045*len(ps), 3, ps[-1]+12, 58)
def vlq(n):
    o = [n & 127]
    while n > 127: n >>= 7; o.append(n & 127 | 128)
    return bytes(reversed(o))
def stem(ins):
    """one instrument -> MIDI -> FluidSynth -> samples, set to the loudness given above"""
    ev = []
    for t, d, p, v in notes[ins]: ev += [(round(t*1000), 1, bytes([0x90, p, v])), (round((t+d)*1000), 0, bytes([0x80, p, 0]))]
    ev.sort(key=lambda e: (e[0], e[1])); tr = b"\x00\xff\x51\x03" + (1000000).to_bytes(3, "big") + b"\x00" + bytes([0xc0, INS[ins][0]]); now = 0
    for t, _, m in ev: tr += vlq(t-now) + m; now = t
    tr += b"\x00\xff\x2f\x00"; d = AUDIO/"stems"; d.mkdir(exist_ok=True); mid = d/f"{ins}.mid"; wav = d/f"{ins}.wav"
    mid.write_bytes(b"MThd\x00\x00\x00\x06\x00\x00\x00\x01" + (1000).to_bytes(2, "big") + b"MTrk" + len(tr).to_bytes(4, "big") + tr)
    subprocess.run(["fluidsynth", "-ni", "-q", "-r", str(SR), "-g", ".6", "-R", "0", "-C", "0", "-O", "s16", "-T", "wav", "-F", str(wav), SF, str(mid)], check=True, capture_output=True)
    with wave.open(str(wav)) as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2).astype(np.float32)/32768
    n = int(END*SR); x = np.pad(x[:n], ((0, max(0, n-len(x))), (0, 0))); wav.unlink(); hop = SR//10; e = (x[:n//hop*hop]**2).reshape(-1, hop*2).mean(1); return x*float(10**(INS[ins][1]/20)/np.sqrt(e[e > 1e-7].mean()))
def hall(x, secs=2.6, wet=.3):
    """a soft concert hall: convolution with decaying, darkened noise"""
    n = int(secs*SR); t = np.arange(n)/SR; out = np.empty_like(x)
    for c in (0, 1):
        ir = R.normal(size=n)*np.exp(-t*6.9/secs)*np.clip(t/.02, 0, 1); F = np.fft.rfft(ir); f = np.fft.rfftfreq(n, 1/SR); ir = np.fft.irfft(F/(1+(f/3200)**2)*(f/(f+180)), n); ir /= np.sqrt((ir**2).sum()); N = 1 << int(np.ceil(np.log2(len(x)+n))); out[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], N)*np.fft.rfft(ir, N), N)[:len(x)]
    return x*(1-wet*.4) + out*wet
def save(name, x):
    pk = np.abs(x).max(); assert pk < 1, (name, pk)
    with wave.open(str(AUDIO/name), "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
    print(f"{name}: peak {20*np.log10(pk):.1f} dB")

# ---------- sound effects: all made from noise and sine waves ----------
def effects():
    n = int(END*SR); out = np.zeros((n, 2), np.float32)
    def add(t, x, gain, pan=0.):
        i = int(t*SR); x = x[:n-i]*10**(gain/20); pan = np.broadcast_to(np.asarray(pan, np.float32)[:len(x)] if np.ndim(pan) else pan, len(x)); th = (pan+1)*np.pi/4; out[i:i+len(x), 0] += x*np.cos(th); out[i:i+len(x), 1] += x*np.sin(th)
    def band(x, lo, hi): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(F*np.exp(-.5*(np.log2(np.maximum(f, 1)/np.sqrt(lo*hi))/(np.log2(hi/lo)/2))**2), len(x))
    def whoosh(t, d, gain=-27, pan=(0, 0), lo=180, hi=900):
        m = int(d*SR); u = np.arange(m)/m; x = sum(band(R.normal(size=m), a, b)*np.exp(-.5*((u-c)/.2)**2) for a, b, c in ((lo, hi/2, .3), (lo*1.6, hi, .5), (lo, hi/2, .72))); add(t, x/np.sqrt((x**2).mean())*np.sin(np.pi*u)**1.5, gain, np.linspace(*pan, m))
    def thud(t, f=62, gain=-17, d=.5): u = np.arange(int(d*SR))/SR; add(t, np.sin(2*np.pi*(f*u+f*.9*(1-np.exp(-u*30))/30))*np.exp(-u*9)*np.clip(u/.004, 0, 1), gain)
    def swish(t, gain=-31, pan=0): m = int(.22*SR); u = np.arange(m)/m; x = band(R.normal(size=m), 1800, 5200); add(t, x/x.std()*np.sin(np.pi*u)**2, gain, pan)
    def ping(t, f, gain, pan=0, d=.35): u = np.arange(int(d*SR))/SR; add(t, np.sin(2*np.pi*f*u)*np.exp(-u*14)*np.clip(u/.003, 0, 1), gain, pan)
    order = [s["id"] for s in T["scenes"]]; W = {"falling": 0, "moontest": 1, "law": 2, "scaling": 3, "pointmass": 4, "graph": 3, "between": 2, "orbit": 1, "kepler1": 0, "sun": 2, "geo": 2}
    for a, b in zip(order, order[1:]): p = np.sign(W.get(b, 0)-W.get(a, 0)) if a in W and b in W else 0; whoosh(SC[b]["start"]-1.2, 2.4, -26, (-.6*p, .6*p))
    for sc, ph, d in (("lookback", "divide by the small", 1.9), ("lookback", "measure every distance", 1.9), ("lookback", "and when there are", 1.9), ("recap", "every mass attracts", 2.3), ("recap", "divide that force", 2.4), ("recap", "let gravity be", 2.4), ("recap", "put in the period", 2.4), ("recap", "one law", 2.6), ("recap", "and the moon", 3.4)): whoosh(cue(sc, ph)-.8, d, -27)
    whoosh(cue("falling", "picture a cannon")-.6, 3.3, -28); whoosh(cue("lines", "now zoom in"), 4.2, -27, (0, 0), 90, 1400); whoosh(cue("kepler3", "zoom out to jupiter")-.1, 1.8, -29); whoosh(cue("kepler3", "and then to saturn")-.1, 1.6, -29)
    thud(cue("falling", "it falls")+.73, 95, -21, .3)
    for ph, dt, gn in (("fire a ball", .2, -19), ("fire it faster", .1, -18), ("fire the ball fast enough", .25, -16)): thud(cue("falling", ph)+dt, 52, gn, .7); whoosh(cue("falling", ph)+dt, .5, -30, (-.1, .4), 300, 1500)
    t0 = cue("moontest", "three thousand six hundred")-.3                         # the 3600 dots, as a shower of tiny notes from the scale of the scene
    for i in range(150): u = np.arccos(1-2*(i+.5)/150)/np.pi; ping(t0+u*2.9+R.normal(0, .01), 440*2**((R.choice([74, 76, 78, 81, 83, 86, 88])+12-69)/12), -41, R.uniform(-.5, .3), .25)
    m = int(3.6*SR); u = np.arange(m)/m; x = band(R.normal(size=m), 35, 120); add(cue("law", "gravity only becomes")+.4, x/x.std()*u**2*np.clip((1-u)*8, 0, 1), -24)     # the planet that grows
    for sc, ph, nn, dt in (("law", "nobody would ever", 1, 9), ("scaling", "divide by three", 1, 0), ("pointmass", "never from the surface", 1, .4), ("field", "and it cancels", 1, 0), ("field", "and it cancels", 1, .3), ("lines", "and they never cross", 1, .7), ("between", "big g cancels", 1, 0), ("between", "big g cancels", 1, .2), ("orbit", "but there is no string", 1, .3), ("orbit", "the satellite's mass cancels", 1, 0), ("orbit", "the satellite's mass cancels", 1, .3), ("orbit", "one radius cancels", 1, 0), ("orbit", "don't draw an extra", 1, 1.1), ("kepler1", "not at the centre", 1, 0), ("kepler3", "on this line", 1, -.1)):
        if dt < 5: swish(cue(sc, ph, nn)+dt)
    m = int(3.0*SR); u = np.arange(m)/SR; x = band(R.normal(size=m), 1400, 4200); add(cue("kepler1", "and the pencil draws")-.3, x/x.std()*(.6+.4*np.sin(2*np.pi*3.1*u))*np.clip(u/.3, 0, 1)*np.clip((3-u)/.4, 0, 1), -36, np.sin(u*2.1)*.35)      # pencil on paper
    for i in range(1, 23): ping(SC["kepler1"]["start"]+i*.5, 440*2**((62+[0, 3, 5, 7, 10, 12, 15, 17][i % 8]+12-69)/12), -36, np.cos(i/22*2*np.pi)*.4)          # one note for each of Kepler's measurements
    save("effects.wav", out)
def main():
    if not SF: sys.exit("Install the instruments first: apt-get install fluidsynth musescore-general-soundfont")
    compose(); used = [k for k in INS if notes[k]]
    with ThreadPoolExecutor(3) as ex: mix = sum(ex.map(stem, used))
    x = hall(mix); f = np.fft.rfftfreq(len(x), 1/SR)
    for c in (0, 1): x[:, c] = np.fft.irfft(np.fft.rfft(x[:, c])*(f/np.sqrt(f*f+45**2))**2, len(x))
    ts = np.arange(len(x))/SR; x *= (np.clip(ts/1.2, 0, 1)*np.clip((END-ts)/2.5, 0, 1))[:, None].astype(np.float32); save("music.wav", x/np.abs(x).max()*.7); effects(); (AUDIO/"score.json").write_text(json.dumps(plan)); print(f"{len(plan)} bars, {sum(map(len, notes.values()))} notes, {len(used)} instruments, {len(hits)} homecomings")
if __name__ == "__main__": main()
