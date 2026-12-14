"""Arte de la interfaz "Arcano": marcos dorados ornamentados, paneles azul verdoso, botones con borde dorado,
medallón de nivel, llamas azules y patrón de fondo. Todo es original y se dibuja con Pillow.
Uso:  python3 tools/art/art_ui.py   (escribe en assets/ui/)"""
import math, random, os
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui")
SS = 4  # supersampling

GOLD_L = (255, 226, 130)
GOLD = (236, 182, 62)
GOLD_D = (150, 98, 24)
OUTLINE = (38, 22, 10)
TEAL_D = (8, 30, 44)
TEAL = (14, 52, 70)
TEAL_L = (24, 86, 108)
CYAN = (60, 190, 215)
CYAN_L = (140, 236, 245)
CYAN_D = (16, 96, 128)


def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def done(im, w, h, name):
    im = im.resize((w, h), Image.LANCZOS)
    im.save(os.path.join(OUT, name))
    print("ok", name, im.size)


def rrect_mask(w, h, r, inset=0):
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle([inset * SS, inset * SS, (w - inset) * SS - 1, (h - inset) * SS - 1],
                                        radius=r * SS, fill=255)
    return m


def vgrad(w, h, top, bottom):
    g = Image.new("RGBA", (w * SS, h * SS))
    px = ImageDraw.Draw(g)
    for y in range(h * SS):
        t = y / max(1, h * SS - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        px.line([(0, y), (w * SS, y)], fill=c)
    return g


def fill_masked(im, mask, layer):
    im.paste(layer, (0, 0), mask)


def ring(im, w, h, r, widths_colors):
    """Dibuja varios marcos concéntricos: lista de (grosor, color) de fuera hacia dentro."""
    inset = 0
    for width, col in widths_colors:
        outer = rrect_mask(w, h, max(r - inset, 2), inset)
        inner = rrect_mask(w, h, max(r - inset - width, 1), inset + width)
        band = ImageChops.subtract(outer, inner)
        im.paste(Image.new("RGBA", im.size, col + (255,)), (0, 0), band)
        inset += width
    return inset


# ---------------------------------------------------------------- panel
def make_panel():
    w = h = 96
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    m = rrect_mask(w, h, 14)
    fill_masked(im, m, vgrad(w, h, TEAL, TEAL_D))
    # marco: contorno oscuro, oro, línea fina clara, sombra interior
    ring(im, w, h, 14, [(1, OUTLINE), (4, GOLD), (1, GOLD_D), (1, GOLD_L), (2, (6, 20, 30))])
    # remates en las esquinas: rombo dorado con gema y zarcillos
    for cx, cy, sx, sy in [(10, 10, 1, 1), (w - 10, 10, -1, 1), (10, h - 10, 1, -1), (w - 10, h - 10, -1, -1)]:
        def P(x, y):
            return ((cx + sx * x) * SS, (cy + sy * y) * SS)
        # zarcillo curvo
        for k in range(24):
            t = k / 23
            x = 3 + 18 * t
            y = 3 + 5 * math.sin(t * math.pi) * (1 - t)
            d.ellipse([P(x, y)[0] - 2.2 * SS * (1 - t * .6), P(x, y)[1] - 2.2 * SS * (1 - t * .6),
                       P(x, y)[0] + 2.2 * SS * (1 - t * .6), P(x, y)[1] + 2.2 * SS * (1 - t * .6)], fill=GOLD + (255,))
            d.ellipse([P(y, x)[0] - 2.2 * SS * (1 - t * .6), P(y, x)[1] - 2.2 * SS * (1 - t * .6),
                       P(y, x)[0] + 2.2 * SS * (1 - t * .6), P(y, x)[1] + 2.2 * SS * (1 - t * .6)], fill=GOLD + (255,))
        d.polygon([P(0, -5), P(5, 0), P(0, 5), P(-5, 0)], fill=OUTLINE + (255,))
        d.polygon([P(0, -4), P(4, 0), P(0, 4), P(-4, 0)], fill=GOLD + (255,))
        d.polygon([P(0, -2.5), P(2.5, 0), P(0, 2.5), P(-2.5, 0)], fill=CYAN + (255,))
        d.polygon([P(0, -2.5), P(1, -1), P(0, 0), P(-1, -1)], fill=CYAN_L + (255,))
    done(im, w, h, "panel.png")


# ---------------------------------------------------------------- botones
def make_button(name, top, bottom, rim_top, rim_bot, shift=0):
    w, h = 64, 48
    im = canvas(w, h)
    m = rrect_mask(w, h, 13)
    fill_masked(im, m, vgrad(w, h, top, bottom))
    ring(im, w, h, 13, [(1, OUTLINE), (3, rim_top), (1, rim_bot)])
    d = ImageDraw.Draw(im)
    # brillo superior
    hl = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle([7 * SS, 6 * SS, (w - 7) * SS, 20 * SS], radius=6 * SS, fill=(255, 255, 255, 46))
    im = Image.alpha_composite(im, hl)
    done(im, w, h, name)


def make_buttons():
    make_button("button_normal.png", CYAN, CYAN_D, GOLD_L, GOLD_D)
    make_button("button_hover.png", CYAN_L, (30, 130, 165), (255, 244, 180), GOLD)
    make_button("button_pressed.png", (20, 120, 150), (10, 60, 90), GOLD, GOLD_D)
    make_button("button_disabled.png", (70, 84, 92), (46, 56, 62), (130, 124, 110), (80, 74, 64))
    # botón de "activado" (toggle): verde azulado claro
    make_button("button_on.png", (110, 232, 170), (24, 130, 96), GOLD_L, GOLD_D)


# ---------------------------------------------------------------- medallón (nivel / poción)
def make_medal():
    w = h = 96
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    c = w * SS // 2

    def circle(r, col):
        d.ellipse([c - r * SS, c - r * SS, c + r * SS, c + r * SS], fill=col + (255,))
    # aro dorado con muescas (ornamento)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        x, y = c + math.cos(a) * 44 * SS, c + math.sin(a) * 44 * SS
        d.ellipse([x - 5 * SS, y - 5 * SS, x + 5 * SS, y + 5 * SS], fill=OUTLINE + (255,))
        d.ellipse([x - 4 * SS, y - 4 * SS, x + 4 * SS, y + 4 * SS], fill=GOLD + (255,))
    circle(43, OUTLINE)
    circle(42, GOLD)
    circle(38, GOLD_D)
    circle(37, GOLD_L)
    circle(35, GOLD)
    circle(31, OUTLINE)
    # interior azul con degradado radial
    for r in range(30, 0, -1):
        t = r / 30
        col = tuple(int(CYAN_L[i] * (1 - t) + CYAN_D[i] * t) for i in range(3))
        circle(r, col)
    hl = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse([c - 20 * SS, c - 27 * SS, c + 14 * SS, c - 6 * SS], fill=(255, 255, 255, 70))
    im = Image.alpha_composite(im, hl)
    done(im, w, h, "medal.png")


# ---------------------------------------------------------------- título (cresta)
def make_banner():
    w, h = 320, 84
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    # alas laterales
    for sx in (1, -1):
        cx = w / 2
        pts = []
        for k in range(30):
            t = k / 29
            x = cx + sx * (118 + 34 * t)
            y = 42 - 22 * math.sin(t * math.pi * .9) - 6 * t
            pts.append((x * SS, y * SS))
        d.line(pts, fill=OUTLINE + (255,), width=9 * SS, joint="curve")
        d.line(pts, fill=GOLD + (255,), width=6 * SS, joint="curve")
        d.line(pts, fill=GOLD_L + (255,), width=2 * SS, joint="curve")
    # gota superior (como la joya del ejemplo)
    cx = w // 2 * SS
    d.polygon([(cx, 2 * SS), (cx + 9 * SS, 18 * SS), (cx, 24 * SS), (cx - 9 * SS, 18 * SS)], fill=OUTLINE + (255,))
    d.polygon([(cx, 4 * SS), (cx + 7 * SS, 17 * SS), (cx, 22 * SS), (cx - 7 * SS, 17 * SS)], fill=GOLD + (255,))
    d.polygon([(cx, 8 * SS), (cx + 4 * SS, 17 * SS), (cx, 20 * SS), (cx - 4 * SS, 17 * SS)], fill=CYAN + (255,))
    # placa central
    pw, ph, py = 232, 52, 26
    x0 = (w - pw) // 2
    plate = Image.new("L", im.size, 0)
    ImageDraw.Draw(plate).rounded_rectangle([x0 * SS, py * SS, (x0 + pw) * SS, (py + ph) * SS], radius=14 * SS, fill=255)
    g = vgrad(w, h, CYAN, CYAN_D)
    im.paste(g, (0, 0), plate)
    # marco de la placa
    for inset, wd, col in [(0, 1, OUTLINE), (1, 4, GOLD), (5, 1, GOLD_D), (6, 1, GOLD_L)]:
        o = Image.new("L", im.size, 0)
        i2 = Image.new("L", im.size, 0)
        ImageDraw.Draw(o).rounded_rectangle([(x0 + inset) * SS, (py + inset) * SS, (x0 + pw - inset) * SS, (py + ph - inset) * SS],
                                            radius=max(14 - inset, 2) * SS, fill=255)
        ImageDraw.Draw(i2).rounded_rectangle([(x0 + inset + wd) * SS, (py + inset + wd) * SS, (x0 + pw - inset - wd) * SS,
                                              (py + ph - inset - wd) * SS], radius=max(14 - inset - wd, 1) * SS, fill=255)
        im.paste(Image.new("RGBA", im.size, col + (255,)), (0, 0), ImageChops.subtract(o, i2))
    hl = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle([(x0 + 12) * SS, (py + 9) * SS, (x0 + pw - 12) * SS, (py + 22) * SS], radius=6 * SS,
                                         fill=(255, 255, 255, 40))
    im = Image.alpha_composite(im, hl)
    done(im, w, h, "banner.png")


# ---------------------------------------------------------------- separador
def make_divider():
    w, h = 256, 20
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    cy = h // 2 * SS
    for sx in (1, -1):
        for k, (wd, col) in enumerate([(5, OUTLINE), (3, GOLD), (1, GOLD_L)]):
            x_end = (w // 2 + sx * 118) * SS
            x_start = (w // 2 + sx * 14) * SS
            d.line([(x_start, cy), (x_end, cy)], fill=col + (255,), width=wd * SS // 2 + 1)
        for t in (118, 128):
            r = 2.5 * SS
            x = (w // 2 + sx * t) * SS
            d.ellipse([x - r, cy - r, x + r, cy + r], fill=GOLD + (255,))
    c = w // 2 * SS
    d.polygon([(c, cy - 9 * SS), (c + 9 * SS, cy), (c, cy + 9 * SS), (c - 9 * SS, cy)], fill=OUTLINE + (255,))
    d.polygon([(c, cy - 7 * SS), (c + 7 * SS, cy), (c, cy + 7 * SS), (c - 7 * SS, cy)], fill=GOLD + (255,))
    d.polygon([(c, cy - 4 * SS), (c + 4 * SS, cy), (c, cy + 4 * SS), (c - 4 * SS, cy)], fill=CYAN + (255,))
    done(im, w, h, "divider.png")


# ---------------------------------------------------------------- estrella
def make_star():
    w = h = 32
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    c = w // 2 * SS
    pts = []
    for k in range(8):
        a = k * math.pi / 4 - math.pi / 2
        r = (15 if k % 2 == 0 else 3.5) * SS
        pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
    d.polygon(pts, fill=(255, 255, 255, 255))
    im = Image.alpha_composite(im.filter(ImageFilter.GaussianBlur(SS * 1.6)), im)
    done(im, w, h, "star.png")


# ---------------------------------------------------------------- llama azul (lateral)
def make_flames():
    w, h = 170, 520
    random.seed(7)
    im = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))

    def tongue(base_y, length, x0, thick, lean, col_outer, col_inner):
        d = ImageDraw.Draw(im)
        pts_top, pts_bot = [], []
        n = 40
        for k in range(n + 1):
            t = k / n
            x = x0 + length * t
            wob = math.sin(t * 5 + base_y * .05) * 10
            y = base_y + lean * t * t + wob * t
            th = thick * (1 - t) ** 0.7 * (1 + 0.15 * math.sin(t * 9))
            pts_top.append((x, y - th))
            pts_bot.append((x, y + th))
        poly = pts_top + pts_bot[::-1]
        d.polygon(poly, fill=col_outer + (255,))
        # núcleo
        core = []
        for (xa, ya), (xb, yb) in zip(pts_top, pts_bot):
            ym = (ya + yb) / 2
            core.append((xa, ym - (yb - ya) * .22))
        core2 = []
        for (xa, ya), (xb, yb) in zip(pts_top, pts_bot):
            ym = (ya + yb) / 2
            core2.append((xa, ym + (yb - ya) * .22))
        d.polygon(core + core2[::-1], fill=col_inner + (255,))

    ys = list(range(50, h * 2 - 50, 84))
    for i, y in enumerate(ys):
        length = random.randint(190, 300)
        thick = random.randint(46, 62)
        lean = random.randint(-70, 70)
        tongue(y, length, 0, thick, lean, (20, 90, 200), (110, 215, 245))
    for i, y in enumerate(ys):
        length = random.randint(120, 190)
        thick = random.randint(26, 38)
        tongue(y + 40, length, 0, thick, random.randint(-40, 40), (40, 160, 235), (200, 245, 255))
    # contorno oscuro
    alpha = im.split()[3]
    edge = alpha.filter(ImageFilter.MaxFilter(7))
    outline = Image.new("RGBA", im.size, (8, 28, 70, 255))
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.paste(outline, (0, 0), edge)
    im = Image.alpha_composite(base, im)
    # resplandor
    glow = im.filter(ImageFilter.GaussianBlur(22))
    glow = ImageChops.multiply(glow, Image.new("RGBA", im.size, (110, 190, 255, 120)))
    im = Image.alpha_composite(glow, im)
    # desvanecer hacia el lado derecho (el lado que toca el borde de la pantalla es el izquierdo)
    fade = Image.new("L", im.size, 255)
    fd = ImageDraw.Draw(fade)
    for x in range(im.size[0]):
        t = x / im.size[0]
        fd.line([(x, 0), (x, im.size[1])], fill=int(255 * min(1.0, (1 - t) * 2.2)))
    a = ImageChops.multiply(im.split()[3], fade)
    im.putalpha(a)
    im = im.resize((w, h), Image.LANCZOS)
    im.save(os.path.join(OUT, "flames.png"))
    print("ok flames.png")


# ---------------------------------------------------------------- patrón de fondo (tileable)
def make_pattern():
    n = 64
    im = Image.new("RGBA", (n * SS, n * SS), TEAL_D + (255,))
    d = ImageDraw.Draw(im)
    line = (20, 74, 96, 255)
    hi = (34, 110, 132, 255)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            c = (n // 2 + ox) * SS, (n // 2 + oy) * SS
            r = 26 * SS
            d.polygon([(c[0], c[1] - r), (c[0] + r, c[1]), (c[0], c[1] + r), (c[0] - r, c[1])], outline=line, width=2 * SS)
            r2 = 15 * SS
            d.polygon([(c[0], c[1] - r2), (c[0] + r2, c[1]), (c[0], c[1] + r2), (c[0] - r2, c[1])], outline=line, width=2 * SS)
            d.ellipse([c[0] - 3 * SS, c[1] - 3 * SS, c[0] + 3 * SS, c[1] + 3 * SS], fill=hi)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            c = (0 + ox) * SS, (0 + oy) * SS
            d.ellipse([c[0] - 2 * SS, c[1] - 2 * SS, c[0] + 2 * SS, c[1] + 2 * SS], fill=hi)
            c = (n // 2 + ox) * SS, (0 + oy) * SS
            d.ellipse([c[0] - 1.5 * SS, c[1] - 1.5 * SS, c[0] + 1.5 * SS, c[1] + 1.5 * SS], fill=line)
    im = im.resize((n, n), Image.LANCZOS)
    im.save(os.path.join(OUT, "pattern.png"))
    print("ok pattern.png")


# ---------------------------------------------------------------- marco de barra (HUD)
def make_barframe():
    w, h = 48, 32
    im = canvas(w, h)
    m = rrect_mask(w, h, 9)
    fill_masked(im, m, vgrad(w, h, (10, 26, 38), (6, 16, 26)))
    ring(im, w, h, 9, [(1, OUTLINE), (2, GOLD), (1, GOLD_D)])
    done(im, w, h, "barframe.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_panel(); make_buttons(); make_medal(); make_banner(); make_divider()
    make_star(); make_flames(); make_pattern(); make_barframe()
