"""Builds data/scenario_1066.json and the map textures. Run: python3 pipeline/build.py
Needs cache/ (fetch_people.py and the downloads below), pillow, numpy, scipy, pyshp."""
import datetime, io, json, math, pathlib, sys, urllib.request, zipfile
import numpy as np, shapefile
from PIL import Image, ImageDraw
from scipy import ndimage
from fetch_people import CACHE, HERE, rulers
from validate import validate

ROOT = HERE.parent
START = datetime.date(1066, 1, 12).toordinal() + 1721425   # 6 January 1066 Julian
Z, LON0, LON1, LAT0, LAT1, WIDTH = 7, -11.5, 15.0, 40.3, 60.8, 4096

def mercator(lon, lat):
    n = 256 * 2 ** Z
    return ((lon + 180) / 360 * n,
            (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n)

X0, Y1 = mercator(LON0, LAT0)
X1, Y0 = mercator(LON1, LAT1)
SCALE = WIDTH / (X1 - X0)
HEIGHT = int((Y1 - Y0) * SCALE)

def project(lon, lat):
    x, y = mercator(lon, max(-80, min(80, lat)))
    return ((x - X0) * SCALE, (y - Y0) * SCALE)

def download(url, name):
    path = CACHE / name
    if not path.exists():
        with urllib.request.urlopen(url, timeout=120) as response:
            path.write_bytes(response.read())
    return path

def shapes(name):
    archive = download(f"https://naciscdn.org/naturalearth/10m/physical/{name}.zip", name + ".zip")
    with zipfile.ZipFile(archive) as z:
        reader = shapefile.Reader(shp=io.BytesIO(z.read(name + ".shp")),
                                  shx=io.BytesIO(z.read(name + ".shx")))
        for shape in reader.shapes():
            ends = list(shape.parts) + [len(shape.points)]
            for a, b in zip(ends, ends[1:]):
                points = shape.points[a:b]
                if any(LON0 - 15 < p[0] < LON1 + 15 and LAT0 - 10 < p[1] < LAT1 + 10 for p in points):
                    yield [project(*p[:2]) for p in points]

def elevation():
    tx0, ty0, tx1, ty1 = int(X0 // 256), int(Y0 // 256), int(X1 // 256), int(Y1 // 256)
    mosaic = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            tile = download(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{Z}/{tx}/{ty}.png",
                            f"dem_{Z}_{tx}_{ty}.png")
            a = np.asarray(Image.open(tile).convert("RGB"), np.float32)
            mosaic[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = \
                a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
    return np.asarray(Image.fromarray(mosaic).transform((WIDTH, HEIGHT), Image.AFFINE,
        (1 / SCALE, 0, X0 - tx0 * 256, 0, 1 / SCALE, Y0 - ty0 * 256), Image.BICUBIC))

def noise(cell, seed):
    grid = np.random.default_rng(seed).random((HEIGHT // cell + 2, WIDTH // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(grid).resize((WIDTH, HEIGHT), Image.BICUBIC))

def land_mask():
    image = Image.new("L", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(image)
    for p in shapes("ne_10m_land"):
        draw.polygon(p, fill=255)
    for p in shapes("ne_10m_lakes"):
        draw.polygon(p, fill=0)
    return np.asarray(image) > 127

def terrain(land, elev):
    n1, n2, n3 = noise(110, 1), noise(26, 2), noise(5, 3)
    stops = [(-50, (112, 128, 76)), (60, (108, 126, 70)), (200, (126, 132, 76)), (420, (142, 126, 80)),
             (900, (128, 108, 82)), (1800, (150, 140, 128)), (3000, (232, 232, 236))]
    colour = np.stack([np.interp(elev, [s[0] for s in stops], [s[1][i] for s in stops])
                       for i in range(3)], -1).astype(np.float32)
    colour *= (1 + (n1 - .5) * .22 + (n2 - .5) * .12 + (n3 - .5) * .10)[..., None]
    gy, gx = np.gradient(ndimage.gaussian_filter(elev, 1.2))
    colour *= np.clip(1 + (gx + gy) * 0.011, 0.55, 1.45)[..., None]
    forest = (noise(56, 7) * .65 + noise(11, 8) * .35 > .60) & land & (elev < 900)
    colour[forest] *= np.array([.72, .82, .70], np.float32)
    distance = ndimage.distance_transform_edt(~land)
    sea = np.stack([np.interp(distance, [0, 10, 55, 260], stops_) for stops_ in
                    ((112, 66, 44, 30), (150, 104, 76, 52), (156, 122, 98, 76))], -1).astype(np.float32)
    sea *= (1 + (n1 - .5) * .14 + (n3 - .5) * .05)[..., None]
    colour = np.where(land[..., None], colour, sea)
    image = Image.fromarray(np.clip(colour, 0, 255).astype(np.uint8)).convert("RGBA")
    rivers = Image.new("RGBA", (WIDTH, HEIGHT))
    draw = ImageDraw.Draw(rivers)
    for name, width in (("ne_10m_rivers_lake_centerlines", 4), ("ne_10m_rivers_europe", 2)):
        for p in shapes(name):
            draw.line(p, fill=(84, 128, 150, 255), width=width, joint="curve")
    alpha = np.asarray(rivers).copy()
    alpha[..., 3] = np.where(land, alpha[..., 3], 0)
    image.alpha_composite(Image.fromarray(alpha))
    out = np.asarray(image.convert("RGB")).astype(np.float32)
    coast = np.zeros(land.shape, bool)
    coast[:-1] |= land[:-1] != land[1:]
    coast[:, :-1] |= land[:, :-1] != land[:, 1:]
    coast = ndimage.binary_dilation(coast)
    out[coast] = out[coast] * .4 + np.array([222, 208, 170]) * .5
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(ROOT / "map" / "terrain.jpg", quality=88)

def province_map(land, seeds):
    """Grows provinces from their centres without crossing the sea."""
    component, _ = ndimage.label(land)
    points = [project(s["lon"], s["lat"]) for s in seeds]
    nearest_land = ndimage.distance_transform_edt(~land, return_distances=False, return_indices=True)
    home = []
    for x, y in points:
        xi, yi = min(max(int(x), 0), WIDTH - 1), min(max(int(y), 0), HEIGHT - 1)
        home.append(int(component[nearest_land[0][yi, xi], nearest_land[1][yi, xi]]))
    wx = (noise(70, 11) - .5) * 70 + (noise(16, 12) - .5) * 18
    wy = (noise(70, 13) - .5) * 70 + (noise(16, 14) - .5) * 18
    yy, xx = np.mgrid[0:HEIGHT, 0:WIDTH].astype(np.float32)
    xx += wx
    yy += wy
    ids = np.zeros((HEIGHT, WIDTH), np.uint16)
    best = np.full((HEIGHT, WIDTH), np.inf, np.float32)
    for i, (x, y) in enumerate(points):
        d = (xx - x) ** 2 + (yy - y) ** 2
        take = (d < best) & (component == home[i])
        ids[take] = i + 1
        best[take] = d[take]
    # Islands without a centre join the nearest province.
    orphan = land & (ids == 0)
    for i, (x, y) in enumerate(points):
        d = (xx - x) ** 2 + (yy - y) ** 2
        take = orphan & (d < best)
        ids[take] = i + 1
        best[take] = d[take]
    ids[(best > 270 ** 2) | ~land] = 0     # beyond the curated area: unclaimed
    return ids, points

def neighbours(ids):
    pairs = set()
    for a, b in ((ids[:-1], ids[1:]), (ids[:, :-1], ids[:, 1:])):
        edge = (a != b) & (a > 0) & (b > 0)
        pairs.update(zip(a[edge].tolist(), b[edge].tolist()))
    out = {}
    for a, b in pairs:
        out.setdefault(a, set()).add(b)
        out.setdefault(b, set()).add(a)
    return out

def jdn(text):
    year, month, dom = (int(v) for v in text.split("-"))
    return datetime.date(year, max(month, 1), max(dom, 1)).toordinal() + 1721425

def date_of(entries):
    """(day, exact) from Wikidata values; anything coarser than a year is ignored."""
    good = sorted(e for e in entries if e[1] >= 9 and not e[0].startswith("-"))
    if not good:
        return 0, False
    best = max(good, key=lambda e: e[1])
    year = int(best[0][:4])
    if best[1] == 9:
        return jdn(f"{year}-07-01"), False
    return jdn(best[0]), best[1] >= 11 and len({e[0] for e in good}) == 1

def people_of(raw, specs):
    overrides = json.loads((HERE / "overrides.json").read_text())
    info, rulers_of = raw["people"], {q: k for k, q in raw["rulers"].items()}
    parents = {}
    for s, rel, o in raw["links"]:
        if rel in ("father", "mother") and s in info and o in info:
            parents.setdefault(s, {})[rel] = o
        if rel == "child" and s in info and o in info:
            role = "mother" if info[s]["sex"] == "f" else "father"
            parents.setdefault(o, {}).setdefault(role, s)
    out, notes = {}, []
    ordered = sorted(info, key=lambda q: (q not in rulers_of, int(q[1:])))
    for q in ordered:
        p = info[q]
        born, exact = date_of(p["birth"])
        died, _ = date_of(p["death"])
        if born > START or p["sex"] is None or p["name"].startswith("Q"):
            continue
        if not born:
            if q in rulers_of:
                born = jdn("1040-07-01")
            else:
                kids = [date_of(info[c]["birth"])[0] for c, v in parents.items() if q in v.values()]
                if not any(kids):
                    continue
                born = min(k for k in kids if k) - 28 * 365
            exact = False
        if not died and born < jdn("0990-01-01"):
            died = born + 55 * 365
        if died >= START:
            died = 0
        elif not died and born < jdn("1000-01-01"):
            died = START - 365
        name = p["name"].split(",")[0].split(" of ")[0]
        if q in rulers_of and rulers_of[q] in overrides["names"]:
            name = overrides["names"][rulers_of[q]]
        out[q] = {"key": q, "name": name, "sex": p["sex"], "birth": born, "death": died,
                  "dynasty": sorted(p["dynasty"].values())[0] if p["dynasty"] else "",
                  "provenance": "historical" if exact else "inferred", "culture": "", "faith": ""}
    seen = {}
    for q in list(out):
        twin = (out[q]["name"], out[q]["birth"])
        if twin in seen:
            notes.append(f"merged duplicate {twin[0]}: {q} into {seen[twin]}")
            del out[q]
        seen.setdefault(twin, q)
    for q, person in out.items():
        for role in ("father", "mother"):
            parent = out.get(parents.get(q, {}).get(role))
            if not parent:
                continue
            gap = person["birth"] - parent["birth"]
            dead = parent["death"] and person["birth"] > parent["death"] + (280 if role == "father" else 1)
            if gap < 12 * 365 or gap > 75 * 365 or dead or parent["sex"] != ("m" if role == "father" else "f"):
                notes.append(f"dropped impossible link: {person['name']} / {role} {parent['name']}")
                continue
            person[role] = parent["key"]
    # Dynasties pass down the male line; give nameless rulers a house of their own.
    def house(q, depth=0):
        person = out[q]
        if person["dynasty"] or depth > 6 or not person.get("father"):
            return person["dynasty"]
        return house(person["father"], depth + 1)
    for q in out:
        out[q]["dynasty"] = house(q)
    for key, q in raw["rulers"].items():
        if not out[q]["dynasty"]:
            out[q]["dynasty"] = "Kin of " + out[q]["name"]
            for other in out.values():
                if other.get("father") and other["father"] in (q, out[q].get("father")) and not other["dynasty"]:
                    other["dynasty"] = out[q]["dynasty"]
    # Culture and faith follow the ruler of the family.
    for spec in specs:
        ruler = out[raw["rulers"][spec["key"]]]
        faith = {"byzantium": "Orthodox", "seljuk": "Sunni"}.get(spec["key"], "Catholic")
        family = {ruler["key"], ruler.get("father"), ruler.get("mother")}
        for person in out.values():
            if person["key"] in family or person.get("father") in family or person.get("mother") in family:
                if not person["culture"] or person["key"] == ruler["key"]:
                    person["culture"], person["faith"] = spec["culture"], faith
    married = {}
    def marry(a, b):
        x, y = out.get(a), out.get(b)
        if x and y and not x["death"] and not y["death"] and x["sex"] != y["sex"] \
                and a not in married and b not in married:
            married[a], married[b] = b, a
    for key, q in overrides["spouses_at_start"].items():
        assert any(m[0] == raw["rulers"][key] and m[1] == q for m in raw["marriages"]), key
        marry(raw["rulers"][key], q)
    for a, b, start, end in raw["marriages"]:
        if start and jdn(start) <= START and (not end or jdn(end) > START):
            marry(a, b)
    for q, partner in married.items():
        out[q]["spouse"] = partner
    return out, notes

CAPITALS = {"London": 9, "Paris": 9, "Winchester": 7, "York": 7, "Rouen": 8, "Caen": 6, "Bruges": 8, "Ghent": 7,
            "Cologne": 8, "Milan": 9, "Barcelona": 7, "Toulouse": 7, "Bordeaux": 7, "Orléans": 6, "Canterbury": 6,
            "Dublin": 6, "Verona": 7, "Mainz": 7, "Regensburg": 7, "Santiago": 6, "León": 6, "Lund": 5}

def add_war_data(provinces, titles, people, ids, elev, raw):
    """Terrain, development, sea crossings and the claims that exist in January 1066."""
    for p in provinces:
        cells = elev[ids == p["id"]]
        high = float(np.percentile(cells, 75)) if cells.size else 0
        p["terrain"] = "mountains" if high > 900 else "hills" if high > 300 else "plains"
        p["development"] = CAPITALS.get(p["name"], 2 if p["terrain"] == "mountains" else 4 if p["terrain"] == "plains" else 3)
        p["sea"] = []
    for a in provinces:
        for b in provinces:
            if a["id"] < b["id"] and a["coastal"] and b["coastal"] and b["id"] not in a["neighbours"]:
                distance = math.hypot(a["x"] - b["x"], a["y"] - b["y"])
                if distance < 520:
                    days = 4 + int(distance / 40)
                    a["sea"].append([b["id"], days])
                    b["sea"].append([a["id"], days])
    for who in ("normandy", "norway"):
        people[raw["rulers"][who]].setdefault("claims", []).append("england")

def main():
    specs = list(rulers())
    raw = json.loads((CACHE / "people_raw.json").read_text())
    people, notes = people_of(raw, specs)
    seeds = []
    for line in (HERE / "provinces.tsv").read_text().splitlines():
        if line and not line.startswith("#"):
            name, lon, lat, owner = line.split("\t")
            seeds.append({"name": name, "lon": float(lon), "lat": float(lat), "owner": owner})
    land = land_mask()
    elev = elevation()
    ids, points = province_map(land, seeds)
    near = neighbours(ids)
    sea_edge = ndimage.binary_dilation(~land, iterations=2) & (ids > 0)
    coastal = set(np.unique(ids[sea_edge]).tolist())
    foreign = {"germany", "norway", "denmark", "castile", "leon", "byzantium", "seljuk"}
    titles, provinces = [], []
    for spec in specs:
        titles.append({"key": spec["key"], "name": spec["name"], "tier": spec["tier"],
            "holder": raw["rulers"][spec["key"]], "law": spec["law"], "colour": spec["colour"],
            "playable": spec["key"] not in foreign,
            **({"liege": spec["liege"]} if spec["liege"] != "-" else {})})
    by_key = {s["key"]: s for s in specs}
    for i, seed in enumerate(seeds, 1):
        spec = by_key[seed["owner"]]
        law = spec["law"] if "elective" not in spec["law"] else "male_preference_primogeniture"
        titles.append({"key": f"c{i}", "name": "County of " + seed["name"], "tier": 1,
            "holder": raw["rulers"][seed["owner"]], "law": law, "liege": seed["owner"], "province": i})
        provinces.append({"id": i, "name": seed["name"], "x": int(points[i - 1][0]), "y": int(points[i - 1][1]),
            "culture": spec["culture"], "faith": "Catholic",
            "neighbours": sorted(near.get(i, ())), "coastal": i in coastal})
    add_war_data(provinces, titles, people, ids, elev, raw)
    data = {"start": [1066, 1, 6], "people": list(people.values()), "titles": titles,
            "provinces": provinces, "map": {"width": WIDTH, "height": HEIGHT},
            "config": {"population_cap": 1400}}
    errors = validate(data)
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    (ROOT / "data" / "scenario_1066.json").write_text(json.dumps(data, indent=1, ensure_ascii=False, sort_keys=True))
    terrain(land, elev)
    Image.fromarray(np.stack([ids % 256, ids // 256, np.zeros_like(ids)], -1).astype(np.uint8)) \
        .save(ROOT / "map" / "ids.png", optimize=True)
    living = sum(not p["death"] for p in people.values())
    print(f"{len(people)} people ({living} living), {len(provinces)} provinces, {len(titles)} titles, {WIDTH}x{HEIGHT}")
    print("\n".join(notes[:25]), f"\n{len(notes)} corrections")

if __name__ == "__main__":
    main()
