"""Draws the skeletons of the Necromancer's Raise the Dead (HeroHelper): three views, standing and two steps,
and what they hold. Run from the project folder:  python tools/make_skeletons.py"""
import os
from PIL import Image

OUT = "src/Assets/Characters/SKELETON_RETRO/"
INK = {"#": (0, 0, 0), "b": (226, 228, 204), "s": (164, 168, 140), "k": (18, 24, 20), "g": (110, 255, 140),
       "m": (132, 138, 150), "M": (196, 202, 210), "w": (122, 78, 44), "W": (84, 52, 30), "t": (208, 208, 196)}

TOP = {
"": """
....########....
...#bbbbbbbb#...
..#bbbbbbbbbb#..
..#sbbbbbbbbb#..
..#sbbbkkbbkk#..
..#sbbkggbkgg#..
..#ssbkkkbkkk#..
...#ssbbbbkb#...
...#sbkbkbkb#...
....########....
....#ksbsbk#....
...##bksssk#b#..
...#s#kbsbk#b#..
....##ksbsk##...
.....#sbbb#.....
""",
"_down": """
....########....
...#bbbbbbbb#...
..#bbbbbbbbbb#..
..#bbbbbbbbbb#..
..#bkkkbbkkkb#..
..#bkggbbggkb#..
..#bkkkbbkkkb#..
...#sbbkkbbs#...
...#sbkbbkbs#...
....########....
..##kbbssbbk##..
.#b#ksskksskb#..
.#s#kbbssbbk#b#.
..#.#ksssskb.#..
.....#bssb#.....
""",
"_up": """
....########....
...#bbbbbbbb#...
..#bbbbbbbbbb#..
..#bbbbbbbbbb#..
..#sbbbbbbbbs#..
..#sbbbbbbbbs#..
..#ssbbbbbbss#..
...#ssssssss#...
...##ssssss##...
....########....
..##kbbssbbk##..
.#b#kkksskkk#b#.
.#s#kbbssbbk#s#.
..#.#kkssskk.#..
.....#bssb#.....
"""}
LEGS = {
"": {"stand": ["....#b##b#......", "....#s##s#......", "....#bb#bb#.....", ".....######....."],
     "walk_a": ["...#b#.#b#......", "..#s#...#s#.....", "..#bb#..#bb#....", "...##....##....."],
     "walk_b": [".....#bb#.......", ".....#ss#.......", ".....#bbb#......", "......###......."]},
"_down": {"stand": [".....#b##b#.....", ".....#s##s#.....", "....#bb##bb#....", ".....######....."],
          "walk_a": [".....#b##b#.....", ".....#s##bb#....", "....#bb#.##.....", ".....##........."],
          "walk_b": [".....#b##b#.....", "....#bb##s#.....", ".....##.#bb#....", ".........##....."]},
}
LEGS["_up"] = LEGS["_down"]
SWORD = ["....#....", "...#M#...", "...#Mm#..", "...#Mm#..", "...#Mm#..", "...#Mm#..", "..##mm##.", ".#WWWWWW#", "..##ww##.", "...#ww#..", "....##..."]
BOW = [".##......", "#ww#.....", ".#ww#....", ".t#ww#...", ".t.#ww#..", ".t.#wW#..", ".t.#ww#..", ".t#ww#...", ".#ww#....", "#ww#.....", ".##......"]

def picture(lines, size, name):
    im = Image.new("RGBA", size)
    left, top = (size[0] - len(lines[0])) // 2, size[1] - len(lines)
    for y, row in enumerate(lines):
        assert len(row) == len(lines[0]), (name, y, row)
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((left + x, top + y), INK[c] + (255,))
    im.save(OUT + name + ".png")

os.makedirs(OUT, exist_ok=True)
for view, top in TOP.items():
    for step, legs in LEGS[view].items():
        picture([r for r in top.split("\n") if r] + legs, (18, 20), step + view)
picture(SWORD, (9, 11), "sword")
picture(BOW, (9, 11), "bow")
