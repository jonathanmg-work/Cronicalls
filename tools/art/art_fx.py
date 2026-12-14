"""Efectos extra: media luna del tajo (assets/fx/slash.png) y anillo de energía (assets/fx/ring.png)."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fx")
SS = 4

def slash():
    w, h = 160, 96
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # media luna: diferencia de dos círculos; el arco abre hacia la derecha (+x)
    cx, cy, r = 30 * SS, h * SS / 2, 44 * SS
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, 255))
    off = 14 * SS
    r2 = 40 * SS
    cut = Image.new("L", im.size, 0)
    ImageDraw.Draw(cut).ellipse([cx - off - r2 + 8 * SS, cy - r2, cx - off + r2 + 8 * SS, cy + r2], fill=255)
    a = im.split()[3]
    a = Image.composite(Image.new("L", im.size, 0), a, cut)
    # solo la mitad derecha del arco
    half = Image.new("L", im.size, 0)
    ImageDraw.Draw(half).rectangle([cx, 0, w * SS, h * SS], fill=255)
    from PIL import ImageChops
    a = ImageChops.multiply(a, half)
    im2 = Image.new("RGBA", im.size, (255, 250, 220, 0))
    im2.putalpha(a)
    glow = im2.filter(ImageFilter.GaussianBlur(5 * SS))
    out = Image.alpha_composite(glow, im2)
    out.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, "slash.png"))
    print("ok slash.png")

def ring():
    n = 128
    im = Image.new("RGBA", (n * SS, n * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n * SS // 2
    for r, a in [(60, 60), (56, 140), (52, 255), (48, 140), (44, 50)]:
        d.ellipse([c - r * SS, c - r * SS, c + r * SS, c + r * SS], outline=(255, 235, 160, a), width=3 * SS)
    out = Image.alpha_composite(im.filter(ImageFilter.GaussianBlur(3 * SS)), im)
    out.resize((n, n), Image.LANCZOS).save(os.path.join(OUT, "ring.png"))
    print("ok ring.png")

if __name__ == "__main__":
    slash(); ring()
