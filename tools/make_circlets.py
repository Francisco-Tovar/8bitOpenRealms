"""Draws the thin gold circlet (light headgear) on the bare head of every job, in all views and the roll.
Run from the project folder after tools/build_jobs_art.gd:  python tools/make_circlets.py"""
from PIL import Image
import glob, os

GOLD, DARK, GEM = (236, 190, 84, 255), (158, 104, 40, 255), (196, 40, 52, 255)

def is_line(p):  # The black outline stays
    return p[3] == 0 or max(p[:3]) < 30

def band(im, y, gem):
    row = [x for x in range(im.width) if not is_line(im.getpixel((x, y)))]
    if not row:
        return
    for x in row:
        im.putpixel((x, y), GOLD if (x - row[0]) % 4 else DARK)
    if gem != "up":
        at = row[len(row) // 2] if gem == "down" else row[-3]
        im.putpixel((at, y), GEM)
        im.putpixel((at, y - 1), GOLD)

for folder in glob.glob("src/Assets/Characters/*_RETRO"):
    for tag, view in (("", "side"), ("_down", "down"), ("_up", "up")):
        im = Image.open(f"{folder}/head_hair{tag}.png").convert("RGBA")
        top = im.getbbox()[1]
        # The first row of the face, one below the middle of the hair
        band(im, top + 5, view)
        im.save(f"{folder}/helm_circlet{tag}.png")
    im = Image.open(f"{folder}/roll_head_hair.png").convert("RGBA")
    band(im, im.getbbox()[1] + 4, "up")
    im.save(f"{folder}/roll_helm_circlet.png")
