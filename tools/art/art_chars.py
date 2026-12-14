"""Genera los sprites chibi del juego (pixel art) con PIL.
Hojas de 4 columnas (animación de caminar) x 3 filas (abajo, arriba, lado-derecha)."""
from PIL import Image, ImageDraw
import sys, os

OL = (36, 26, 40, 255)          # contorno
SH = (0, 0, 0, 70)               # sombra


class C:
    def __init__(self, d, S):
        self.d, self.S = d, S

    def _b(self, x0, y0, x1, y1):
        S = self.S
        return [round(x0 * S), round(y0 * S), round((x1 + 1) * S) - 1, round((y1 + 1) * S) - 1]

    def rect(self, x0, y0, x1, y1, fill):
        self.d.rectangle(self._b(x0, y0, x1, y1), fill=fill)

    def rrect(self, x0, y0, x1, y1, fill, r=1.4):
        b = self._b(x0, y0, x1, y1)
        self.d.rounded_rectangle(b, radius=r * self.S, fill=fill)

    def orect(self, x0, y0, x1, y1, fill):
        self.rrect(x0 - 1, y0 - 1, x1 + 1, y1 + 1, OL, 1.8)
        self.rrect(x0, y0, x1, y1, fill, 1.2)

    def ell(self, x0, y0, x1, y1, fill):
        self.d.ellipse(self._b(x0, y0, x1, y1), fill=fill)

    def oell(self, x0, y0, x1, y1, fill):
        self.ell(x0 - 1, y0 - 1, x1 + 1, y1 + 1, OL)
        self.ell(x0, y0, x1, y1, fill)

    def pie(self, x0, y0, x1, y1, a0, a1, fill):
        self.d.pieslice(self._b(x0, y0, x1, y1), a0, a1, fill=fill)

    def poly(self, pts, fill, outline=True):
        S = self.S
        p = [(x * S, y * S) for x, y in pts]
        if outline:
            self.d.polygon(p, fill=fill, outline=OL, width=max(1, S))
        else:
            self.d.polygon(p, fill=fill)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


# ---------------------------------------------------------------- personajes

KINDS = {
    "hero": dict(skin=(255, 214, 180, 255), hair=(120, 70, 40, 255), cloth=(70, 120, 220, 255),
                 cloth2=(240, 200, 70, 255), pants=(90, 70, 60, 255), eye=(40, 40, 70, 255)),
    "villager": dict(skin=(250, 205, 170, 255), hair=(230, 230, 225, 255), cloth=(90, 160, 90, 255),
                     cloth2=(150, 100, 60, 255), pants=(110, 80, 60, 255), eye=(40, 40, 50, 255),
                     hat=(235, 200, 90, 255)),
    "goblin": dict(skin=(110, 190, 90, 255), hair=None, cloth=(140, 90, 55, 255),
                   cloth2=(90, 55, 35, 255), pants=(100, 65, 40, 255), eye=(230, 50, 40, 255), ears=True),
    "guardian": dict(skin=(150, 150, 165, 255), hair=None, cloth=(70, 70, 95, 255),
                     cloth2=(220, 60, 60, 255), pants=(55, 55, 75, 255), eye=(255, 80, 60, 255),
                     horns=True, armor=True),
}


def draw_character(c, kind, row, f):
    k = KINDS[kind]
    skin, hair, cloth, cloth2, pants, eye = k["skin"], k["hair"], k["cloth"], k["cloth2"], k["pants"], k["eye"]
    bob = -1 if f in (1, 3) else 0
    side = row == 2
    up = row == 1
    # sombra
    c.ell(8, 26, 24, 30, SH)
    # piernas
    lift_l = 2 if f == 1 else 0
    lift_r = 2 if f == 3 else 0
    if not side:
        c.orect(11, 23, 14, 28 - lift_l, pants)
        c.orect(17, 23, 20, 28 - lift_r, pants)
    else:
        sp = 2 if f == 1 else (-2 if f == 3 else 0)
        c.orect(13 - sp, 23, 16 - sp, 28, shade(pants, 0.8))
        c.orect(15 + sp, 23, 18 + sp, 28, pants)
    # cuerpo
    if not side:
        c.orect(10, 16 + bob, 21, 24 + bob, cloth)
        c.rect(10, 21 + bob, 21, 22 + bob, cloth2)
    else:
        c.orect(11, 16 + bob, 20, 24 + bob, cloth)
        c.rect(11, 21 + bob, 20, 22 + bob, cloth2)
    if k.get("armor"):
        c.orect(8, 15 + bob, 23, 19 + bob, shade(cloth, 1.25))
        c.rect(14, 19 + bob, 17, 23 + bob, cloth2)
    # brazos
    a1 = 1 if f == 1 else (-1 if f == 3 else 0)
    if not side:
        c.orect(7, 17 + bob + a1, 9, 21 + bob + a1, cloth)
        c.rect(7, 22 + bob + a1, 9, 22 + bob + a1, skin)
        c.orect(22, 17 + bob - a1, 24, 21 + bob - a1, cloth)
        c.rect(22, 22 + bob - a1, 24, 22 + bob - a1, skin)
    else:
        c.orect(14, 17 + bob + a1, 17, 21 + bob + a1, shade(cloth, 1.1))
        c.rect(14, 22 + bob + a1, 17, 22 + bob + a1, skin)
    # bufanda del héroe
    if kind == "hero" and not up:
        c.rect(10 if not side else 11, 16 + bob, 21 if not side else 20, 17 + bob, (220, 60, 60, 255))
    # orejas del goblin (detrás de la cabeza)
    if k.get("ears"):
        if not side:
            c.poly([(6, 9 + bob), (-1, 5 + bob), (6, 14 + bob)], skin)
            c.poly([(25, 9 + bob), (32, 5 + bob), (25, 14 + bob)], skin)
        else:
            c.poly([(9, 9 + bob), (2, 5 + bob), (9, 14 + bob)], skin)
    # cuernos del guardián
    if k.get("horns"):
        if not side:
            c.poly([(7, 7 + bob), (2, -1 + bob), (11, 4 + bob)], (230, 225, 200, 255))
            c.poly([(24, 7 + bob), (29, -1 + bob), (20, 4 + bob)], (230, 225, 200, 255))
        else:
            c.poly([(11, 6 + bob), (7, -1 + bob), (16, 4 + bob)], (230, 225, 200, 255))
    # cabeza
    hb = 6 if side else 5
    he = 25 if side else 26
    c.oell(hb, 2 + bob, he, 19 + bob, skin)
    if k.get("armor"):   # casco
        c.pie(hb - 1, 1 + bob, he + 1, 20 + bob, 180, 360, shade(cloth, 1.35))
        c.rect(hb + 1, 9 + bob, he - 1, 10 + bob, shade(cloth, 1.35))
    elif hair is not None:
        if up:
            c.ell(hb, 2 + bob, he, 19 + bob, hair)
        elif side:
            c.pie(hb, 2 + bob, he, 19 + bob, 180, 360, hair)
            c.rect(6, 6 + bob, 12, 15 + bob, hair)
            c.rect(18, 8 + bob, 24, 9 + bob, hair)
        else:
            c.pie(hb, 2 + bob, he, 19 + bob, 180, 360, hair)
            c.rect(8, 9 + bob, 23, 10 + bob, hair)
            c.rect(12, 9 + bob, 12, 10 + bob, skin)
            c.rect(19, 9 + bob, 19, 10 + bob, skin)
    # cara
    if not up:
        white = (255, 255, 255, 255)
        if not side:
            c.ell(9.6, 11.6 + bob, 12.6, 15.6 + bob, eye)
            c.ell(18.6, 11.6 + bob, 21.6, 15.6 + bob, eye)
            c.ell(10.0, 12.0 + bob, 11.2, 13.2 + bob, white)
            c.ell(19.0, 12.0 + bob, 20.2, 13.2 + bob, white)
            c.ell(6.5, 15.8 + bob, 9.5, 17.8 + bob, (255, 140, 150, 150))
            c.ell(22.5, 15.8 + bob, 25.5, 17.8 + bob, (255, 140, 150, 150))
            c.rect(15, 17 + bob, 16, 17 + bob, OL)
            if k.get("ears"):
                c.rect(13, 18 + bob, 13, 18 + bob, (255, 255, 255, 255))
                c.rect(18, 18 + bob, 18, 18 + bob, (255, 255, 255, 255))
        else:
            c.ell(18.6, 11.6 + bob, 21.8, 15.8 + bob, eye)
            c.ell(19.0, 12.0 + bob, 20.2, 13.2 + bob, white)
            c.ell(21.5, 15.8 + bob, 24.5, 17.8 + bob, (255, 140, 150, 150))
            c.rect(25, 14 + bob, 25, 14 + bob, shade(skin, 0.8))
            c.rect(22, 18 + bob, 24, 18 + bob, OL)
    # sombrero del aldeano
    if k.get("hat"):
        hc = k["hat"]
        c.oell(2, 5 + bob, 29, 10 + bob, hc)
        c.oell(8, 0 + bob, 23, 8 + bob, hc)
        c.rect(8, 5 + bob, 23, 6 + bob, (200, 90, 70, 255))
    # espada del héroe (se ve de lado y de frente)
    if kind == "hero" and not up:
        if side:
            c.rect(9, 15 + bob - a1, 9, 25 + bob - a1, (210, 215, 230, 255))
            c.rect(7, 25 + bob - a1, 11, 25 + bob - a1, cloth2)
        else:
            c.rect(25, 10 + bob - a1, 25, 20 + bob - a1, (210, 215, 230, 255))
            c.rect(23, 21 + bob - a1, 27, 21 + bob - a1, cloth2)
    if kind == "goblin" and not up:
        if side:
            c.orect(9, 20 + bob - a1, 11, 27 + bob - a1, (120, 80, 45, 255))
        else:
            c.orect(25, 14 + bob - a1, 27, 23 + bob - a1, (120, 80, 45, 255))


def draw_wraith(c, row, f):
    side, up = row == 2, row == 1
    bob = -2 if f in (1, 3) else 0
    robe = (92, 55, 150, 255)
    dark = (38, 22, 62, 255)
    c.ell(8, 27, 24, 31, SH)
    # túnica con base ondulada (sin piernas, flota)
    wob = [0, 1, 0, -1][f]
    pts = [(8, 14 + bob), (23, 14 + bob), (27, 27 + bob), (22, 29 + bob + wob), (19, 27 + bob),
           (16, 29 + bob - wob), (13, 27 + bob), (10, 29 + bob + wob), (5, 27 + bob)]
    c.poly(pts, robe)
    c.rect(11, 20 + bob, 20, 21 + bob, shade(robe, 1.3))
    # manos
    c.orect(5, 19 + bob + wob, 8, 22 + bob + wob, (200, 190, 230, 255))
    c.orect(23, 19 + bob - wob, 26, 22 + bob - wob, (200, 190, 230, 255))
    # capucha
    c.oell(5, 1 + bob, 26, 19 + bob, robe)
    c.poly([(11, 3 + bob), (16, -1 + bob), (21, 3 + bob)], robe)
    if not up:
        if side:
            c.ell(14, 8 + bob, 25, 17 + bob, dark)
            c.rect(19, 11 + bob, 21, 13 + bob, (255, 230, 80, 255))
        else:
            c.ell(8, 8 + bob, 23, 17 + bob, dark)
            c.rect(10, 11 + bob, 13, 13 + bob, (255, 230, 80, 255))
            c.rect(18, 11 + bob, 21, 13 + bob, (255, 230, 80, 255))
    else:
        c.rect(15, 5 + bob, 16, 18 + bob, shade(robe, 0.8))


def sheet(kind, S=1):
    N = 32 * S
    img = Image.new("RGBA", (N * 4, N * 3), (0, 0, 0, 0))
    for row in range(3):
        for f in range(4):
            tile = Image.new("RGBA", (N, N), (0, 0, 0, 0))
            c = C(ImageDraw.Draw(tile), S)
            if kind == "wraith":
                draw_wraith(c, row, f)
            else:
                draw_character(c, kind, row, f)
            img.paste(tile, (f * N, row * N))
    return img



import numpy as np


def smooth_sheet(kind, frame_px=64, ss=8):
    """Hoja 4x3 renderizada a alta resolución y reducida (bordes suaves) + sombreado de volumen."""
    S = ss * (frame_px // 32)
    N = 32 * S
    out = Image.new("RGBA", (frame_px * 4, frame_px * 3), (0, 0, 0, 0))
    for row in range(3):
        for f in range(4):
            tile = Image.new("RGBA", (N, N), (0, 0, 0, 0))
            c = C(ImageDraw.Draw(tile), S)
            if kind == "wraith":
                draw_wraith(c, row, f)
            else:
                draw_character(c, kind, row, f)
            tile = tile.resize((frame_px, frame_px), Image.LANCZOS)
            a = np.asarray(tile).astype(np.float32)
            # degradado vertical: arriba un poco más claro, abajo más oscuro (volumen)
            g = np.linspace(1.10, 0.86, frame_px)[:, None, None]
            a[..., :3] = np.clip(a[..., :3] * g, 0, 255)
            out.paste(Image.fromarray(a.astype(np.uint8), "RGBA"), (f * frame_px, row * frame_px))
    return out
