"""Builds data/scenario_1066.json and the map textures. Run: python3 pipeline/build.py
Needs cache/ (fetch_people.py and the downloads below), pillow, numpy, scipy, pyshp."""
import datetime, io, json, math, pathlib, sys, urllib.request, zipfile
import numpy as np, shapefile
from PIL import Image, ImageDraw
from scipy import ndimage
from concurrent.futures import ThreadPoolExecutor
from fetch_people import CACHE, HERE, rulers, world
Image.MAX_IMAGE_PIXELS = None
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
# The world grid is one zoom level coarser: WPX map units to each of its pixels.
WZ, TILE, PAD, WW, WH, WY0 = 6, 1024, 8, 16384, 8192, 3328
WPX = 2 * SCALE

def project_world(lon, lat):
    x, y = mercator(lon, max(-80, min(80, lat)))
    return (x / 2, y / 2 - WY0)

def to_units(x, y):
    return ((x * 2 - X0) * SCALE, ((y + WY0) * 2 - Y0) * SCALE)

def project(lon, lat):
    x, y = mercator(lon, max(-80, min(80, lat)))
    return ((x - X0) * SCALE, (y - Y0) * SCALE)

def download(url, name):
    path = CACHE / name
    if not path.exists():
        with urllib.request.urlopen(url, timeout=120) as response:
            path.write_bytes(response.read())
    return path

def shapes(name, proj=None, everywhere=False):
    proj = proj or project
    archive = download(f"https://naciscdn.org/naturalearth/10m/physical/{name}.zip", name + ".zip")
    with zipfile.ZipFile(archive) as z:
        reader = shapefile.Reader(shp=io.BytesIO(z.read(name + ".shp")),
                                  shx=io.BytesIO(z.read(name + ".shx")))
        for shape in reader.shapes():
            ends = list(shape.parts) + [len(shape.points)]
            for a, b in zip(ends, ends[1:]):
                points = shape.points[a:b]
                if everywhere or any(LON0 - 15 < p[0] < LON1 + 15 and LAT0 - 10 < p[1] < LAT1 + 10 for p in points):
                    yield [proj(*p[:2]) for p in points]

def tile_file(z, tx, ty):
    return download(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png", f"dem_{z}_{tx}_{ty}.png")

def heights(path):
    a = np.asarray(Image.open(path).convert("RGB"), np.float32)
    return a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768

def elevation():
    tx0, ty0, tx1, ty1 = int(X0 // 256), int(Y0 // 256), int(X1 // 256), int(Y1 // 256)
    mosaic = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            mosaic[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = \
                heights(tile_file(Z, tx, ty))
    return np.asarray(Image.fromarray(mosaic).transform((WIDTH, HEIGHT), Image.AFFINE,
        (1 / SCALE, 0, X0 - tx0 * 256, 0, 1 / SCALE, Y0 - ty0 * 256), Image.BICUBIC))

def elevation_world():
    first, last = WY0 // 256, (WY0 + WH) // 256
    wanted = [(tx, ty) for tx in range(WW // 256) for ty in range(first, last)]
    with ThreadPoolExecutor(12) as pool:
        paths = list(pool.map(lambda t: tile_file(WZ, *t), wanted))
    mosaic = np.zeros((WH, WW), np.float32)
    for (tx, ty), path in zip(wanted, paths):
        mosaic[(ty - first) * 256:(ty - first + 1) * 256, tx * 256:(tx + 1) * 256] = heights(path)
    return mosaic

def noise(cell, seed, width=WIDTH, height=HEIGHT):
    grid = np.random.default_rng(seed).random((height // cell + 2, width // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(grid).resize((width, height), Image.BICUBIC))

def land_mask(proj=None, width=WIDTH, height=HEIGHT):
    image = Image.new("L", (width, height), 0)
    draw = ImageDraw.Draw(image)
    for p in shapes("ne_10m_land", proj, proj is not None):
        draw.polygon(p, fill=255)
    for p in shapes("ne_10m_lakes", proj, proj is not None):
        draw.polygon(p, fill=0)
    return np.asarray(image) > 127

def terrain(land, elev, proj=None, fine=1.0):
    """The painted ground. fine is 1 for the detailed region and 0.5 for the world grid."""
    height, width = land.shape
    def grain(cell, seed):
        return noise(max(2, int(cell * fine)), seed, width, height)
    stops = [(-50, (112, 128, 76)), (60, (108, 126, 70)), (200, (126, 132, 76)), (420, (142, 126, 80)),
             (900, (128, 108, 82)), (1800, (150, 140, 128)), (3000, (232, 232, 236))]
    colour = np.stack([np.interp(elev, [s[0] for s in stops], [s[1][i] for s in stops]).astype(np.float32)
                       for i in range(3)], -1)
    n1, n3 = grain(110, 1), grain(5, 3)
    colour *= (1 + (n1 - .5) * .22 + (grain(26, 2) - .5) * .12 + (n3 - .5) * .10)[..., None]
    gy, gx = np.gradient(ndimage.gaussian_filter(elev, 1.2 * fine))
    colour *= np.clip(1 + (gx + gy) * 0.011 * fine, 0.55, 1.45).astype(np.float32)[..., None]
    del gx, gy
    # Tundra and desert, by latitude: rows are Mercator, so work back from the row.
    if proj is not None:
        rows = (np.arange(height) + WY0) * 2 / (256 * 2 ** Z)
        lat = np.degrees(np.arctan(np.sinh(np.pi * (1 - 2 * rows)))).astype(np.float32)
        lon = (np.arange(width) / width * 360 - 180).astype(np.float32)
        cold = np.clip((np.abs(lat) - 60) / 8, 0, 1)[:, None, None].astype(np.float32)
        colour = colour * (1 - cold * .55) + np.array([188, 190, 178], np.float32) * cold * .55
        dry = np.zeros((height, width), np.float32)
        for west, east, south, north in ((-15, 35, 15, 31), (35, 60, 15, 33), (50, 75, 27, 40), (85, 112, 38, 47),
                                         (12, 25, -28, -18), (-76, -69, -28, -6), (-115, -102, 24, 37)):
            dry = np.maximum(dry, np.clip(1 - np.abs(lon - (west + east) / 2) / ((east - west) / 2 + 4), 0, 1)[None, :]
                             .__mul__(np.clip(1 - np.abs(lat - (south + north) / 2) / ((north - south) / 2 + 3), 0, 1)[:, None]))
        dry = np.clip(dry * 3, 0, 1) * np.clip(1.6 - elev / 1800, 0, 1)
        sand = np.array([186, 160, 108], np.float32)
        colour = colour * (1 - dry[..., None] * .75) + sand * dry[..., None] * .75
        green = land & (elev < 900) & (dry < .2) & (np.abs(lat) < 62)[:, None]
        del dry
    else:
        green = land & (elev < 900)
    forest = (grain(56, 7) * .65 + grain(11, 8) * .35 > .60) & green
    colour[forest] *= np.array([.72, .82, .70], np.float32)
    del forest, green
    distance = ndimage.distance_transform_edt(~land).astype(np.float32) / fine
    sea = np.stack([np.interp(distance, [0, 10, 55, 260], stops_).astype(np.float32) for stops_ in
                    ((112, 66, 44, 30), (150, 104, 76, 52), (156, 122, 98, 76))], -1)
    del distance
    sea *= (1 + (n1 - .5) * .14 + (n3 - .5) * .05)[..., None]
    colour = np.where(land[..., None], colour, sea)
    del sea, n1, n3
    image = Image.fromarray(np.clip(colour, 0, 255).astype(np.uint8))
    del colour
    draw = ImageDraw.Draw(image)
    mask = Image.fromarray(land)
    rivers = Image.new("L", (width, height))
    river_draw = ImageDraw.Draw(rivers)
    for name, wide in (("ne_10m_rivers_lake_centerlines", 4), ("ne_10m_rivers_europe", 2)):
        if proj is not None and name.endswith("europe"):
            continue
        for p in shapes(name, proj, proj is not None):
            river_draw.line(p, fill=255, width=max(1, int(wide * fine)), joint="curve")
    image.paste((84, 128, 150), mask=Image.fromarray((np.asarray(rivers) > 0) & land))
    out = np.array(image)
    del image, rivers
    coast = np.zeros(land.shape, bool)
    coast[:-1] |= land[:-1] != land[1:]
    coast[:, :-1] |= land[:, :-1] != land[:, 1:]
    if fine == 1.0:
        coast = ndimage.binary_dilation(coast)
    out[coast] = (out[coast] * .4 + np.array([222, 208, 170]) * .5).astype(np.uint8)
    return out

def save_ids(ids, path):
    Image.fromarray(np.stack([ids % 256, ids // 256, np.zeros_like(ids)], -1).astype(np.uint8)).save(path, optimize=True)

def world_tiles(picture, ids):
    """Tiles with a few pixels of their neighbours round the edge, and a small overview of the whole."""
    folder = ROOT / "map" / "world"
    folder.mkdir(exist_ok=True)
    for old in folder.glob("*"):
        old.unlink()
    for row in range(WH // TILE):
        rows = np.clip(np.arange(row * TILE - PAD, (row + 1) * TILE + PAD), 0, WH - 1)
        for col in range(WW // TILE):
            cols = np.arange(col * TILE - PAD, (col + 1) * TILE + PAD) % WW
            window = np.ix_(rows, cols)
            Image.fromarray(picture[window]).save(folder / f"t_{col}_{row}.jpg", quality=80)
            if ids[window].any():
                save_ids(ids[window], folder / f"i_{col}_{row}.png")
    Image.fromarray(picture).resize((WW // 4, WH // 4), Image.LANCZOS).save(folder / "overview.jpg", quality=85)
    save_ids(ids[2::4, 2::4], folder / "overview_ids.png")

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

def world_provinces(land, ids, seeds, first_id):
    """Grows the provinces outside western Europe into land nobody has yet."""
    component, _ = ndimage.label(land)
    nearest = {}
    wx = (noise(35, 11, WW, WH) - .5) * 30 + (noise(8, 12, WW, WH) - .5) * 8
    wy = (noise(35, 13, WW, WH) - .5) * 30 + (noise(8, 14, WW, WH) - .5) * 8
    free = land & (ids == 0)
    best = np.full((WH, WW), np.inf, np.float32)
    reach = 150
    for n, seed in enumerate(seeds):
        x, y = project_world(seed["lon"], seed["lat"])
        xi, yi = int(x) % WW, min(max(int(y), 0), WH - 1)
        if not land[yi, xi]:
            y0, x0 = max(0, yi - 40), max(0, xi - 40)
            near = np.argwhere(land[y0:yi + 40, x0:xi + 40])
            if len(near):
                gap = ((near - (yi - y0, xi - x0)) ** 2).sum(1)
                yi, xi = (near[gap.argmin()] + (y0, x0)).tolist()
        seed["at"] = (xi, yi)
        if not land[yi, xi]:
            continue
        rows = slice(max(0, yi - reach), min(WH, yi + reach))
        cols = slice(max(0, xi - reach), min(WW, xi + reach))
        yy, xx = np.mgrid[rows, cols].astype(np.float32)
        d = (xx + wx[rows, cols] - xi) ** 2 + (yy + wy[rows, cols] - yi) ** 2
        take = free[rows, cols] & (component[rows, cols] == component[yi, xi]) & (d < best[rows, cols]) & (d < reach ** 2)
        ids[rows, cols][take] = first_id + n
        best[rows, cols][take] = d[take]
    return ids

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
        shown = {s["key"]: s["shown"] for s in specs}.get(rulers_of.get(q), "")
        if shown not in ("", "-"):
            name = shown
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
        if q in out and not out[q]["dynasty"]:
            out[q]["dynasty"] = "Kin of " + out[q]["name"]
            for other in out.values():
                if other.get("father") and other["father"] in (q, out[q].get("father")) and not other["dynasty"]:
                    other["dynasty"] = out[q]["dynasty"]
    # Rulers that could not be matched to a living Wikidata person are made here and flagged.
    spare = ["Aram", "Bodo", "Kesh", "Tanu", "Varo", "Imre", "Sabo", "Ketu", "Oran", "Yaro", "Mika", "Teva",
             "Ilo", "Nasu", "Pako", "Runo", "Sefu", "Abo", "Chenu", "Dara", "Ekun", "Haru", "Lomi", "Muru"]
    invented = 0
    for spec in specs:
        q = raw["rulers"].get(spec["key"])
        if q in out and not out[q]["death"] and 5 * 365 < START - out[q]["birth"] < 85 * 365:
            continue
        if q:
            notes.append(f"not usable from Wikidata: {spec['label']}")
        q = "x:" + spec["key"]
        name = spec["shown"]
        real = name not in ("", "-")
        if not real:
            name = spare[invented % len(spare)]
            invented += 1
        out[q] = {"key": q, "name": name, "sex": "m", "birth": START - (24 + (invented * 7 + len(name) * 3) % 26) * 365 - len(spec["key"]),
                  "death": 0, "dynasty": "Kin of " + name, "provenance": "inferred" if real else "generated",
                  "culture": "", "faith": ""}
        raw["rulers"][spec["key"]] = q
    for spec in specs:
        ruler = out[raw["rulers"][spec["key"]]]
        if not ruler["dynasty"]:
            ruler["dynasty"] = "Kin of " + ruler["name"]
        family = {ruler["key"], ruler.get("father"), ruler.get("mother")}
        for person in out.values():
            if person["key"] in family or person.get("father") in family or person.get("mother") in family:
                if not person["culture"] or person["key"] == ruler["key"]:
                    person["culture"], person["faith"] = spec["culture"], spec["faith"]
    married = {}
    def marry(a, b):
        x, y = out.get(a), out.get(b)
        if x and y and not x["death"] and not y["death"] and x["sex"] != y["sex"] \
                and a not in married and b not in married:
            married[a], married[b] = b, a
    for key, q in overrides["spouses_at_start"].items():
        assert any(m[0] == raw["rulers"][key] and m[1] == q for m in raw["marriages"]) or raw["rulers"][key].startswith("x:"), key
        marry(raw["rulers"][key], q)
    for a, b, start, end in raw["marriages"]:
        if start and jdn(start) <= START and (not end or jdn(end) > START):
            marry(a, b)
    for q, partner in married.items():
        out[q]["spouse"] = partner
    return out, notes

CAPITALS = {"London": 9, "Paris": 9, "Winchester": 7, "York": 7, "Rouen": 8, "Caen": 6, "Bruges": 8, "Ghent": 7,
            "Cologne": 8, "Milan": 9, "Barcelona": 7, "Toulouse": 7, "Bordeaux": 7, "Orléans": 6, "Canterbury": 6,
            "Dublin": 6, "Verona": 7, "Mainz": 7, "Regensburg": 7, "Santiago": 6, "León": 6, "Lund": 5,
            "Constantinople": 12, "Cairo": 12, "Baghdad": 12, "Kaifeng": 12, "Kyoto": 10, "Cordoba": 9, "Seville": 8,
            "Rome": 9, "Venice": 8, "Kiev": 9, "Novgorod": 8, "Thessalonica": 8, "Antioch": 8, "Damascus": 8,
            "Alexandria": 9, "Isfahan": 9, "Nishapur": 8, "Samarkand": 8, "Ghazni": 8, "Thanjavur": 9, "Angkor": 10,
            "Pagan": 8, "Luoyang": 9, "Hangzhou": 9, "Chengdu": 9, "Gaegyeong": 8, "Thang Long": 7, "Kalyani": 8,
            "Palermo": 8, "Salerno": 7, "Kraków": 7, "Praha": 7, "Esztergom": 7, "Fez": 7, "Kairouan": 7, "Tula": 7}

def finish_provinces(provinces, titles, people, ids, elev, world_ids, world_elev, raw):
    """Terrain, development, sea crossings and the claims that exist in January 1066."""
    def high(ids_, elev_):
        mask = ids_ > 0
        keys, values = ids_[mask], elev_[mask]
        order = np.argsort(keys, kind="stable")
        keys, values = keys[order], values[order]
        starts = np.flatnonzero(np.r_[True, keys[1:] != keys[:-1]])
        return {int(keys[a]): float(np.percentile(values[a:b], 75)) for a, b in zip(starts, np.r_[starts[1:], len(keys)])}
    heights_ = high(world_ids, world_elev)
    heights_.update(high(ids, elev))
    for p in provinces:
        h = heights_.get(p["id"], 0)
        p["terrain"] = "mountains" if h > 1200 else "hills" if h > 350 else "plains"
        p["development"] = CAPITALS.get(p["name"], 2 if p["terrain"] == "mountains" else 4 if p["terrain"] == "plains" else 3)
        p["sea"] = []
    around = WW * WPX
    def distance(a, b):
        dx = abs(a["x"] - b["x"])
        return math.hypot(min(dx, around - dx), a["y"] - b["y"])
    def link(a, b):
        days = 4 + min(90, int(distance(a, b) / 40))
        a["sea"].append([b["id"], days])
        b["sea"].append([a["id"], days])
    coastal = [p for p in provinces if p["coastal"]]
    for i, a in enumerate(coastal):
        for b in coastal[i + 1:]:
            if b["id"] not in a["neighbours"] and distance(a, b) < 620:
                link(a, b)
    for p in provinces:
        if not p["neighbours"] and not p["sea"]:
            other = min((q for q in provinces if q is not p), key=lambda q: distance(p, q))
            if p["coastal"] and other["coastal"]:
                link(p, other)
            else:  # an inland town far from any other: join them by a caravan road
                p["neighbours"].append(other["id"])
                other["neighbours"].append(p["id"])
    for who in ("normandy", "norway"):
        people[raw["rulers"][who]].setdefault("claims", []).append("england")

def main():
    europe = list(rulers())
    beyond = list(world())
    specs = europe + [s for s in beyond if s["tier"] > 0]
    raw = json.loads((CACHE / "people_raw.json").read_text())
    raw["rulers"] = {k: v for k, v in raw["rulers"].items() if k in {s["key"] for s in specs}}
    by_label = {s["label"]: s["key"] for s in specs}
    people, notes = people_of(raw, specs)
    seeds = []
    for line in (HERE / "provinces.tsv").read_text().splitlines():
        if line and not line.startswith("#"):
            name, lon, lat, owner = line.split("\t")
            seeds.append({"name": name, "lon": float(lon), "lat": float(lat), "owner": owner})
    land = land_mask()
    elev = elevation()
    ids, points = province_map(land, seeds)

    # Towns beyond the first region, leaving out any that sit on top of one already placed.
    extra = []
    for spec in beyond:
        owner = spec["liege"] if spec["tier"] == 0 else spec["key"]
        for name, lon, lat in spec["towns"]:
            x, y = project(lon, lat)
            if all(math.hypot(x - a, y - b) > 60 for a, b in points):
                extra.append({"name": name, "lon": lon, "lat": lat, "owner": owner})
    print("world land and height")
    wland = land_mask(project_world, WW, WH)
    welev = elevation_world()
    wids = np.zeros((WH, WW), np.uint16)
    left, top, right, bottom = int(X0 / 2), int(Y0 / 2) - WY0, int(X1 / 2), int(Y1 / 2) - WY0
    small = np.asarray(Image.fromarray(ids).resize((right - left, bottom - top), Image.NEAREST))
    wids[top:bottom, left:right] = np.where(wland[top:bottom, left:right], small, 0)
    first = len(seeds) + 1
    world_provinces(wland, wids, extra, first)
    # Land round the edge of the first region that only a new town can claim.
    big = np.asarray(Image.fromarray(wids[top:bottom, left:right]).resize((WIDTH, HEIGHT), Image.NEAREST))
    ids = np.where(land & (ids == 0) & (big >= first), big, ids).astype(np.uint16)
    # Number only the provinces that ended up with land.
    used = np.zeros(first + len(extra), bool)
    used[np.unique(wids)] = True
    used[np.unique(ids)] = True
    used[:first] = True
    used[0] = False
    table = np.zeros(len(used), np.uint16)
    table[used] = np.arange(1, used.sum() + 1)
    wids, ids = table[wids], table[ids]
    for n, seed in enumerate(extra):
        if used[first + n]:
            seeds.append(seed)
            points.append(to_units(*seed["at"]))
        else:
            notes.append("no land for " + seed["name"])

    near = neighbours(ids)
    for p, others in neighbours(wids).items():
        near.setdefault(p, set()).update(others)
    coastal = set(np.unique(ids[ndimage.binary_dilation(~land, iterations=2) & (ids > 0)]).tolist())
    coastal |= set(np.unique(wids[ndimage.binary_dilation(~wland) & (wids > 0)]).tolist())
    titles, provinces = [], []
    by_key = {s["key"]: s for s in specs}
    holds = {s["owner"] for s in seeds} | {s["liege"] for s in specs}
    for spec in specs:
        if spec["key"] not in holds:
            notes.append("realm with no land left out: " + spec["name"])
            continue
        titles.append({"key": spec["key"], "name": spec["name"], "tier": spec["tier"],
            "holder": raw["rulers"][spec["key"]], "law": spec["law"], "colour": spec["colour"], "playable": True,
            **({"liege": spec["liege"]} if spec["liege"] != "-" else {})})
    for i, seed in enumerate(seeds, 1):
        spec = by_key[seed["owner"]]
        law = spec["law"] if "elective" not in spec["law"] else "male_preference_primogeniture"
        titles.append({"key": f"c{i}", "name": "County of " + seed["name"], "tier": 1,
            "holder": raw["rulers"][seed["owner"]], "law": law, "liege": seed["owner"], "province": i})
        provinces.append({"id": i, "name": seed["name"], "x": int(points[i - 1][0]), "y": int(points[i - 1][1]),
            "culture": spec["culture"], "faith": spec["faith"],
            "neighbours": sorted(near.get(i, ())), "coastal": i in coastal})
    held = {t["holder"] for t in titles}
    for q in [q for q in people if q.startswith("x:") and q not in held]:
        del people[q]
    finish_provinces(provinces, titles, people, ids, elev, wids, welev, raw)
    origin = to_units(0, 0)
    data = {"start": [1066, 1, 6], "people": list(people.values()), "titles": titles, "provinces": provinces,
            "map": {"width": WIDTH, "height": HEIGHT, "world": {"x": round(origin[0]), "y": round(origin[1]), "unit_millionths": round(WPX * 1e6),
                    "width": WW, "height": WH, "tile": TILE, "pad": PAD}},
            "config": {"population_cap": 3000}}
    errors = validate(data)
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    (ROOT / "data" / "scenario_1066.json").write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False, sort_keys=True))
    Image.fromarray(terrain(land, elev)).save(ROOT / "map" / "terrain.jpg", quality=88)
    save_ids(ids, ROOT / "map" / "ids.png")
    del elev
    print("painting the world")
    world_tiles(terrain(wland, welev, project_world, 0.5), wids)
    living = sum(not p["death"] for p in people.values())
    print(f"{len(people)} people ({living} living), {len(provinces)} provinces, {len(titles)} titles")
    named = sorted((s["name"], people[raw["rulers"][s["key"]]]) for s in beyond if s["tier"] > 0 and s["key"] in holds)
    print("; ".join(f"{n}: {p['name']} b.{datetime.date.fromordinal(p['birth'] - 1721425).year} {p['key'][0]}" for n, p in named))
    print("\n".join(n for n in notes if not n.startswith("dropped")), f"\n{len(notes)} corrections")

if __name__ == "__main__":
    main()
