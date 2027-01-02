#!/usr/bin/env python3
"""Turns events.txt into content/events.json, refusing anything it does not know."""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
FLAGS = {"married", "at_war", "has_children", "has_young", "has_vassals", "has_liege", "has_court",
         "in_debt", "rich", "stressed", "ill", "female", "male", "hungry", "rising", "plague", "low_order",
         "harsh_tax", "prosperous", "excommunicated", "captor", "has_rival", "has_friend"}
NUMBERS = {"g": "gold", "p": "prestige", "f": "piety", "s": "stress", "h": "health", "r": "renown",
           "ov": "opinion_vassals", "os": "opinion_spouse", "oc": "opinion_court", "od": "order", "fd": "food",
           "lg": "legitimacy", "en": "nobles", "ec": "church", "et": "towns"}
SKILLS = {"diplomacy", "war", "stewardship", "intrigue", "learning"}
SECRETS = {"murderer", "adulterer", "heretic", "embezzler"}

def condition(word):
    key, _, value = word.partition(":")
    if key in ("min_age", "max_age"):
        return [key, int(value)]
    if key == "trait":
        return [key, value]
    assert word in FLAGS, "unknown condition " + word
    return [word, True]

def effect(word):
    if word in ("art", "court"):
        return [{"art": "artifact", "court": "courtier"}[word], 1]
    if word.startswith("k:"):
        assert word[2:] in SKILLS, word
        return ["skill", word[2:]]
    if word.startswith("sec:"):
        assert word[4:] in SECRETS, word
        return ["secret", word[4:]]
    match = re.fullmatch(r"([a-z]+)([+-]\d+)", word)
    assert match and match[1] in NUMBERS, "unknown effect " + word
    return [NUMBERS[match[1]], int(match[2])]

def main():
    events, titles, follows = [], set(), []
    for number, line in enumerate(open(os.path.join(HERE, "events.txt"), encoding="utf-8"), 1):
        if line.startswith("#") or not line.strip():
            continue
        parts = line.rstrip("\n").split("|")
        assert len(parts) == 8, "line %d has %d fields" % (number, len(parts))
        pool, when, title, text = parts[:4]
        assert pool in ("m", "c", "feast", "hunt", "pilgrimage") and title not in titles, "line %d" % number
        titles.add(title)
        options = []
        for i in (4, 6):
            effects = []
            # "next:" comes last and its title may hold spaces.
            words, mark, follow = parts[i + 1].partition("next:")
            effects = [effect(w) for w in words.split()]
            if mark:
                follows.append(follow.strip())
                effects.append(["next", follow.strip()])
            options.append({"label": parts[i], "effects": effects})
        events.append({"id": len(events), "pool": {"m": "monthly", "c": "chain"}.get(pool, pool), "title": title, "text": text,
                       "when": [condition(w) for w in when.split(",") if w],
                       "options": options})
    missing = [f for f in follows if f not in titles]
    assert not missing, "no such follow-up: %s" % missing
    out = os.path.join(HERE, "..", "content", "events.json")
    json.dump({"events": events}, open(out, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print(len(events), "events")

if __name__ == "__main__":
    main()
