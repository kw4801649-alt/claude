#!/usr/bin/env python3
"""Transcribe every voiced sentence (faster-whisper) and compare it with the script. Also stores
the time of every word, which the animation cues use. Writes docs/03_qc_transcript.md."""
import difflib, hashlib, json, subprocess, sys
from multiprocessing import get_context
import numpy as np
from common import AUDIO, ROOT, load, sentences, words
OUT = AUDIO / "words"
SAME = {("two","to"),("two","too"),("four","for"),("big","big"),("sun","son"),("ninth","9th"),("its","it's"),("newton's","newton"),("newton","newton's"),
        ("masses","mass's"),("masses","mass'"),("one","1"),("planet's","planets"),("moon's","moons"),("satellite's","satellites"),("kepler's","keplers"),("apple's","apples"),("earth's","earth"),("bodies","body's")}
def pcm(p):
    r = subprocess.run(["ffmpeg","-v","error","-i",str(p),"-ac","1","-ar","16000","-f","f32le","-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32)
def heard(ws):
    """Whisper splits 9.81 and 3,600 into two tokens; glue those back together."""
    out = ""
    for w, *_ in ws: out += w if w[:1] in ".,-%" else " " + w
    return out
_m = None
def hear(a):
    """Runs in a worker process: one model and one thread each, so the cores work on different sentences."""
    global _m
    wav, f, h = a
    if _m is None:
        from faster_whisper import WhisperModel
        _m = WhisperModel("small.en", device="cpu", compute_type="int8", cpu_threads=1)
    segs, _ = _m.transcribe(pcm(wav), word_timestamps=True, beam_size=5, condition_on_previous_text=False)
    ws = [[w.word.strip(), round(w.start, 3), round(w.end, 3)] for g in segs for w in g.words]
    f.write_text(json.dumps({"sha": h, "words": ws}))
def main():
    cfg = load(); OUT.mkdir(parents=True, exist_ok=True); bad = []; total = 0; todo = []
    for s in sentences(cfg):
        wav = AUDIO / "sentences" / f"{s['id']}.wav"; h = hashlib.sha1(wav.read_bytes()).hexdigest(); f = OUT / f"{s['id']}.json"
        if not f.exists() or json.loads(f.read_text()).get("sha") != h: todo.append((wav, f, h))
    if todo:
        with get_context("spawn").Pool(min(4, len(todo))) as p:
            for i, _ in enumerate(p.imap_unordered(hear, todo), 1):
                if i % 40 == 0: print(f"  {i}/{len(todo)}", flush=True)
    for s in sentences(cfg):
        d = json.loads((OUT / f"{s['id']}.json").read_text())
        a, b = words(s["text"]), words(heard(d["words"])); total += len(a)
        for op, i, j, k, l in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
            if op == "equal" or (j-i == l-k and all((x, y) in SAME for x, y in zip(a[i:j], b[k:l]))): continue
            if "".join(a[i:j]).replace("'", "") == "".join(b[k:l]).replace("'", ""): continue
            bad.append((s["id"], " ".join(a[i:j]) or "(nothing)", " ".join(b[k:l]) or "(nothing)", s["text"]))
    lines = ["# Speech check: script against transcript", "", f"{total} words compared, **{len(bad)} differences**.", ""]
    if bad: lines += ["| Sentence | Script | Heard | Full sentence |", "|---|---|---|---|"] + [f"| {a} | {b} | {c} | {d} |" for a, b, c, d in bad]
    (ROOT / "docs" / "03_qc_transcript.md").write_text("\n".join(lines) + "\n")
    print(f"{total} words, {len(bad)} differences")
    for x in bad: print("  ", *x[:3], sep=" | ")
    return bool(bad)
if __name__ == "__main__": sys.exit(main())
