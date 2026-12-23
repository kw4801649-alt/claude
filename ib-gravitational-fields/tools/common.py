"""Shared helpers: config, sentence list, pronunciation map, word normalisation."""
import json, re
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "audio"

def load():
    return json.loads((ROOT / "config" / "scenes.json").read_text("utf-8"))

def sentences(cfg):
    """[{id, scene, text, gap}]: gap = silence before the sentence, in seconds."""
    tm, out = cfg["timing"], []
    for si, sc in enumerate(cfg["scenes"]):
        n, extra, first = 0, 0.0, True
        for p in sc["narration"]:
            if isinstance(p, dict):
                extra += p["pause"]; continue
            for i, s in enumerate(re.split(r"(?<=[.!?])\s+", p.strip())):
                if first: gap = tm["lead_in"] if si == 0 else tm["scene_gap"]
                else: gap = tm["sentence_gap"] if i else tm["paragraph_gap"]
                out.append({"id": f"{sc['id']}_{n:02d}", "scene": sc["id"], "text": s, "gap": gap + (0 if i else extra), "first": first})
                if not i: extra = 0.0
                n += 1; first = False
    return out

def respell(text, pron):
    for k in sorted(pron, key=len, reverse=True):
        text = re.sub(r"(?<![\w-])" + re.escape(k) + r"(?![\w-])",
                      lambda m, v=pron[k]: v[0].upper() + v[1:] if m.group(0)[0].isupper() else v, text, flags=re.I)
    return text

ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
TENS = "x x twenty thirty forty fifty sixty seventy eighty ninety".split()
def num(n):
    n = int(n)
    if n < 20: return ONES[n]
    if n < 100: return TENS[n // 10] + ("" if n % 10 == 0 else " " + ONES[n % 10])
    if n < 1000: return ONES[n // 100] + " hundred" + ("" if n % 100 == 0 else " and " + num(n % 100))
    return num(n // 1000) + " thousand" + ("" if n % 1000 == 0 else (" and " if n % 1000 < 100 else " ") + num(n % 1000))
SPELL = {"meters": "metres", "meter": "metre", "kilometers": "kilometres", "center": "centre", "centers": "centres", "km": "kilometres", "kg": "kilograms",
         "neighbors": "neighbours", "gray": "grey", "okay": "ok", "earths": "earth's", "newtons": "newton's", "foki": "foci", "math": "maths"}
def words(text):
    """Lower-case word list with numbers spelt out, so script and transcript can be compared."""
    t = text.lower().replace("’", "'").replace("%", " percent").replace("²", " squared")
    t = re.sub(r"(\d)\s*(km|kg)\b", r"\1 \2", t); t = re.sub(r"(?<=\d)(\s*)[x×](?=\s*\d)", " times ", t); t = re.sub(r"\bx\b", "times", t)
    t = re.sub(r"(\d),(\d{3})", r"\1\2", t)
    t = re.sub(r"(\d+)\.(\d+)", lambda m: num(m[1]) + " point " + " ".join(ONES[int(c)] for c in m[2]), t)
    t = re.sub(r"\d+", lambda m: num(m[0]), t)
    return [SPELL.get(w, w) for w in re.findall(r"[a-z']+", t.replace("-", " "))]
