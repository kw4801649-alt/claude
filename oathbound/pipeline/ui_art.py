"""Draws the interface textures (our own art). Run: python3 pipeline/ui_art.py"""
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(__file__).parent.parent / "ui" / "art"
rng = np.random.default_rng(1066)

def grain(w, h, strength, blur=0.0):
    n = Image.fromarray((rng.random((h, w)) * 255).astype(np.uint8))
    if blur:
        n = n.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(n, np.float32)
    return (a - a.mean()) / (a.std() + 1e-6) * strength

def surface(size, top, bottom, mottle=5.0, fine=3.0):
    """A leather-like fill with a soft fall of light from the top."""
    t = np.linspace(0, 1, size)[:, None, None]
    out = np.array(top, np.float32) * (1 - t) + np.array(bottom, np.float32) * t
    out = np.repeat(out, size, 1)
    out += (grain(size, size, mottle, 6) + grain(size, size, fine, .6))[..., None]
    return np.clip(out, 0, 255)

GOLD = [(52, 36, 14), (122, 92, 40), (222, 190, 112), (168, 130, 60), (76, 54, 22)]

def framed(name, size, fill, edge, radius, studs=False, alpha=255, glow=None):
    """A 9-patch: bevelled rim of `edge` colours (outside in), then the fill."""
    scale = 3
    big = size * scale
    mask = lambda inset: _round(big, inset * scale, max(1, radius - inset) * scale)
    base = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    for i, colour in enumerate(edge):
        base.paste(Image.new("RGBA", (big, big), colour + (255,)), mask=mask(i))
    body = Image.fromarray(surface(big, *fill).astype(np.uint8)).convert("RGBA")
    body.putalpha(alpha)
    inner = mask(len(edge))
    base.paste(body, mask=inner)
    # Shadow just inside the rim, so the face sits below the frame.
    soft = Image.composite(Image.new("L", (big, big), 0), Image.new("L", (big, big), 255), inner)
    soft = soft.filter(ImageFilter.GaussianBlur(4 * scale)).point(lambda v: int(v * .75))
    shade = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    shade.putalpha(Image.composite(soft, Image.new("L", (big, big), 0), inner))
    base.alpha_composite(shade)
    d = ImageDraw.Draw(base)
    if glow:
        d.rounded_rectangle([(len(edge) + 1) * scale] * 2 + [big - (len(edge) + 1) * scale] * 2,
                            radius * scale, outline=glow, width=scale)
    if studs:
        for x in (9, size - 9):
            for y in (9, size - 9):
                cx, cy = x * scale, y * scale
                d.polygon([(cx, cy - 13), (cx + 13, cy), (cx, cy + 13), (cx - 13, cy)], fill=(226, 196, 118, 255))
                d.polygon([(cx, cy - 6), (cx + 6, cy), (cx, cy + 6), (cx - 6, cy)], fill=(140, 40, 32, 255))
    base.resize((size, size), Image.LANCZOS).save(OUT / (name + ".png"))

def _round(size, inset, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([inset, inset, size - 1 - inset, size - 1 - inset], radius, fill=255)
    return m

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    framed("panel", 96, ((34, 42, 58), (20, 24, 34)), GOLD + [(18, 14, 8)], 10, studs=True, alpha=250)
    framed("plaque", 64, ((40, 47, 62), (22, 27, 38)), [GOLD[0], GOLD[2], GOLD[4]], 9)
    framed("button", 64, ((72, 56, 38), (42, 32, 22)), [(20, 14, 8), (150, 118, 58), (66, 48, 24)], 8)
    framed("button_down", 64, ((150, 112, 52), (104, 74, 30)), [(20, 14, 8), (240, 214, 140), (120, 88, 34)], 8,
           glow=(255, 232, 160, 150))
    framed("button_off", 64, ((44, 40, 36), (32, 29, 27)), [(18, 14, 10), (86, 74, 50), (40, 34, 24)], 8)
    framed("round", 64, ((52, 60, 78), (24, 28, 40)), GOLD, 32)
    framed("round_on", 64, ((170, 62, 46), (104, 32, 24)), [(52, 36, 14), (240, 214, 140), (255, 236, 176), (168, 130, 60), (76, 54, 22)], 32)
    framed("parchment", 96, ((238, 226, 194), (219, 203, 166)), [GOLD[0], GOLD[2], GOLD[3], (90, 66, 30)], 8, studs=True)
    framed("field", 48, ((20, 22, 30), (28, 31, 42)), [(10, 8, 6), (120, 96, 50)], 7)

if __name__ == "__main__":
    main()
