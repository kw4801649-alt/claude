#!/usr/bin/env python3
"""Voice every sentence with Phonon 31M (ptts, offline, CPU). One thread per process and a fixed
seed make the result repeatable. Cached by text + settings: only changed sentences are re-voiced."""
import hashlib, json, sys
from multiprocessing import get_context
from common import AUDIO, load, respell, sentences
OUT = AUDIO / "sentences"
_t = None
def init(v):
    global _t
    import ptts
    ptts.set_num_threads(1)
    _t = ptts.TTS(v["model"], lang="en", quant=v["quant"], conditions=v["conditions"])
def job(a):
    sid, spoken, key, v = a
    wav = OUT / f"{sid}.wav"
    _t.save(str(wav), spoken, voice=v["voice"], seed=v["seed"], temperature=v["temperature"])
    (OUT / f"{sid}.json").write_text(json.dumps({"key": key, "spoken": spoken}))
    return sid
def main():
    cfg = load(); v = cfg["voice"]; OUT.mkdir(parents=True, exist_ok=True)
    todo, keep = [], set()
    for s in sentences(cfg):
        spoken = respell(s["text"], cfg["pronunciations"])
        over = cfg.get("seeds", {}).get(s["text"])          # a different seed for one awkward sentence
        vv = {**v, "seed": over} if over else v
        key = hashlib.sha1(json.dumps([spoken, {k: vv[k] for k in vv if k != "workers"}], sort_keys=True).encode()).hexdigest()
        side = OUT / f"{s['id']}.json"; keep.add(s["id"])
        if not (side.exists() and json.loads(side.read_text())["key"] == key and (OUT / f"{s['id']}.wav").exists()):
            todo.append((s["id"], spoken, key, vv))
    for f in OUT.iterdir():
        if f.stem not in keep: f.unlink()
    print(f"{len(keep)} sentences, {len(todo)} to voice")
    if todo:
        with get_context("spawn").Pool(min(v["workers"], len(todo)), init, (v,)) as p:
            for i, sid in enumerate(p.imap_unordered(job, todo), 1):
                if i % 25 == 0 or i == len(todo): print(f"  {i}/{len(todo)}", flush=True)
if __name__ == "__main__": sys.exit(main())
