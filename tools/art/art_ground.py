"""Genera el terreno del mundo (ground.png) + los datos de diseño (layout_data.gd)."""
import math, random, sys, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter, binary_dilation

K = 1.8                                   # píxeles de textura por unidad de mundo
ORX, ORY = 76.0, 276.0                    # esquina superior izquierda (mundo)
WW, WH = 2248.0, 1048.0
W, H = int(WW * K), int(WH * K)

BOUNDS = (100.0, 300.0, 2200.0, 1000.0)   # x, y, w, h  (igual que overworld.gd)
WALL = 24.0
DOOR_Y, DOOR_H = 740.0, 120.0
HOUSES = [(220.0, 420.0, 140.0, 100.0), (480.0, 1000.0, 140.0, 100.0)]
PLAZA = (430.0, 792.0, 78.0)

X = (np.arange(W, dtype=np.float32) / K + ORX)[None, :]
Y = (np.arange(H, dtype=np.float32) / K + ORY)[:, None]


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def col(r, g, b):
    return np.array([r, g, b], np.float32)


def fbm(scale_px, seed, octaves=1):
    rng = np.random.default_rng(seed)
    acc = np.zeros((H, W), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = max(2.0, scale_px / (2 ** o))
        gw, gh = int(W / s) + 3, int(H / s) + 3
        g = rng.standard_normal((gh, gw)).astype(np.float32)
        im = Image.fromarray(g, mode="F").resize((int(gw * s), int(gh * s)), Image.BICUBIC)
        acc += np.asarray(im)[:H, :W] * amp
        tot += amp
        amp *= 0.5
    acc /= tot
    return (acc - acc.mean()) / acc.std()


def P(x, y, s=2.0):
    return ((x - ORX) * K * s, (y - ORY) * K * s)


def mask_from(draw_fn):
    im = Image.new("L", (W * 2, H * 2), 0)
    draw_fn(ImageDraw.Draw(im))
    return np.asarray(im.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255.0


def catmull(pts, step=5.0):
    pts = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = [np.array(p, float) for p in pts[i - 1:i + 3]]
        n = max(2, int(np.linalg.norm(p2 - p1) / step))
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(np.array(pts[-2], float))
    return out


def blob(cx, cy, rx, ry, seed, n=56):
    r = random.Random(seed)
    ph = [r.uniform(0, 6.28) for _ in range(3)]
    pts = []
    for i in range(n):
        a = i / n * math.tau
        k = 1 + 0.10 * math.sin(2 * a + ph[0]) + 0.07 * math.sin(3 * a + ph[1]) + 0.04 * math.sin(5 * a + ph[2])
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts


# ---------------------------------------------------------------- geometría del mundo
MAIN_PATH = [(70, 800), (200, 795), (330, 812), (430, 790), (560, 812), (700, 800), (850, 826), (1000, 782),
             (1150, 818), (1300, 778), (1450, 822), (1600, 800), (1640, 800)]
BRANCHES = [([(290, 535), (284, 610), (296, 710), (300, 800)], 44),
            ([(550, 1112), (546, 1150), (556, 1195)], 40)]
LAKES = [blob(575, 455, 125, 72, 11), blob(1180, 1112, 118, 62, 12)]

WALL_RECTS = []
b = BOUNDS
WALL_RECTS += [(b[0] - WALL, b[1] - WALL, b[2] + 2 * WALL, WALL), (b[0] - WALL, b[1] + b[3], b[2] + 2 * WALL, WALL),
               (b[0] - WALL, b[1], WALL, b[3]), (b[0] + b[2], b[1], WALL, b[3])]
for x in (1600.0, 2000.0):
    WALL_RECTS += [(x - WALL / 2, b[1], WALL, DOOR_Y - b[1]), (x - WALL / 2, DOOR_Y + DOOR_H, WALL, b[1] + b[3] - DOOR_Y - DOOR_H)]
PILLARS = []
for x in (1600.0, 2000.0):
    PILLARS += [(x - 21, DOOR_Y - 26, 42, 28), (x - 21, DOOR_Y + DOOR_H - 2, 42, 28)]

print("render", W, H)

# ---------------------------------------------------------------- máscaras
path_pts = catmull(MAIN_PATH)
branch_pts = [(catmull(p), w) for p, w in BRANCHES]


def draw_paths(d):
    for pt in path_pts:
        x, y = P(*pt)
        r = 33 * K * 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    for pts, w in branch_pts:
        for pt in pts:
            x, y = P(*pt)
            r = w / 2 * K * 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    cx, cy, pr = PLAZA
    x, y = P(cx, cy)
    r = pr * K * 2
    d.ellipse([x - r, y - r, x + r, y + r], fill=0)   # la plaza va aparte


path_m = mask_from(draw_paths)
water_m = mask_from(lambda d: [d.polygon([P(*p) for p in poly], fill=255) for poly in LAKES])
plaza_m = mask_from(lambda d: d.ellipse([P(PLAZA[0] - PLAZA[2], PLAZA[1] - PLAZA[2])[0], P(PLAZA[0] - PLAZA[2], PLAZA[1] - PLAZA[2])[1],
                                         P(PLAZA[0] + PLAZA[2], PLAZA[1] + PLAZA[2])[0], P(PLAZA[0] + PLAZA[2], PLAZA[1] + PLAZA[2])[1]], fill=255))
wall_m = mask_from(lambda d: [d.rectangle([*P(r[0], r[1]), *P(r[0] + r[2], r[1] + r[3])], fill=255) for r in WALL_RECTS])
pillar_m = mask_from(lambda d: [d.rounded_rectangle([*P(r[0], r[1]), *P(r[0] + r[2], r[1] + r[3])], radius=10, fill=255) for r in PILLARS])
house_m = mask_from(lambda d: [d.rectangle([*P(h[0] - 6, h[1] - 18), *P(h[0] + h[2] + 6, h[1] + h[3])], fill=255) for h in HOUSES])

n_big = fbm(240, 1, 2)
n_mid = fbm(90, 2, 2)
n_small = fbm(26, 3)
n_tiny = fbm(8, 4)

# la ruta se deforma un poco para que el borde sea orgánico
pb = gaussian_filter(path_m, 3.0)
path_a = smooth(0.40 + 0.05 * n_small, 0.58 + 0.05 * n_small, pb)

# ---------------------------------------------------------------- hierba
wf = smooth(640, 760, X) * np.ones((H, 1), np.float32)
vil = dict(base=col(.46, .75, .26), light=col(.62, .84, .32), dark=col(.34, .64, .24))
frs = dict(base=col(.26, .57, .28), light=col(.35, .67, .31), dark=col(.16, .45, .25))
base = mix(np.broadcast_to(vil["base"], (H, W, 3)), np.broadcast_to(frs["base"], (H, W, 3)), wf)
lightc = mix(np.broadcast_to(vil["light"], (H, W, 3)), np.broadcast_to(frs["light"], (H, W, 3)), wf)
darkc = mix(np.broadcast_to(vil["dark"], (H, W, 3)), np.broadcast_to(frs["dark"], (H, W, 3)), wf)
g = base.copy()
g = mix(g, lightc, smooth(0.35, 0.50, n_big) * 0.9)
g = mix(g, darkc, smooth(0.55, 0.70, n_mid) * 0.75)
g += (n_small[..., None] * 0.018 + n_tiny[..., None] * 0.010)
# trazo oscuro suave en el borde de los parches oscuros (estilo pintado)
edge = np.exp(-((n_mid - 0.62) / 0.06) ** 2) * 0.16
g *= (1 - edge[..., None])
# luz moteada (hojas) en el bosque
dap = smooth(0.4, 1.4, fbm(120, 5)) * wf * 0.20
g *= (1 - dap[..., None])
ground = g

# ---------------------------------------------------------------- camino
d_in = edt(path_a > 0.5)
d_out = edt(path_a <= 0.5)
pcol = np.broadcast_to(col(.92, .81, .46), (H, W, 3)).copy()
pcol = mix(pcol, np.broadcast_to(col(.97, .89, .58), (H, W, 3)), smooth(0.2, 1.0, n_mid))
pcol = mix(pcol, np.broadcast_to(col(.84, .70, .38), (H, W, 3)), smooth(0.9, 1.7, n_small) * 0.6)
pcol = mix(pcol, np.broadcast_to(col(.78, .64, .32), (H, W, 3)), np.exp(-d_in / 7.0) * 0.55)
pcol = mix(pcol, np.broadcast_to(col(.66, .52, .26), (H, W, 3)), smooth(1.6, 2.2, n_tiny) * 0.5)
ground = mix(ground, pcol, path_a * (1 - plaza_m))
# sombra de contacto de la hierba sobre el camino
ground *= (1 - (np.exp(-d_out / 6.0) * (1 - path_a) * 0.22)[..., None])
# borde discontinuo oscuro
ring = smooth(0.0, 1.0, d_out) * (1 - smooth(3.0, 4.6, d_out))
dash = smooth(-0.25, 0.25, np.sin((X * 0.9 + Y * 0.8) * 0.62 + n_small * 1.4))
ground = mix(ground, np.broadcast_to(col(.20, .27, .10), (H, W, 3)), ring * dash * 0.85 * (1 - plaza_m))

# ---------------------------------------------------------------- plaza adoquinada
pl_d_in = edt(plaza_m > 0.5)
pl_out = edt(plaza_m <= 0.5)
pl = np.broadcast_to(col(.72, .68, .60), (H, W, 3)).copy()
ground = mix(ground, pl, plaza_m)
ring_pl = smooth(0.0, 1.0, pl_out) * (1 - smooth(2.5, 4.0, pl_out))
ground = mix(ground, np.broadcast_to(col(.24, .22, .20), (H, W, 3)), ring_pl * 0.9)

# ---------------------------------------------------------------- lagos
lake_a = smooth(0.35, 0.65, gaussian_filter(water_m, 1.6))
w_in = edt(lake_a > 0.5)
w_out = edt(lake_a <= 0.5)
sand = smooth(26, 5, w_out) * (1 - lake_a)
ground = mix(ground, np.broadcast_to(col(.84, .78, .50), (H, W, 3)), sand * 0.95)
ground = mix(ground, np.broadcast_to(col(.55, .75, .35), (H, W, 3)), smooth(26, 36, w_out) * (1 - smooth(36, 46, w_out)) * 0.0)
deep, shallow = col(.14, .58, .74), col(.40, .86, .82)
wcol = mix(np.broadcast_to(deep, (H, W, 3)), np.broadcast_to(shallow, (H, W, 3)), np.exp(-w_in / 34.0))
wcol = mix(wcol, np.broadcast_to(col(.62, .93, .90), (H, W, 3)), smooth(0.9, 1.6, fbm(34, 7)) * 0.35)
wcol = mix(wcol, np.broadcast_to(col(.10, .45, .62), (H, W, 3)), smooth(0.6, 1.5, fbm(60, 8)) * 0.35)
foam = smooth(11, 3, w_in) * smooth(0.0, 1.0, fbm(10, 9) + 0.8)
wcol = mix(wcol, np.broadcast_to(col(.96, 1.0, 1.0), (H, W, 3)), foam * 0.8)
ground = mix(ground, wcol, lake_a)
oring = (1 - smooth(0, 1.2, w_out + w_in * 0)) * 0
lk_line = smooth(0.0, 1.2, w_out) * (1 - smooth(2.6, 4.0, w_out))
ground = mix(ground, np.broadcast_to(col(.10, .33, .38), (H, W, 3)), lk_line * 0.9 * (sand > 0.01))
ground = mix(ground, np.broadcast_to(col(.10, .33, .38), (H, W, 3)), (smooth(0, 1.0, w_in) * 0 + (1 - smooth(1.5, 3.0, w_in))) * lake_a * 0.9)


def comp_layer(layer_rgba):
    """Superpone una capa RGBA (a 2x) sobre 'ground'."""
    global ground
    small = np.asarray(layer_rgba.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255.0
    a = small[..., 3]
    ground = ground * (1 - a[..., None]) + small[..., :3] * a[..., None]


# ---------------------------------------------------------------- decoración pintada (a 2x)
rnd = random.Random(7)
deco = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
dd = ImageDraw.Draw(deco)


def free_grass(x, y):
    ix, iy = int((x - ORX) * K), int((y - ORY) * K)
    if not (0 <= ix < W and 0 <= iy < H):
        return False
    return path_a[iy, ix] < 0.05 and lake_a[iy, ix] < 0.05 and sand[iy, ix] < 0.2 and plaza_m[iy, ix] < 0.05 and house_m[iy, ix] < 0.05 and wall_m[iy, ix] < 0.05


# briznas de hierba
for _ in range(11000):
    x, y = rnd.uniform(106, 1592), rnd.uniform(306, 1294)
    if not free_grass(x, y):
        continue
    forest = x > 700
    c = (30, 90, 42, 170) if forest else (52, 120, 40, 160)
    cl = (120, 190, 70, 150) if not forest else (80, 160, 80, 140)
    px, py = P(x, y)
    for k in range(3):
        o = (k - 1) * 5
        h = rnd.uniform(6, 12)
        dd.line([(px + o, py), (px + o + (k - 1) * 3, py - h)], fill=c, width=3)
    dd.line([(px + 2, py - 2), (px + 5, py - 9)], fill=cl, width=2)
# flores
for _ in range(190):
    x, y = rnd.uniform(110, 1500), rnd.uniform(310, 1290)
    if not free_grass(x, y):
        continue
    kind = rnd.choice([(255, 250, 250), (255, 214, 80), (255, 140, 180), (170, 150, 255)])
    for _ in range(rnd.randint(3, 7)):
        fx, fy = x + rnd.uniform(-12, 12), y + rnd.uniform(-8, 8)
        px, py = P(fx, fy)
        r = 4.2
        for a in range(5):
            ang = a / 5 * math.tau
            dd.ellipse([px + math.cos(ang) * r - 2.6, py + math.sin(ang) * r - 2.6, px + math.cos(ang) * r + 2.6, py + math.sin(ang) * r + 2.6], fill=kind + (255,))
        dd.ellipse([px - 2.4, py - 2.4, px + 2.4, py + 2.4], fill=(240, 170, 40, 255))
# piedrecitas junto al camino
for _ in range(260):
    x, y = rnd.uniform(110, 1640), rnd.uniform(740, 880)
    ix, iy = int((x - ORX) * K), int((y - ORY) * K)
    if 0 <= ix < W and 0 <= iy < H and 0.2 < path_a[iy, ix] < 0.95:
        px, py = P(x, y)
        r = rnd.uniform(2.5, 5.5)
        dd.ellipse([px - r, py - r * 0.7, px + r, py + r * 0.7], fill=(150, 140, 120, 255), outline=(90, 82, 70, 255))
# adoquines de la plaza
cx, cy, pr = PLAZA
for _ in range(900):
    a = rnd.uniform(0, math.tau)
    rr = pr * math.sqrt(rnd.uniform(0, 1)) * 0.98
    x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
    px, py = P(x, y)
    r = rnd.uniform(5.5, 8.5) * K
    c = rnd.choice([(190, 182, 166), (172, 164, 150), (204, 196, 178), (160, 152, 140)])
    dd.rounded_rectangle([px - r, py - r * 0.75, px + r, py + r * 0.75], radius=r * 0.5, fill=c + (255,), outline=(70, 64, 58, 255), width=2)
# nenúfares
for lake_i, (lx, ly) in enumerate([(560, 462), (1175, 1115)]):
    for _ in range(7):
        x, y = lx + rnd.uniform(-70, 70), ly + rnd.uniform(-30, 30)
        px, py = P(x, y)
        r = rnd.uniform(9, 14) * K * 0.8
        dd.ellipse([px - r, py - r * 0.6, px + r, py + r * 0.6], fill=(70, 160, 80, 255), outline=(30, 90, 50, 255), width=3)
        dd.polygon([(px, py), (px + r, py - r * 0.1), (px + r, py + r * 0.15)], fill=(40, 150, 190, 255))
        if rnd.random() < 0.4:
            dd.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 160, 190, 255))
deco = deco.filter(ImageFilter.GaussianBlur(0.8))
# las decoraciones solo existen sobre la zona exterior
comp_layer(deco)

# ---------------------------------------------------------------- mazmorra y cámara del jefe
floor = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
fd = ImageDraw.Draw(floor)


def tiled_floor(x0, x1, base_c, mortar, tile=56.0, seed=1, var=0.16):
    r = random.Random(seed)
    y = BOUNDS[1] - 4
    row = 0
    fd.rectangle([*P(x0, BOUNDS[1]), *P(x1, BOUNDS[1] + BOUNDS[3])], fill=mortar + (255,))
    while y < BOUNDS[1] + BOUNDS[3]:
        x = x0 - (tile * 0.5 if row % 2 else 0) - 2
        while x < x1:
            w = tile * r.uniform(0.86, 1.1)
            k = 1 + r.uniform(-var, var)
            c = tuple(int(max(0, min(255, v * k))) for v in base_c)
            ax, ay = P(max(x, x0), y)
            bx, by = P(min(x + w, x1), y + tile)
            if bx - ax > 8:
                fd.rounded_rectangle([ax + 4, ay + 4, bx - 4, by - 4], radius=14, fill=c + (255,))
                hl = tuple(min(255, int(v * 1.22)) for v in c)
                dk = tuple(int(v * 0.74) for v in c)
                fd.line([(ax + 14, ay + 6), (bx - 14, ay + 6)], fill=hl + (255,), width=4)
                fd.line([(ax + 6, ay + 14), (ax + 6, by - 14)], fill=hl + (255,), width=3)
                fd.line([(ax + 14, by - 6), (bx - 14, by - 6)], fill=dk + (255,), width=4)
                fd.line([(bx - 6, ay + 14), (bx - 6, by - 14)], fill=dk + (255,), width=3)
                if r.random() < 0.28:   # grieta
                    sx, sy = r.uniform(ax + 20, bx - 20), r.uniform(ay + 20, by - 20)
                    pts = [(sx, sy)]
                    for _ in range(4):
                        pts.append((pts[-1][0] + r.uniform(-18, 18), pts[-1][1] + r.uniform(4, 22)))
                    fd.line(pts, fill=tuple(int(v * 0.5) for v in c) + (255,), width=3)
                if r.random() < 0.18:   # moho
                    mx, my = r.uniform(ax + 10, bx - 10), r.uniform(ay + 10, by - 10)
                    fd.ellipse([mx - 16, my - 8, mx + 16, my + 8], fill=(70, 110, 70, 120))
            x += w
        y += tile
        row += 1


tiled_floor(1612, 1988, (88, 84, 112), (30, 28, 42), 56, 3)
tiled_floor(2012, 2300, (92, 56, 66), (34, 18, 24), 56, 4, 0.12)
# alfombra del jefe
fd.rectangle([*P(2012, 770), *P(2100, 830)], fill=(150, 30, 42, 255))
fd.rectangle([*P(2012, 770), *P(2100, 776)], fill=(226, 180, 70, 255))
fd.rectangle([*P(2012, 824), *P(2100, 830)], fill=(226, 180, 70, 255))
for i in range(7):
    px, py = P(2022 + i * 12, 800)
    fd.polygon([(px, py - 9), (px + 8, py), (px, py + 9), (px - 8, py)], fill=(226, 180, 70, 255))
# losa gastada en el pasillo de la mazmorra
# umbrales de piedra en las puertas (huecos de los muros)
for gx in (1600.0, 2000.0):
    fd.rectangle([*P(gx - 14, DOOR_Y), *P(gx + 14, DOOR_Y + DOOR_H)], fill=(104, 98, 120, 255) if gx < 1800 else (110, 66, 78, 255))
    fd.line([P(gx - 14, DOOR_Y), P(gx - 14, DOOR_Y + DOOR_H)], fill=(40, 36, 50, 255), width=5)
    fd.line([P(gx + 14, DOOR_Y), P(gx + 14, DOOR_Y + DOOR_H)], fill=(40, 36, 50, 255), width=5)
worn = Image.new("RGBA", floor.size, (0, 0, 0, 0))
ImageDraw.Draw(worn).rectangle([*P(1612, 772), *P(1988, 828)], fill=(0, 0, 0, 38))
floor = Image.alpha_composite(floor, worn)
comp_layer(floor)

# runas del jefe (brillan)
rune = Image.new("RGB", (W * 2, H * 2), (0, 0, 0))
rd = ImageDraw.Draw(rune)
cx, cy = 2160, 800
for rad, wd in ((124, 4), (108, 3), (78, 4), (62, 3)):
    x0, y0 = P(cx - rad, cy - rad)
    x1, y1 = P(cx + rad, cy + rad)
    rd.ellipse([x0, y0, x1, y1], outline=(255, 140, 60), width=int(wd * K * 2 / 1.5))
for k in range(2):
    pts = [P(cx + math.cos(math.radians(90 + k * 60 + i * 120)) * 92, cy + math.sin(math.radians(90 + k * 60 + i * 120)) * 92) for i in range(3)]
    rd.polygon(pts, outline=(255, 120, 50))
    rd.line(pts + [pts[0]], fill=(255, 120, 50), width=int(2.6 * K * 2 / 1.5))
for i in range(12):
    a = i / 12 * math.tau
    x0, y0 = P(cx + math.cos(a) * 116 - 4, cy + math.sin(a) * 116 - 4)
    x1, y1 = P(cx + math.cos(a) * 116 + 4, cy + math.sin(a) * 116 + 4)
    rd.ellipse([x0, y0, x1, y1], fill=(255, 220, 140))
rune_s = np.asarray(rune.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255.0
glow_s = gaussian_filter(rune_s, (9, 9, 0)) * 1.8 + gaussian_filter(rune_s, (22, 22, 0)) * 0.9
ground = np.clip(ground, 0, 1)
ground = ground * (1 - 0.35 * rune_s.max(axis=2, keepdims=True)) + rune_s * 0.95 + glow_s * 0.55

# ---------------------------------------------------------------- sombras, oclusión y muros
wall_a = np.clip(wall_m + pillar_m, 0, 1)


def shifted(m, dx, dy):
    return np.roll(np.roll(m, int(dy * K), axis=0), int(dx * K), axis=1)


house_sh = mask_from(lambda d: [d.ellipse([*P(h[0] + h[2] / 2 + 6 - 92, h[1] + h[3] - 10), *P(h[0] + h[2] / 2 + 6 + 92, h[1] + h[3] + 26)], fill=255) for h in HOUSES])
cast = gaussian_filter(np.maximum(shifted(wall_a, 9, 13), house_sh * 0.85), 4.5 * K / 1.8)
w_out2 = edt(wall_a < 0.5)
ao = np.exp(-w_out2 / (16 * K / 1.8)) * 0.40
shade = np.clip(1 - np.maximum(cast * 0.42, ao) , 0.35, 1)
ground *= shade[..., None]

# color del muro según la zona
zone_c = np.where(X < 1600, 0, np.where(X < 2000, 1, 2))
wall_cols = [col(.58, .60, .58), col(.40, .38, .52), col(.44, .27, .33)]
wc = np.zeros((H, W, 3), np.float32)
for i in range(3):
    wc += (zone_c == i)[..., None].astype(np.float32) * wall_cols[i]
brick_h = 13.0
row = np.floor(Y / brick_h)
xoff = (row % 2) * 12.0
mort = np.maximum(smooth(0.86, 0.96, (Y / brick_h) % 1.0), smooth(0.86, 0.96, ((X + xoff) / 24.0) % 1.0))
wc *= (1 - 0.30 * mort[..., None])
wc *= (1 + 0.06 * n_small[..., None])
top_edge = np.clip(wall_a - shifted(wall_a, 0, 3), 0, 1)
bot_edge = np.clip(wall_a - shifted(wall_a, 0, -3), 0, 1)
wc = wc * (1 + 0.35 * top_edge[..., None]) * (1 - 0.35 * bot_edge[..., None])
pill = np.clip(pillar_m, 0, 1)
wc = mix(wc, wc * 1.25 + np.array([0.04, 0.03, 0.0], np.float32), pill)
w_in2 = edt(wall_a > 0.5)
wc *= (0.45 + 0.55 * smooth(0, 2.6, w_in2))[..., None] * 1.0 + 0.0
wa = smooth(0.35, 0.65, gaussian_filter(wall_a, 0.8))
ground = ground * (1 - wa[..., None]) + wc * wa[..., None]

out = (np.clip(ground, 0, 1) * 255).astype(np.uint8)
img = Image.fromarray(out, "RGB")
dst = sys.argv[1]
img.save(dst + "/ground.png", optimize=True, compress_level=9)
print("ground saved", img.size)


# ---------------------------------------------------------------- datos de diseño (bosques, rocas, antorchas)
blocked = (path_a > 0.02) | (lake_a > 0.02) | (sand > 0.1) | (plaza_m > 0.02) | (house_m > 0.02) | (wall_a > 0.02)
blocked = binary_dilation(blocked[::3, ::3], iterations=6)


def free(x, y, extra=0):
    ix, iy = int((x - ORX) * K / 3), int((y - ORY) * K / 3)
    if not (0 <= ix < blocked.shape[1] and 0 <= iy < blocked.shape[0]):
        return False
    return not blocked[iy, ix]


r2 = random.Random(21)
bushes, rocks = [], []
tries = 0
while len(bushes) < 90 and tries < 4000:
    tries += 1
    cx, cy = r2.uniform(112, 1570), r2.uniform(312, 1288)
    for _ in range(r2.randint(1, 3)):
        x, y = cx + r2.uniform(-26, 26), cy + r2.uniform(-18, 18)
        if free(x, y):
            bushes.append((round(x, 1), round(y, 1), r2.randint(0, 2)))
tries = 0
while len(rocks) < 26 and tries < 4000:
    tries += 1
    x, y = r2.uniform(112, 1570), r2.uniform(312, 1288)
    if free(x, y) and (x < 700 or r2.random() < 0.3):
        rocks.append((round(x, 1), round(y, 1), r2.randint(0, 2)))
torches = [(1634, 336), (1966, 336), (1634, 1264), (1966, 1264), (1634, 560), (1966, 560), (1634, 1040), (1966, 1040),
           (1634, 700), (1966, 700), (1634, 900), (1966, 900),
           (2036, 336), (2264, 336), (2036, 1264), (2264, 1264), (2036, 704), (2036, 896), (2264, 560), (2264, 1040)]


def arr(a):
    return "[" + ", ".join("[" + ", ".join(str(v) for v in p) + "]" for p in a) + "]"


with open(dst + "/layout_data.gd", "w") as f:
    f.write("class_name LayoutData\n\n# Generado por tools/make_art.py. No editar a mano.\n")
    f.write("const K := %s\n" % K)
    f.write("const ORIGIN := Vector2(%s, %s)\n" % (ORX, ORY))
    f.write("const PLAZA := Vector2(%s, %s)\n" % PLAZA[:2])
    f.write("const WATER := [%s]\n" % ", ".join(arr([(round(x, 1), round(y, 1)) for x, y in poly]) for poly in LAKES))
    f.write("const BUSHES := %s\n" % arr(bushes))
    f.write("const ROCKS := %s\n" % arr(rocks))
    f.write("const TORCHES := %s\n" % arr(torches))
print("layout", len(bushes), len(rocks))
