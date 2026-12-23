#!/usr/bin/env python3
"""Join the sentences with their pauses and give every script word a start and end time.
Writes audio/narration.wav (48 kHz mono), audio/timings.json and scene/timings.js."""
import difflib, json, subprocess, wave
import numpy as np
from common import AUDIO, ROOT, load, sentences, words
from qc_speech import heard
SR = 48000
def read(p):
    r = subprocess.run(["ffmpeg","-v","error","-i",str(p),"-ac","1","-ar",str(SR),"-f","f32le","-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).copy()
def trim(x):
    """Cut leading and trailing silence, keep 30/90 ms, fade the edges."""
    n = SR // 100; e = np.sqrt([np.mean(x[i:i+n]**2) for i in range(0, len(x)-n, n)]); on = np.where(e > max(e.max()*0.02, 1e-3))[0]
    a, b = max(0, on[0]*n - int(.03*SR)), min(len(x), (on[-1]+1)*n + int(.09*SR)); y = x[a:b]; f = int(.008*SR)
    y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f); return y, a / SR
def align(text, ws, dur):
    """Script words -> times. Matching words take the heard time; anything else is spread between its neighbours."""
    toks = []
    joined = []
    for w, a, b in ws:                                     # one heard token may be several words ("9.81")
        if joined and w[:1] in ".,-%" : joined[-1] = [joined[-1][0] + w, joined[-1][1], b]
        else: joined.append([w, a, b])
    for w, a, b in joined:
        k = words(w)
        for i, t in enumerate(k): toks.append((t, a + (b-a)*i/len(k), a + (b-a)*(i+1)/len(k)))
    s = words(text); out = [None]*len(s)
    for m in difflib.SequenceMatcher(None, s, [t[0] for t in toks], autojunk=False).get_matching_blocks():
        for i in range(m.size): out[m.a+i] = [toks[m.b+i][1], toks[m.b+i][2]]
    i = 0
    while i < len(s):
        if out[i]: i += 1; continue
        j = i
        while j < len(s) and not out[j]: j += 1
        a = out[i-1][1] if i else 0; b = out[j][0] if j < len(s) else dur
        for k in range(i, j): out[k] = [a + (b-a)*(k-i)/(j-i), a + (b-a)*(k-i+1)/(j-i)]
        i = j
    return [[w, *t] for w, t in zip(s, out)]
def main():
    cfg = load(); parts, t, scenes, sents = [], 0.0, [], []
    for s in sentences(cfg):
        y, off = trim(read(AUDIO/"sentences"/f"{s['id']}.wav"))
        gap = int(s["gap"]*SR); parts.append(np.zeros(gap, np.float32)); t += gap/SR; d = len(y)/SR
        ws = [[w, max(0, min(d, a-off)), max(0, min(d, b-off))] for w, a, b in json.loads((AUDIO/"words"/f"{s['id']}.json").read_text())["words"]]
        al = [[w, round(t+a, 3), round(t+b, 3)] for w, a, b in align(s["text"], ws, d)]
        if s["first"]:
            st = 0 if not scenes else round(t - gap/SR/2, 3)      # the scene changes halfway through the silence
            if scenes: scenes[-1]["end"] = st
            scenes.append({"id": s["scene"], "title": next(c["title"] for c in cfg["scenes"] if c["id"] == s["scene"]), "start": st, "words": []})
        scenes[-1]["words"] += al; sents.append({"id": s["id"], "scene": s["scene"], "text": s["text"], "start": round(t, 3), "end": round(t+d, 3), "words": al})
        parts.append(y); t += d
    tail = int(cfg["timing"]["tail"]*SR); parts.append(np.zeros(tail, np.float32)); x = np.concatenate(parts); dur = len(x)/SR; scenes[-1]["end"] = round(dur, 3)
    with wave.open(str(AUDIO/"narration.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1)*32767).astype("<i2").tobytes())
    T = {"duration": round(dur, 3), "fps": cfg["video"]["fps"], "scenes": scenes}
    (AUDIO/"timings.json").write_text(json.dumps({**T, "sentences": sents}))
    (ROOT/"scene"/"timings.js").write_text("window.TIMINGS=" + json.dumps(T, separators=(",", ":")) + ";\n")
    nw = sum(len(s["words"]) for s in scenes); print(f"{dur/60:.2f} min, {nw} words, {nw/dur*60:.0f} wpm overall")
    for s in scenes: print(f"  {s['start']:7.1f} {s['end']-s['start']:6.1f}s {s['id']}")
if __name__ == "__main__": main()
