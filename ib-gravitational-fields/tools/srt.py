#!/usr/bin/env python3
"""Subtitles from the real word times: at most 2 lines of 42 characters, broken at commas where possible."""
import json
from common import AUDIO, ROOT, load, words
MAX = 42
def wrap(toks):
    """Best split of the tokens into two balanced lines, or None if they do not fit."""
    s = " ".join(toks)
    if len(s) <= MAX: return s
    best = None
    for i in range(1, len(toks)):
        a, b = " ".join(toks[:i]), " ".join(toks[i:])
        if len(a) <= MAX and len(b) <= MAX:
            c = abs(len(a)-len(b)) - (12 if a[-1] in ",.:" else 0)
            if best is None or c < best[0]: best = (c, a + "\n" + b)
    return best and best[1]
def stamp(t):
    ms = round(t*1000); return f"{ms//3600000:02}:{ms//60000%60:02}:{ms//1000%60:02},{ms%1000:03}"
def main():
    T = json.loads((AUDIO/"timings.json").read_text()); cues = []
    for s in T["sentences"]:
        toks, k, ts = s["text"].split(), 0, []
        for w in toks:
            n = len(words(w)); ts.append((s["words"][k][1], s["words"][k+n-1][2])); k += n
        assert k == len(s["words"]), s["id"]
        i = 0
        while i < len(toks):
            fits = [j for j in range(i+1, len(toks)+1) if wrap(toks[i:j])]
            j = fits[-1]
            if j < len(toks):                                     # more to come: prefer to stop after a comma, never leave a lone word
                c = [x for x in fits if toks[x-1][-1] in ",:" and len(" ".join(toks[i:x])) > 24]
                j = c[-1] if c else j
                if len(toks)-j < 3 and j-i > 4: j = max(i+1, len(toks)-3)
            cues.append([ts[i][0], ts[j-1][1], wrap(toks[i:j])]); i = j
    for a, b in zip(cues, cues[1:] + [[T["duration"], 0, ""]]):
        a[0] = max(0, a[0]-.06); a[1] = min(max(a[1]+.35, a[0]+1.0), b[0]-.08)
    assert all(l and max(map(len, l.split("\n"))) <= MAX and l.count("\n") < 2 for _, _, l in cues); assert all(b > a for a, b, _ in cues)
    (ROOT/"subtitles").mkdir(exist_ok=True); (ROOT/"subtitles"/"gravitational-fields.srt").write_text("".join(f"{i}\n{stamp(a)} --> {stamp(b)}\n{l}\n\n" for i, (a, b, l) in enumerate(cues, 1)))
    cps = sorted(len(l)/(b-a) for a, b, l in cues); print(f"{len(cues)} subtitles, reading speed: middle {cps[len(cps)//2]:.0f}, fastest {cps[-1]:.0f} characters/s")
if __name__ == "__main__": main()
