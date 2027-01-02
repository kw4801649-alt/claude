"""Paints the ground, block by block, at any scale. Coordinates are Web Mercator pixels at zoom 7
("base pixels"); scale is output pixels per base pixel. Land colour: Natural Earth II. Relief and
sea depth: Terrain Tiles. Coasts, lakes, rivers: Natural Earth."""
import functools, io, math, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np, shapefile
from PIL import Image, ImageDraw
from scipy import ndimage
from fetch_people import CACHE

Image.MAX_IMAGE_PIXELS = None
N7 = 256 * 2 ** 7

def merc(lon, lat):
    lat = max(-82, min(82, lat))
    return ((lon + 180) / 360 * N7, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * N7)

def download(url, name):
    path = CACHE / name
    if not path.exists():
        for attempt in range(4):
            try:
                with urllib.request.urlopen(url, timeout=120) as response:
                    data = response.read()
                break
            except Exception:
                if attempt == 3:
                    raise
        path.write_bytes(data)
    return path

def dem_path(z, tx, ty):
    """The tile on disk, fetched again if what arrived is not a whole picture."""
    name = f"dem_{z}_{tx}_{ty}.png"
    for attempt in range(4):
        path = download(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png", name)
        try:
            with Image.open(path) as image:
                image.load()
            return path
        except Exception:
            path.unlink()
    raise RuntimeError("cannot fetch a good copy of " + name)

def fetch_dem(z, x0, y0, x1, y1):
    """Downloads ahead every tile covering a rectangle of base pixels."""
    f = 2 ** (z - 7) / 256
    wanted = [(z, tx % 2 ** z, ty) for tx in range(int(x0 * f), int(math.ceil(x1 * f)))
              for ty in range(int(y0 * f), int(math.ceil(y1 * f)))]
    with ThreadPoolExecutor(16) as pool:
        list(pool.map(lambda t: dem_path(*t), wanted))

@functools.lru_cache(maxsize=1500)
def heights(z, tx, ty):
    a = np.asarray(Image.open(dem_path(z, tx, ty)).convert("RGB"), np.float32)
    return a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768

def elevation(z, x0, y0, w, h, scale):
    """Heights for a block of w x h output pixels whose corner is (x0, y0) in base pixels."""
    f = 2 ** (z - 7)
    sx0, sy0, sx1, sy1 = x0 * f, y0 * f, (x0 + w / scale) * f, (y0 + h / scale) * f
    tx0, ty0, tx1, ty1 = int(sx0 // 256) - 0, int(sy0 // 256), int((sx1 + 1) // 256), int((sy1 + 1) // 256)
    mosaic = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            mosaic[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = \
                heights(z, tx % 2 ** z, max(0, min(ty, 2 ** z - 1)))
    box = (sx0 - tx0 * 256, sy0 - ty0 * 256, sx1 - tx0 * 256, sy1 - ty0 * 256)
    out = np.asarray(Image.fromarray(mosaic).resize((w, h), Image.BICUBIC, box=box))
    # The source tiles do not quite agree at longitude 0: a step of a few metres that shading turns
    # into a ruled line. Smooth it away in a narrow band.
    meridian = (N7 / 2 - x0) * scale
    if z >= 9 and -24 < meridian < w + 24:
        soft = ndimage.uniform_filter1d(out, 17, axis=1)
        away = np.abs(np.arange(w) + .5 - meridian)
        mix = np.clip((24 - away) / 12, 0, 1).astype(np.float32)
        out = out + (soft - out) * mix
    return out

@functools.lru_cache(maxsize=1)
def earth():
    return np.asarray(Image.open(CACHE / "NE2_HR_LC_SR_W.tif").convert("RGB"))

def land_colour(x0, y0, w, h, scale):
    source = earth()
    sh, sw = source.shape[:2]
    # Longitude is linear; latitude has to be worked back from the Mercator row.
    xs = (x0 + (np.arange(w) + .5) / scale) / N7 * sw - .5
    rows = (y0 + (np.arange(h) + .5) / scale) / N7
    lat = np.degrees(np.arctan(np.sinh(np.pi * (1 - 2 * rows))))
    ys = (90 - lat) / 180 * sh - .5
    def pick(values, size, wrap):
        low = np.floor(values).astype(np.int64)
        frac = (values - low).astype(np.float32)
        a, b = (low % size, (low + 1) % size) if wrap else (np.clip(low, 0, size - 1), np.clip(low + 1, 0, size - 1))
        return a, b, frac
    xa, xb, fx = pick(xs, sw, True)
    ya, yb, fy = pick(ys, sh, False)
    upper = source[ya[:, None], xa] * (1 - fx)[None, :, None] + source[ya[:, None], xb] * fx[None, :, None]
    lower = source[yb[:, None], xa] * (1 - fx)[None, :, None] + source[yb[:, None], xb] * fx[None, :, None]
    return (upper * (1 - fy)[:, None, None] + lower * fy[:, None, None]).astype(np.float32), lat.astype(np.float32)

GRID = np.random.default_rng(7).random((512, 512)).astype(np.float32)

def noise(x0, y0, w, h, scale, cell, shift=0):
    """Value noise fixed to the ground, so blocks and levels join without seams."""
    xs = (x0 + np.arange(w) / scale) / cell + shift * 37.3
    ys = (y0 + np.arange(h) / scale) / cell + shift * 91.7
    xi, yi = np.floor(xs).astype(np.int64), np.floor(ys).astype(np.int64)
    fx, fy = (xs - xi).astype(np.float32), (ys - yi).astype(np.float32)
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = GRID[(yi % 512)[:, None], xi % 512]
    b = GRID[(yi % 512)[:, None], (xi + 1) % 512]
    c = GRID[((yi + 1) % 512)[:, None], xi % 512]
    d = GRID[((yi + 1) % 512)[:, None], (xi + 1) % 512]
    return (a * (1 - fx) + b * fx) * (1 - fy)[:, None] + (c * (1 - fx) + d * fx) * fy[:, None]

@functools.lru_cache(maxsize=None)
def shapes(name):
    """[(bbox, points in base pixels)] for one Natural Earth layer."""
    archive = download(f"https://naciscdn.org/naturalearth/10m/physical/{name}.zip", name + ".zip")
    out = []
    with zipfile.ZipFile(archive) as z:
        reader = shapefile.Reader(shp=io.BytesIO(z.read(name + ".shp")), shx=io.BytesIO(z.read(name + ".shx")))
        for shape in reader.shapes():
            ends = list(shape.parts) + [len(shape.points)]
            for a, b in zip(ends, ends[1:]):
                pts = np.array([merc(*p[:2]) for p in shape.points[a:b]])
                out.append(((*pts.min(0), *pts.max(0)), pts))
    return out

def draw_layer(draw, name, x0, y0, w, h, scale, **line):
    x1, y1 = x0 + w / scale, y0 + h / scale
    for (ax, ay, bx, by), pts in shapes(name):
        if bx < x0 - 4 or ax > x1 + 4 or by < y0 - 4 or ay > y1 + 4:
            continue
        local = ((pts - (x0, y0)) * scale).ravel().tolist()
        if line:
            draw.line(local, joint="curve", **line)
        elif len(pts) > 2:
            draw.polygon(local, fill=255 if name != "ne_10m_lakes" else 0)

def land_mask(x0, y0, w, h, scale):
    """How much of each pixel is land, 0 to 1: drawn at twice the size so coasts come out smooth."""
    image = Image.new("L", (w * 2, h * 2), 0)
    draw = ImageDraw.Draw(image)
    draw_layer(draw, "ne_10m_land", x0, y0, w * 2, h * 2, scale * 2)
    draw_layer(draw, "ne_10m_lakes", x0, y0, w * 2, h * 2, scale * 2)
    return np.asarray(image.resize((w, h), Image.BOX), np.float32) / 255.0

def tree_stamps(size):
    """A few small painted trees: shadow, crown, lit side."""
    out = []
    for n, (dark, mid, lit) in enumerate((((38, 52, 30), (62, 84, 44), (104, 124, 66)),
                                          ((30, 46, 32), (48, 72, 46), (86, 108, 68)),
                                          ((46, 56, 28), (76, 90, 42), (122, 132, 64)))):
        big = Image.new("RGBA", (size * 4, size * 4), (0, 0, 0, 0))
        d = ImageDraw.Draw(big)
        s = size * 4
        d.ellipse((s * .28, s * .46, s * .98, s * .92), fill=(20, 24, 12, 110))
        if n == 1:  # conifer
            d.polygon([(s * .45, s * .02), (s * .82, s * .74), (s * .08, s * .74)], fill=mid + (255,))
            d.polygon([(s * .45, s * .02), (s * .45, s * .74), (s * .08, s * .74)], fill=lit + (255,))
        else:
            d.ellipse((s * .08, s * .08, s * .80, s * .78), fill=dark + (255,))
            d.ellipse((s * .10, s * .08, s * .72, s * .68), fill=mid + (255,))
            d.ellipse((s * .16, s * .12, s * .46, s * .42), fill=lit + (255,))
        out.append(big.resize((size, size), Image.LANCZOS))
    return out

def paint(x0, y0, w, h, scale, dem_zoom, margin=24, rough=1.0, relief=1.0):
    """An RGB block and its land mask."""
    W, H = w + 2 * margin, h + 2 * margin
    ox, oy = x0 - margin / scale, y0 - margin / scale
    cover = land_mask(ox, oy, W, H, scale)
    land = cover > .5
    elev = elevation(dem_zoom, ox, oy, W, H, scale)
    colour, lat = land_colour(ox, oy, W, H, scale)
    def grain(cell, shift=0):
        return noise(ox, oy, W, H, scale, cell, shift)
    # Land: richer, a touch warmer than the source.
    grey = colour @ np.array([.3, .59, .11], np.float32)
    ground = grey[..., None] + (colour - grey[..., None]) * 1.2
    ground = (ground - 128) * 1.12 + 101
    ground *= np.array([1.02, .97, .86], np.float32)
    # Relief, lit from the north-west with a second softer light; lowlands get gentle texture too.
    metres = 40075016 / N7 / scale * np.cos(np.radians(lat))[:, None]
    bumps = elev + ((grain(9 / max(scale, 1), 1) - .5) * 60 + (grain(3.2, 2) - .5) * 24) * rough
    gy, gx = np.gradient(np.clip(bumps, -50, 9000))
    gx, gy = gx / metres * 7.0 * relief, gy / metres * 7.0 * relief
    shade = (gx * .75 + gy * .75) / np.sqrt(1 + gx * gx + gy * gy)
    ground *= np.clip(1 + shade * .75, .45, 1.55).astype(np.float32)[..., None]
    del gx, gy, shade, bumps
    snow = np.clip((elev - (4800 - np.abs(lat)[:, None] * 55)) / 600, 0, 1)[..., None]
    ground = ground * (1 - snow) + np.array([238, 240, 244], np.float32) * snow
    ground *= (1 + (grain(46, 3) - .5) * .14 + (grain(9, 4) - .5) * .10 + (grain(1.1, 5) - .5) * .09)[..., None]
    # Sea: colour by depth, a pale shelf against the shore, slow swell.
    depth = np.clip(-elev, 0, 7000)
    offshore = ndimage.distance_transform_edt(~land).astype(np.float32) / scale
    sea = np.stack([np.interp(depth, [0, 60, 200, 1500, 4000, 7000], channel).astype(np.float32) for channel in
                    ((66, 52, 38, 26, 21, 16), (112, 96, 78, 57, 46, 37), (128, 119, 106, 87, 73, 62))], -1)
    shelf = np.exp(-offshore / 4.0)[..., None]
    sea = sea * (1 - shelf * .7) + np.array([112, 156, 156], np.float32) * shelf * .7
    sea *= (1 + (grain(70, 6) - .5) * .10 + (grain(12, 7) - .5) * .06 + (grain(2.0, 8) - .5) * .05)[..., None]
    surf = np.clip(1 - np.abs(offshore - 5.5) / .7, 0, 1) * (grain(3, 9) > .45)
    sea += surf[..., None] * 24
    out = ground * cover[..., None] + sea * (1 - cover[..., None])
    image = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    del out, ground, sea
    # Rivers, wider for greater ones.
    water = Image.new("L", (W * 2, H * 2), 0)
    draw = ImageDraw.Draw(water)
    for name, wide in (("ne_10m_rivers_lake_centerlines", 1.5), ("ne_10m_rivers_europe", .7)):
        draw_layer(draw, name, ox, oy, W * 2, H * 2, scale * 2, fill=255, width=max(2, round(wide * scale * 2)))
    water = np.asarray(water.resize((W, H), Image.BOX))
    image.paste((62, 108, 132), mask=Image.fromarray((water * cover).astype(np.uint8)))
    water = water > 60
    # Forests: painted trees on green lowland, thicker in some places than others.
    greenness = colour[..., 1] - (colour[..., 0] + colour[..., 2]) / 2
    wood = land & ~water & (greenness > 2) & (elev < 1900) & (np.abs(lat)[:, None] < 68) \
        & (grain(38, 10) * .7 + grain(9, 11) * .3 + np.clip(greenness - 8, -6, 14) / 220 > .66)
    size = 9
    stamps = tree_stamps(size)
    step = 5
    # The jittered grid is fixed to the ground so trees match across block edges.
    gx0, gy0 = int(math.floor(ox * scale / step)), int(math.floor(oy * scale / step))
    for j in range(gy0, gy0 + H // step + 2):
        for i in range(gx0, gx0 + W // step + 2):
            key = (i * 73856093 ^ j * 19349663) & 0xffffff
            x = int(i * step + key % 5 - ox * scale)
            y = int(j * step + (key >> 8) % 4 - oy * scale)
            if 0 <= x < W and 0 <= y < H and wood[y, x] and (key >> 16) % 3:
                stamp = stamps[(key >> 4) % 3]
                image.paste(stamp, (x - size // 2, y - size // 2), stamp)
    # Coastline.
    edge = np.zeros_like(land)
    edge[:-1] |= land[:-1] != land[1:]
    edge[:, :-1] |= land[:, :-1] != land[:, 1:]
    array = np.array(image)
    array[edge] = (array[edge] * .5 + np.array([214, 200, 160]) * .5).astype(np.uint8)
    return array[margin:margin + h, margin:margin + w], land[margin:margin + h, margin:margin + w]

# --- whole levels ----------------------------------------------------------

def _block(job):
    out, x0, y0, w, h, scale, dem_zoom = job
    picture, land = paint(x0, y0, w, h, scale, dem_zoom)
    np.save(out, picture)
    return float(land.mean())

def blocks(folder, x0, y0, width, height, scale, dem_zoom, tile, pad, wrap=False):
    """Paints width x height output pixels from base corner (x0, y0) as padded tiles kept in folder
    as .npy files. Returns {(col, row): (path, land share)}."""
    folder.mkdir(parents=True, exist_ok=True)
    cols, rows = math.ceil(width / tile), math.ceil(height / tile)
    jobs, keys = [], []
    for row in range(rows):
        for col in range(cols):
            out = folder / f"{col}_{row}.npy"
            keys.append((col, row))
            jobs.append((out, x0 + (col * tile - pad) / scale, y0 + (row * tile - pad) / scale,
                         tile + 2 * pad, tile + 2 * pad, scale, dem_zoom))
    fetch_dem(dem_zoom, x0, y0, x0 + width / scale, y0 + height / scale)
    for name in ("ne_10m_land", "ne_10m_lakes", "ne_10m_rivers_lake_centerlines", "ne_10m_rivers_europe"):
        shapes(name)
    earth()  # loaded once, before the workers split off
    import multiprocessing
    with multiprocessing.get_context("fork").Pool(4) as pool:
        shares = pool.map(_block, jobs, chunksize=1)
    return {key: (job[0], share) for key, job, share in zip(keys, jobs, shares)}
