"""Regenera TODO el arte del juego (sprites, props, terreno, efectos, UI).
Requisitos: Python 3 con Pillow, numpy y scipy.
Uso (desde la carpeta del proyecto):   python3 tools/make_art.py
Para usar tu propio arte, sustituye los archivos de assets/ manteniendo nombre y tamaño de hoja."""
import os, sys, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "art"))
import art_chars as ch
import art_props as pr


def save(img, rel):
    p = os.path.join(ROOT, "assets", rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


for k in ("hero", "villager", "goblin", "wraith"):
    save(ch.smooth_sheet(k, 64), f"sprites/{k}.png")
save(ch.smooth_sheet("guardian", 128), "sprites/guardian.png")
for i in range(3):
    save(pr.bush(i, seed=4 + i), f"props/bush_{i}.png")
    save(pr.rock(i), f"props/rock_{i}.png")
for i in range(2):
    save(pr.tree(i), f"props/tree_{i}.png")
save(pr.house(), "props/house.png")
save(pr.torch_stand(), "props/torch.png")
save(pr.flame(), "fx/flame.png")
save(pr.glow(), "fx/glow.png")
for i in range(3):
    save(pr.cloud(10 + i), f"fx/cloud_{i}.png")
save(pr.badge(), "ui/badge.png")
save(pr.heart(), "ui/heart.png")
for n in ("pocion_vida", "espada_oxidada", "espada_acero", "hacha_guardian", "cota_cuero", "botas_viento"):
    save(pr.item_icon(n), f"sprites/items/{n}.png")
os.makedirs(os.path.join(ROOT, "assets", "world"), exist_ok=True)
subprocess.check_call([sys.executable, os.path.join(HERE, "art", "art_ground.py"), os.path.join(ROOT, "assets", "world")])
os.replace(os.path.join(ROOT, "assets", "world", "layout_data.gd"), os.path.join(ROOT, "world", "layout_data.gd"))
print("arte generado")
