#!/usr/bin/env python3
"""Like a voice actor's second take: any sentence the transcript heard differently is re-voiced with
other seeds until speech-to-text hears it exactly. The winning seed is stored in config "seeds"."""
import json, subprocess, sys, tempfile
from multiprocessing import get_context
from pathlib import Path
import qc_speech as Q
from common import ROOT, load, respell, sentences, words
def clean(text, ws):
    import difflib
    a, b = words(text), words(Q.heard(ws))
    for op, i, j, k, l in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op == "equal" or (j-i == l-k and all((x, y) in Q.SAME for x, y in zip(a[i:j], b[k:l]))): continue
        if "".join(a[i:j]).replace("'", "") == "".join(b[k:l]).replace("'", ""): continue
        return False
    return True
def attempt(a):
    sid, text, spoken, v = a
    import ptts
    ptts.set_num_threads(1); t = ptts.TTS(v["model"], lang="en", quant=v["quant"], conditions=v["conditions"])
    with tempfile.TemporaryDirectory() as d:
        for seed in range(1, 13):
            w, f = Path(d) / "a.wav", Path(d) / "a.json"
            t.save(str(w), spoken, voice=v["voice"], seed=seed, temperature=v["temperature"])
            Q.hear((w, f, "")); ws = json.loads(f.read_text())["words"]
            if clean(text, ws): return sid, text, seed
    return sid, text, None
if __name__ == "__main__":
    cfg = load(); bad = []
    for s in sentences(cfg):
        if not clean(s["text"], json.loads((Q.OUT / f"{s['id']}.json").read_text())["words"]):
            bad.append((s["id"], s["text"], respell(s["text"], cfg["pronunciations"]), cfg["voice"]))
    with get_context("spawn").Pool(4) as p:
        for sid, text, seed in p.imap_unordered(attempt, bad):
            print(sid, "seed", seed, flush=True)
            if seed: cfg.setdefault("seeds", {})[text] = seed
    (ROOT / "config" / "scenes.json").write_text(json.dumps(cfg, indent=1, ensure_ascii=False))
