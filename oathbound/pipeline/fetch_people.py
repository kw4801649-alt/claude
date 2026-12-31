"""Fetches the rulers in rulers.tsv and their close family from Wikidata (CC0).
Raw answers are cached in cache/ so reruns are offline and repeatable."""
import hashlib, json, pathlib, time, urllib.parse, urllib.request

HERE = pathlib.Path(__file__).parent
CACHE = HERE / "cache"
AGENT = "oathbound-pipeline/0.1 (historical game data)"

def sparql(query):
    path = CACHE / (hashlib.sha256(query.encode()).hexdigest()[:20] + ".json")
    if not path.exists():
        req = urllib.request.Request("https://query.wikidata.org/sparql",
            data=urllib.parse.urlencode({"query": query, "format": "json"}).encode(),
            headers={"User-Agent": AGENT, "Accept": "application/sparql-results+json"})
        for attempt in range(5):
            try:
                path.write_bytes(urllib.request.urlopen(req, timeout=90).read())
                break
            except Exception as error:
                if attempt == 4:
                    raise
                print("retrying:", error)
                time.sleep(15 * (attempt + 1))
        time.sleep(2)
    return json.loads(path.read_text())["results"]["bindings"]

def qid(binding):
    return binding["value"].rsplit("/", 1)[1]

def rulers():
    for line in (HERE / "rulers.tsv").read_text().splitlines():
        if line and not line.startswith("#"):
            key, label, name, tier, liege, law, culture, colour = line.split("\t")
            yield dict(key=key, label=label, name=name, tier=int(tier), liege=liege,
                       law=law, culture=culture, colour=colour,
                       faith={"byzantium": "Orthodox", "seljuk": "Sunni"}.get(key, "Catholic"), shown="", towns=[])

def world():
    """Realms beyond western Europe. Tier 0 lines only add towns to a realm already listed."""
    for number, line in enumerate((HERE / "world.tsv").read_text().splitlines()):
        if line and not line.startswith("#"):
            key, title, tier, liege, culture, faith, law, shown, label, towns = line.split("\t" if "\t" in line else "|")
            parsed = []
            for town in towns.split(";"):
                name, lon, lat = town.rsplit(" ", 2)
                parsed.append((name, float(lon), float(lat)))
            colour = "%02x%02x%02x" % tuple(int(90 + 130 * ((number * f) % 1)) for f in (0.618, 0.377, 0.839))
            yield dict(key=key, label=label, name=title, tier=int(tier), liege=liege, law=law, culture=culture,
                       colour=colour, faith=faith, shown=shown, towns=parsed)

def find(labels):
    values = " ".join(f'"{l}"@en' for l in labels)
    rows = sparql(f"""SELECT ?l ?p WHERE {{ VALUES ?l {{ {values} }}
      {{ ?p rdfs:label ?l }} UNION {{ ?p skos:altLabel ?l }}
      ?p wdt:P31 wd:Q5; wdt:P569|wdt:P570 ?d. FILTER(YEAR(?d) > 950 && YEAR(?d) < 1140) }}""")
    found = {}
    for r in rows:
        found.setdefault(r["l"]["value"], set()).add(qid(r["p"]))
    return found

def family(ids):
    values = " ".join("wd:" + i for i in ids)
    rows = sparql(f"""SELECT ?p ?rel ?o WHERE {{ VALUES ?p {{ {values} }}
      VALUES (?prop ?rel) {{ (wdt:P22 "father") (wdt:P25 "mother") (wdt:P26 "spouse")
        (wdt:P40 "child") (wdt:P3373 "sibling") }}
      ?p ?prop ?o . }}""")
    return [(qid(r["p"]), r["rel"]["value"], qid(r["o"])) for r in rows]

def marriages(ids):
    values = " ".join("wd:" + i for i in ids)
    rows = sparql(f"""SELECT ?p ?o ?start ?end WHERE {{ VALUES ?p {{ {values} }}
      ?p p:P26 ?st . ?st ps:P26 ?o .
      OPTIONAL {{ ?st pq:P580 ?start }} OPTIONAL {{ ?st pq:P582 ?end }} }}""")
    return sorted([qid(r["p"]), qid(r["o"]), r.get("start", {}).get("value", "")[:10],
                   r.get("end", {}).get("value", "")[:10]] for r in rows)

def details(ids):
    out = {}
    ids = sorted(ids)
    for start in range(0, len(ids), 80):
        values = " ".join("wd:" + i for i in ids[start:start + 80])
        rows = sparql(f"""SELECT ?p ?pLabel ?sex ?dyn ?dynLabel ?kind ?time ?precision WHERE {{
          VALUES ?p {{ {values} }} ?p wdt:P31 wd:Q5 .
          OPTIONAL {{ ?p wdt:P21 ?sex }} OPTIONAL {{ ?p wdt:P53 ?dyn }}
          OPTIONAL {{ VALUES (?pred ?valpred ?kind) {{ (p:P569 psv:P569 "birth") (p:P570 psv:P570 "death") }}
            ?p ?pred ?st . ?st a wikibase:BestRank; ?valpred ?v .
            ?v wikibase:timeValue ?time; wikibase:timePrecision ?precision . }}
          SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en". }} }}""")
        for r in rows:
            person = out.setdefault(qid(r["p"]), {"name": r["pLabel"]["value"], "sex": None,
                                                  "dynasty": {}, "birth": [], "death": []})
            if "sex" in r:
                person["sex"] = "f" if qid(r["sex"]) == "Q6581072" else "m"
            if "dyn" in r:
                person["dynasty"][qid(r["dyn"])] = r["dynLabel"]["value"]
            if "time" in r:
                entry = [r["time"]["value"][:10], int(r["precision"]["value"])]
                if entry not in person[r["kind"]["value"]]:
                    person[r["kind"]["value"]].append(entry)
    return out

def main():
    CACHE.mkdir(exist_ok=True)
    wanted = list(rulers()) + [s for s in world() if s["tier"] > 0 and s["label"] != "-"]
    found = find([r["label"] for r in wanted if not r["label"].startswith("Q")])
    found.update({r["label"]: {r["label"]} for r in wanted if r["label"].startswith("Q")})
    missing = [r["label"] for r in wanted if r["label"] not in found]
    print("missing:", missing)
    print("ambiguous:", {k: v for k, v in found.items() if len(v) > 1})
    ruler_ids = {r["key"]: sorted(found[r["label"]], key=lambda q: int(q[1:]))[0]
                 for r in wanted if r["label"] in found}
    links = family(sorted(set(ruler_ids.values())))
    near = {o for _, _, o in links} | set(ruler_ids.values())
    more = family(sorted(near))
    people = details(near | {o for _, rel, o in more if rel in ("father", "mother")})
    (CACHE / "people_raw.json").write_text(json.dumps(
        {"rulers": ruler_ids, "links": sorted(set(links + more)), "people": people,
         "marriages": marriages(sorted(set(ruler_ids.values())))},
        indent=1, sort_keys=True))
    print(len(ruler_ids), "rulers,", len(people), "people")

if __name__ == "__main__":
    main()
