"""The closest level of the western map: twice the detail, from finer elevation (zoom 9), with
fields and a drawing of each town at its real position. The fields and houses are decoration.
Run after build.py: python3 pipeline/fine.py"""
import json, math
import numpy as np
from PIL import Image, ImageDraw
import paint
from build import ROOT, X0, Y0, WIDTH, HEIGHT, SCALE, TILE, PAD, CACHE, clear

FINE = SCALE * 4  # output pixels per base pixel

def places():
    """[(x, y, development, coastal)] in base pixels."""
    data = json.loads((ROOT / "data" / "scenario_1066.json").read_text())
    return [(X0 + p["x"] / SCALE, Y0 + p["y"] / SCALE, p["development"], p["coastal"])
            for p in data["provinces"] if -50 < p["x"] < WIDTH + 50 and -50 < p["y"] < HEIGHT + 50]

def _noise_seed(x, y):
    return np.random.default_rng((int(x * 31) * 73856093 ^ int(y * 31) * 19349663) & 0xffffffff)

CROPS = ((176, 158, 82), (148, 140, 70), (122, 136, 62), (168, 134, 84), (132, 112, 72), (190, 170, 96))

def fields(image, land, steep, x, y, size, rng):
    """A patchwork of small strip fields round a town."""
    W, H = image.size
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    reach = 58 + size * 6
    for _ in range(int(16 + size * 5)):
        a, r = rng.random() * math.tau, 24 + math.sqrt(rng.random()) * reach
        cx, cy = x + math.cos(a) * r, y + math.sin(a) * r * .8
        if not (2 <= cx < W - 2 and 2 <= cy < H - 2) or not land[int(cy), int(cx)] or steep[int(cy), int(cx)]:
            continue
        turn = rng.random() * math.pi
        ux, uy, long, wide = math.cos(turn), math.sin(turn), 7 + rng.random() * 8, 2.4
        crop = CROPS[rng.integers(len(CROPS))]
        for strip in range(int(rng.integers(2, 5))):
            ox, oy = -uy * wide * 2 * strip, ux * wide * 2 * strip
            corners = [(cx + ox + ux * long * i - uy * wide * j, cy + oy + uy * long * i + ux * wide * j)
                       for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            tone = tuple(int(c * (.9 + .2 * rng.random())) for c in crop)
            d.polygon(corners, fill=tone + (118,), outline=(92, 82, 46, 120))
    cover = np.asarray(layer).copy()
    cover[..., 3] = cover[..., 3] * land
    image.alpha_composite(Image.fromarray(cover))

def house(d, x, y, w, roof):
    d.ellipse((x - w * .3, y + w * .1, x + w * 1.4, y + w * .9), fill=(20, 20, 12, 90))
    d.rectangle((x, y, x + w, y + w * .6), fill=(214, 198, 160, 255), outline=(70, 52, 34, 255))
    d.polygon([(x - 1, y), (x + w / 2, y - w * .55), (x + w + 1, y)], fill=roof, outline=(60, 36, 24, 255))

def town(image, x, y, size, coastal, rng):
    """Houses, a church, and for the greater towns a wall with towers. Drawn at three times the size."""
    n = 3
    side = 150
    big = Image.new("RGBA", (side * n, side * n), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    c = side * n / 2
    radius = (13 + size * 1.7) * n
    walled = size >= 7
    d.ellipse((c - radius, c - radius * .72, c + radius, c + radius * .72), fill=(164, 140, 100, 150))
    houses = []
    for _ in range(int(5 + size * 2.2)):
        a, r = rng.random() * math.tau, math.sqrt(rng.random()) * radius * .8
        houses.append((c + math.cos(a) * r - 4 * n, c + math.sin(a) * r * .7))
    roofs = ((150, 66, 44, 255), (122, 82, 46, 255), (96, 92, 88, 255))
    for hx, hy in sorted(houses, key=lambda h: h[1]):
        house(d, hx, hy, (5 + rng.random() * 3) * n, roofs[rng.integers(3)])
    # The church: nave, tower and spire.
    house(d, c - 7 * n, c - 2 * n, 12 * n, (104, 96, 92, 255))
    d.rectangle((c + 5 * n, c - 10 * n, c + 10 * n, c + 5 * n), fill=(206, 192, 160, 255), outline=(70, 52, 34, 255))
    d.polygon([(c + 4 * n, c - 10 * n), (c + 7.5 * n, c - 19 * n), (c + 11 * n, c - 10 * n)], fill=(84, 78, 80, 255))
    if walled:
        ring = [(c + math.cos(t) * radius * 1.06, c + math.sin(t) * radius * .78)
                for t in np.linspace(0, math.tau, 11)[:-1]]
        d.line(ring + ring[:2], fill=(92, 82, 66, 255), width=4 * n, joint="curve")
        d.line(ring + ring[:2], fill=(188, 176, 148, 255), width=2 * n, joint="curve")
        for tx, ty in ring:
            d.rectangle((tx - 3 * n, ty - 7 * n, tx + 3 * n, ty + 3 * n), fill=(196, 184, 156, 255), outline=(76, 66, 52, 255), width=n)
    if coastal:
        for i in range(2):
            bx, by = c - radius - 6 * n + i * 13 * n, c + radius * .7 + i * 5 * n
            d.polygon([(bx, by), (bx + 12 * n, by), (bx + 9 * n, by + 4 * n), (bx + 3 * n, by + 4 * n)], fill=(86, 58, 38, 255))
            d.line((bx + 6 * n, by, bx + 6 * n, by - 9 * n), fill=(70, 50, 34, 255), width=n)
            d.polygon([(bx + 6 * n, by - 9 * n), (bx + 11 * n, by - 4 * n), (bx + 6 * n, by - 2 * n)], fill=(226, 216, 190, 255))
    wide = int(side * 1.5)
    small = big.resize((wide, wide), Image.LANCZOS)
    image.alpha_composite(small, (int(x - wide / 2), int(y - wide / 2)))

def decorate(picture, land, x0, y0, w, h, towns):
    """Adds fields and towns to one painted block. Seeded by position, so neighbouring blocks agree."""
    reach = 150
    near = []
    for px, py, size, coastal in towns:
        lx, ly = (px - x0) * FINE, (py - y0) * FINE
        if -reach < lx < w + reach and -reach < ly < h + reach:
            near.append((lx, ly, size, coastal, px, py))
    if not near:
        return picture
    pad = reach
    canvas = Image.fromarray(np.pad(picture, ((pad, pad), (pad, pad), (0, 0)), mode="edge")).convert("RGBA")
    big_land = np.pad(land, pad, mode="edge")
    rough = picture.astype(np.float32).mean(-1)
    gy, gx = np.gradient(rough)
    from scipy import ndimage
    steep = np.pad(ndimage.uniform_filter(np.hypot(gx, gy), 9) > 13, pad, mode="edge")
    near.sort(key=lambda t: (t[5], t[4]))
    for lx, ly, size, _coastal, px, py in near:
        fields(canvas, big_land, steep, lx + pad, ly + pad, size, _noise_seed(px, py))
    for lx, ly, size, coastal, px, py in near:
        if -pad < lx < w + pad and -pad < ly < h + pad:
            town(canvas, lx + pad, ly + pad, size, coastal, _noise_seed(py, px))
    return np.asarray(canvas.convert("RGB"))[pad:pad + h, pad:pad + w]

TOWNS = []

def _block(job):
    out, col, row, x0, y0, side = job
    picture, land = paint.paint(x0, y0, side, side, FINE, 9, rough=.18, relief=.8)
    if land.mean() > .002:
        Image.fromarray(decorate(picture, land, x0, y0, side, side, TOWNS)).save(out, quality=82)
    return float(land.mean())

def main(only=()):
    """Paints every tile, or only the columns named on the command line."""
    import multiprocessing
    folder = ROOT / "map" / "fine"
    if not only:
        clear(folder)
    TOWNS.extend(places())
    width, height = WIDTH * 4, HEIGHT * 4
    jobs = []
    for row in range(math.ceil(height / TILE)):
        for col in range(math.ceil(width / TILE)):
            if only and col not in only:
                continue
            jobs.append((folder / f"{col}_{row}.jpg", col, row, X0 + (col * TILE - PAD) / FINE,
                         Y0 + (row * TILE - PAD) / FINE, TILE + 2 * PAD))
    paint.fetch_dem(9, X0, Y0, X0 + width / FINE, Y0 + height / FINE)
    for name in ("ne_10m_land", "ne_10m_lakes", "ne_10m_rivers_lake_centerlines", "ne_10m_rivers_europe"):
        paint.shapes(name)
    paint.earth()
    with multiprocessing.get_context("fork").Pool(4) as pool:
        for i, _ in enumerate(pool.imap_unordered(_block, jobs), 1):
            if i % 40 == 0:
                print(i, "of", len(jobs), flush=True)
    print("done", len(list(folder.glob("*.jpg"))), "tiles")

if __name__ == "__main__":
    import sys
    main(tuple(int(a) for a in sys.argv[1:]))
