"""Props suaves (arbustos, rocas, árboles, casas, antorchas) y texturas de efectos. Supersampling x4."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import math, random

SS = 4
OL = (30, 38, 34, 255)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def sh(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def ell(self, cx, cy, rx, ry, fill, outline=None, ow=1.6):
        s = SS
        if outline:
            r = ow
            self.d.ellipse([(cx - rx - r) * s, (cy - ry - r) * s, (cx + rx + r) * s, (cy + ry + r) * s], fill=outline)
        self.d.ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=fill)

    def poly(self, pts, fill, outline=None, ow=1.6):
        s = SS
        p = [(x * s, y * s) for x, y in pts]
        if outline:
            self.d.polygon(p, fill=fill)
            self.d.line(p + [p[0]], fill=outline, width=int(ow * s), joint="curve")
            for x, y in p:
                self.d.ellipse([x - ow * s / 2, y - ow * s / 2, x + ow * s / 2, y + ow * s / 2], fill=outline)
        else:
            self.d.polygon(p, fill=fill)

    def rrect(self, x0, y0, x1, y1, fill, r=3, outline=None, ow=1.6):
        s = SS
        if outline:
            self.d.rounded_rectangle([(x0 - ow) * s, (y0 - ow) * s, (x1 + ow) * s, (y1 + ow) * s], radius=(r + ow) * s, fill=outline)
        self.d.rounded_rectangle([x0 * s, y0 * s, x1 * s, y1 * s], radius=r * s, fill=fill)

    def line(self, pts, fill, w=1.5):
        s = SS
        self.d.line([(x * s, y * s) for x, y in pts], fill=fill, width=max(1, int(w * s)), joint="curve")

    def shadow(self, cx, cy, rx, ry, alpha=95):
        layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        s = SS
        d.ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=(10, 20, 15, alpha))
        layer = layer.filter(ImageFilter.GaussianBlur(ry * s * 0.35))
        self.img = Image.alpha_composite(layer, self.img)
        self.d = ImageDraw.Draw(self.img)

    def done(self, shade=True):
        out = self.img.resize((self.w, self.h), Image.LANCZOS)
        if shade:
            a = np.asarray(out).astype(np.float32)
            g = np.linspace(1.08, 0.88, self.h)[:, None, None]
            a[..., :3] = np.clip(a[..., :3] * g, 0, 255)
            out = Image.fromarray(a.astype(np.uint8), "RGBA")
        return out


# ------------------------------------------------------------------ arbustos

def bush(variant=0, seed=1):
    W, H = 88, 68
    rnd = random.Random(seed)
    cv = Canvas(W, H)
    base = [(70, 150, 62), (46, 118, 58), (84, 160, 70)][variant % 3]
    base = base + (255,)
    cv.shadow(44, 58, 34, 8)
    # masa: círculos solapados, de atrás hacia delante
    blobs = [(22, 42, 17), (66, 42, 17), (44, 34, 22), (30, 30, 16), (58, 30, 16), (44, 46, 20)]
    for cx, cy, r in blobs:
        cv.ell(cx, cy, r, r * 0.92, sh(base, 0.82), OL, 1.8)
    for cx, cy, r in blobs:
        cv.ell(cx, cy, r * 0.96, r * 0.88, base)
    for cx, cy, r in blobs[2:5]:
        cv.ell(cx - r * 0.25, cy - r * 0.35, r * 0.55, r * 0.4, sh(base, 1.22))
    # hojas oscuras (pinceladas)
    for _ in range(16):
        x, y = rnd.uniform(14, 74), rnd.uniform(28, 56)
        cv.line([(x, y), (x + rnd.uniform(3, 6), y - rnd.uniform(2, 4))], sh(base, 0.6), 1.4)
    if variant == 2:   # flores
        for _ in range(9):
            x, y = rnd.uniform(18, 70), rnd.uniform(24, 52)
            col = rnd.choice([(255, 240, 240), (255, 200, 90), (255, 140, 170)]) + (255,)
            cv.ell(x, y, 2.3, 2.3, col, OL, 0.8)
    return cv.done()


# ------------------------------------------------------------------ rocas

def rock(variant=0, seed=3):
    W, H = 80, 60
    rnd = random.Random(seed + variant * 11)
    cv = Canvas(W, H)
    cv.shadow(40, 50, 30, 7)
    n = 9
    cx, cy = 40, 34
    rx, ry = (26, 20) if variant != 2 else (20, 17)
    pts = []
    for i in range(n):
        a = i / n * math.tau
        k = rnd.uniform(0.82, 1.08)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k * (1 if math.sin(a) < 0 else 0.8)))
    base = (126, 150, 168, 255)
    cv.poly(pts, base, OL, 2.0)
    # cara superior clara y lateral oscura
    top = [(x * 0.78 + cx * 0.22, y * 0.78 + (cy - 6) * 0.22 - 3) for x, y in pts if y < cy + 4]
    if len(top) >= 3:
        cv.poly(top, sh(base, 1.22))
    cv.poly([(x, y) for x, y in pts if x > cx + 4 and y > cy - 4] + [(cx + 4, cy + 12)], sh(base, 0.72))
    for _ in range(3):
        x, y = rnd.uniform(cx - 12, cx + 10), rnd.uniform(cy - 8, cy + 6)
        cv.line([(x, y), (x + rnd.uniform(4, 8), y + rnd.uniform(-1, 3))], sh(base, 0.6), 1.2)
    # musgo
    for _ in range(4):
        x, y = rnd.uniform(cx - 16, cx + 12), cy - ry * 0.7 + rnd.uniform(-1, 3)
        cv.ell(x, y, rnd.uniform(3, 6), 2.2, (92, 160, 78, 255))
    return cv.done()


# ------------------------------------------------------------------ árboles

def tree(variant=0, seed=5):
    W, H = 124, 156
    rnd = random.Random(seed + variant * 7)
    cv = Canvas(W, H)
    leaf = [(64, 156, 70), (44, 120, 78)][variant % 2]
    leaf = leaf + (255,)
    bark = (118, 78, 48, 255)
    cv.shadow(62, 142, 40, 9, 110)
    # tronco
    cv.poly([(52, 144), (56, 90), (68, 90), (74, 144), (82, 148), (44, 148)], bark, OL, 2.0)
    cv.poly([(55, 140), (58, 96), (62, 96), (60, 140)], sh(bark, 1.25))
    cv.line([(66, 100), (68, 130)], sh(bark, 0.7), 1.4)
    # copa: bloques de círculos, de atrás hacia delante
    clusters = [(34, 66, 28), (90, 66, 28), (62, 36, 36), (44, 44, 26), (80, 46, 26), (62, 72, 30), (30, 86, 20), (94, 86, 20)]
    for cx, cy, r in clusters:
        cv.ell(cx, cy, r, r * 0.92, sh(leaf, 0.72), OL, 2.0)
    for cx, cy, r in clusters:
        cv.ell(cx, cy, r * 0.97, r * 0.89, sh(leaf, 0.9))
    for cx, cy, r in clusters:
        cv.ell(cx - r * 0.12, cy - r * 0.18, r * 0.78, r * 0.68, leaf)
    for cx, cy, r in [(48, 30, 20), (74, 34, 16), (32, 58, 14), (88, 56, 12)]:
        cv.ell(cx - 3, cy - 4, r * 0.7, r * 0.5, sh(leaf, 1.25))
    for cx, cy, r in [(50, 26, 9), (36, 54, 6)]:
        cv.ell(cx, cy, r, r * 0.55, sh(leaf, 1.5))
    for _ in range(22):   # pinceladas de hojas
        x, y = rnd.uniform(18, 106), rnd.uniform(24, 96)
        cv.line([(x, y), (x + rnd.uniform(4, 8), y - rnd.uniform(2, 5))], sh(leaf, 0.62), 1.6)
    if variant == 0:
        for _ in range(7):
            x, y = rnd.uniform(26, 98), rnd.uniform(34, 92)
            cv.ell(x, y, 2.6, 2.6, (255, 120, 130, 255), OL, 0.8)
    return cv.done()


# ------------------------------------------------------------------ casa

def house():
    W, H = 288, 252
    cv = Canvas(W, H)
    cv.shadow(144, 236, 120, 12, 90)
    stone, wall, beam = (150, 148, 150, 255), (238, 214, 168, 255), (116, 78, 52, 255)
    roof, roof2 = (196, 78, 62, 255), (226, 110, 82, 255)
    # base de piedra
    cv.rrect(12, 190, 276, 238, stone, 3, OL, 2.2)
    for i in range(14):
        x = 16 + i * 19
        cv.rrect(x, 196, x + 16, 208, sh(stone, 1.12), 3)
        cv.rrect(x + 9, 218, x + 25, 230, sh(stone, 0.9), 3)
    # pared
    cv.rrect(20, 104, 268, 196, wall, 3, OL, 2.2)
    for x in (20, 104, 184, 262):
        cv.rrect(x, 104, x + 8, 196, beam, 2)
    cv.rrect(20, 104, 268, 112, beam, 2)
    cv.rrect(20, 148, 268, 154, beam, 2)
    # ventanas
    for x0 in (44, 190):
        cv.rrect(x0, 122, x0 + 56, 176, beam, 4, OL, 2)
        cv.rrect(x0 + 5, 127, x0 + 51, 171, (255, 226, 130, 255), 3)
        cv.rrect(x0 + 5, 127, x0 + 51, 149, (255, 244, 190, 255), 3)
        cv.rrect(x0 + 25, 127, x0 + 31, 171, beam, 1)
        cv.rrect(x0 + 5, 146, x0 + 51, 152, beam, 1)
        cv.rrect(x0 - 4, 176, x0 + 60, 186, sh(beam, 0.9), 3, OL, 1.4)
        for fx in range(5):
            cv.ell(x0 + 6 + fx * 11, 174, 4, 4, [(255, 130, 160), (255, 220, 100), (255, 255, 255)][fx % 3] + (255,), OL, 0.8)
    # puerta
    cv.rrect(116, 138, 172, 196, beam, 24, OL, 2.2)
    cv.rrect(122, 144, 166, 196, sh(beam, 1.2), 20)
    for x in (134, 144, 154):
        cv.rrect(x, 150, x + 2, 196, sh(beam, 0.85), 1)
    cv.ell(160, 172, 3, 3, (250, 210, 80, 255), OL, 0.8)
    # tejado
    cv.poly([(0, 112), (46, 30), (242, 30), (288, 112)], roof, OL, 2.6)
    for r in range(5):
        y = 38 + r * 15
        xl = 46 - (y - 30) * 0.55
        xr = 242 + (y - 30) * 0.55
        x = xl
        while x < xr:
            cv.rrect(x, y, min(x + 20, xr), y + 13, roof2 if (int(x / 20) + r) % 2 == 0 else sh(roof2, 0.92), 5)
            x += 20
    cv.rrect(0, 108, 288, 120, sh(roof, 0.78), 5, OL, 2.2)
    cv.rrect(40, 22, 248, 34, sh(roof, 1.1), 5, OL, 2)
    # chimenea
    cv.rrect(196, 4, 230, 40, stone, 3, OL, 2)
    cv.rrect(192, 0, 234, 10, sh(stone, 0.82), 3, OL, 2)
    return cv.done(shade=False)


# ------------------------------------------------------------------ antorcha / brasero

def torch_stand():
    W, H = 56, 88
    cv = Canvas(W, H)
    cv.shadow(28, 80, 20, 5, 110)
    st = (122, 118, 134, 255)
    cv.rrect(18, 50, 38, 80, st, 4, OL, 2)
    cv.rrect(21, 53, 27, 76, sh(st, 1.25), 2)
    cv.rrect(10, 76, 46, 84, sh(st, 0.85), 3, OL, 2)
    cv.poly([(8, 34), (48, 34), (40, 54), (16, 54)], (70, 66, 84, 255), OL, 2)
    cv.rrect(6, 30, 50, 38, (90, 86, 104, 255), 3, OL, 2)
    cv.ell(28, 31, 20, 4, (255, 160, 70, 255))
    return cv.done(shade=False)


def flame():
    W, H = 40, 56
    cv = Canvas(W, H)
    cv.poly([(20, 2), (32, 24), (36, 38), (28, 52), (12, 52), (4, 38), (8, 24)], (255, 150, 40, 255))
    cv.poly([(20, 14), (28, 30), (30, 40), (24, 50), (16, 50), (10, 40), (13, 28)], (255, 214, 80, 255))
    cv.poly([(20, 28), (24, 38), (23, 47), (17, 47), (16, 38)], (255, 250, 200, 255))
    img = cv.done(shade=False)
    return img.filter(ImageFilter.GaussianBlur(0.6))


# ------------------------------------------------------------------ texturas de efectos

def glow(size=256):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    r = np.hypot(x - size / 2, y - size / 2) / (size / 2)
    a = np.clip(1 - r, 0, 1) ** 2.2
    img = np.zeros((size, size, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def cloud(seed=1, w=512, h=256):
    rnd = random.Random(seed)
    big = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(big)
    for _ in range(16):
        cx = rnd.uniform(w * 0.25, w * 1.75)
        cy = rnd.uniform(h * 0.6, h * 1.4)
        rx = rnd.uniform(w * 0.10, w * 0.24)
        ry = rx * rnd.uniform(0.45, 0.8)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255)
    big = big.filter(ImageFilter.GaussianBlur(w * 0.06)).resize((w, h), Image.LANCZOS)
    a = np.asarray(big).astype(np.float32) / 255.0
    a = np.clip((a - 0.25) / 0.75, 0, 1) ** 1.3
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = (255, 255, 255)
    img[..., 3] = (a * 235).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def badge():
    """Insignia de nivel (escudo azul con borde dorado). El número lo pone el juego."""
    W, H = 96, 112
    cv = Canvas(W, H)
    pts = [(48, 4), (88, 16), (88, 60), (48, 108), (8, 60), (8, 16)]
    cv.poly(pts, (240, 196, 80, 255), OL, 3)
    inner = [(48, 12), (80, 22), (80, 58), (48, 98), (16, 58), (16, 22)]
    cv.poly(inner, (44, 98, 200, 255), OL, 2)
    cv.poly([(48, 12), (80, 22), (80, 40), (48, 36), (16, 40), (16, 22)], (96, 160, 245, 255))
    return cv.done(shade=False)


def heart():
    W, H = 64, 60
    cv = Canvas(W, H)
    cv.ell(20, 20, 16, 15, (230, 60, 80, 255), OL, 2.2)
    cv.ell(44, 20, 16, 15, (230, 60, 80, 255), OL, 2.2)
    cv.poly([(5, 26), (59, 26), (32, 56)], (230, 60, 80, 255), OL, 2.2)
    cv.ell(20, 20, 15, 14, (230, 60, 80, 255))
    cv.ell(44, 20, 15, 14, (230, 60, 80, 255))
    cv.poly([(7, 27), (57, 27), (32, 54)], (230, 60, 80, 255))
    cv.ell(15, 14, 5, 3.5, (255, 170, 180, 255))
    return cv.done(shade=False)


# ------------------------------------------------------------------ iconos de objetos (64x64)

def item_icon(name):
    cv = Canvas(64, 64)
    cv.shadow(32, 56, 20, 5, 90)
    steel, gold, wood = (205, 214, 232, 255), (244, 200, 72, 255), (128, 86, 50, 255)
    if name == "pocion_vida":
        cv.rrect(26, 6, 38, 18, (196, 152, 100, 255), 3, OL, 1.8)
        cv.rrect(23, 16, 41, 22, (228, 238, 248, 255), 2, OL, 1.8)
        cv.ell(32, 40, 19, 17, (228, 60, 82, 255), OL, 2)
        cv.ell(32, 40, 17, 15, (228, 60, 82, 255))
        cv.ell(24, 33, 5, 3.5, (255, 170, 180, 255))
        cv.line([(20, 46), (28, 52)], (160, 30, 50, 255), 1.6)
    elif name in ("espada_oxidada", "espada_acero"):
        blade = (178, 138, 106, 255) if name == "espada_oxidada" else steel
        cv.poly([(32, 3), (40, 12), (40, 40), (24, 40), (24, 12)], blade, OL, 2)
        cv.poly([(32, 6), (35, 12), (35, 38), (32, 38)], sh(blade, 1.22))
        cv.rrect(14, 40, 50, 46, gold, 3, OL, 1.8)
        cv.rrect(29, 46, 35, 58, wood, 2, OL, 1.8)
        cv.ell(32, 60, 4.5, 3.5, gold, OL, 1.4)
    elif name == "hacha_guardian":
        cv.rrect(29, 6, 35, 58, wood, 2, OL, 1.8)
        for sgn in (-1, 1):
            cv.poly([(32 + sgn * 3, 8), (32 + sgn * 26, 14), (32 + sgn * 26, 34), (32 + sgn * 3, 28)], (172, 112, 232, 255), OL, 2)
            cv.poly([(32 + sgn * 6, 12), (32 + sgn * 22, 17), (32 + sgn * 22, 22), (32 + sgn * 6, 19)], (226, 200, 255, 255))
        cv.ell(32, 8, 4, 4, gold, OL, 1.2)
    elif name == "cota_cuero":
        pts = [(10, 14), (24, 7), (40, 7), (54, 14), (49, 28), (45, 56), (19, 56), (15, 28)]
        cv.poly(pts, (156, 104, 62, 255), OL, 2.2)
        cv.poly([(24, 8), (40, 8), (36, 18), (28, 18)], (122, 80, 46, 255))
        cv.rrect(18, 36, 46, 41, (96, 62, 36, 255), 2)
        cv.rrect(29, 35, 35, 43, gold, 2, OL, 1.2)
        cv.line([(16, 22), (20, 46)], sh((156, 104, 62, 255), 1.25), 2)
    elif name == "botas_viento":
        for dx in (0, 22):
            cv.rrect(6 + dx, 12, 22 + dx, 40, (84, 202, 208, 255), 5, OL, 1.8)
            cv.rrect(2 + dx, 38, 26 + dx, 52, (62, 162, 172, 255), 6, OL, 1.8)
            cv.rrect(9 + dx, 15, 13 + dx, 30, (196, 248, 248, 255), 2)
            cv.poly([(24 + dx, 24), (34 + dx, 18), (30 + dx, 28)], (230, 252, 252, 255), OL, 1.2)
    return cv.done(shade=False)
