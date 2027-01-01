"""Draws the spirit the Necromancer turns into (Escape "lich"): a crowned skull in a torn shroud, seen from
the side, the front and the back, in two frames each. Run from the project folder:  python tools/make_lich.py"""
from PIL import Image

OUT = "src/Assets/Characters/NECROMANCER_RETRO/"
INK = {"#": (0, 0, 0), "b": (214, 226, 196), "s": (150, 168, 136), "k": (16, 26, 22), "g": (120, 255, 150),
       "H": (74, 110, 98), "h": (48, 74, 68), "r": (30, 48, 48), "y": (214, 178, 76), "Y": (150, 112, 44), "w": (112, 196, 140)}

# The left half with the middle column; the right half mirrors it
FRONT = """
......#..#.
.....#y##y#
.....#yy#yy
....##YyyYy
...#HHhhhhh
..#Hhssbbbb
.#Hhsbbbbbb
.#Hhbkkkbbb
.#Hhbkggkbb
.#Hhbkkkkbs
.#Hhssbbbbk
.##HhsbkbkB
..#Hhhsbkbk
.#hHHhhssss
#hhHHHhhhhh
#Hh#hHHhrrh
#bs#rhHhrrh
.##.#rhHhrr
....#rhHhrr
....#hrhHhr
.....#r#hHr
.....#h##rh
......#.#r#
""".replace("B", "b")
BACK = """
......#..#.
.....#y##y#
.....#yy#yy
....##YYYYY
...#HHHHHHH
..#HHHhhhhh
.#HHHhhhhhh
.#HHhhhhhrr
.#HHhhhhrrr
.#HHhhhhrrr
.#hHHhhhhrr
.##hHHhhhhr
..#hhHHhhhh
.#hHHhhHHHH
#hhHHhhhhhh
#Hh#hHhhrhh
#bs#rhHhrrh
.##.#rhHhrr
....#rhHhrr
....#hrhHhr
.....#r#hHr
.....#h##rh
......#.#r#
"""
SIDE = """
.......#..#..#.......
......#y##y##y#......
......#yy#yy#yy#.....
.....##YyyyyyyY#.....
...##HHhhhhhhhhh#....
..#HHHhssbbbbbbbb#...
..#HHhhsbbbbbbbbbb#..
.#HHHhssbbbkkkbbkk#..
.#HHhhssbbkkggkbkg#..
.#HHhhssbbkkkkkbkk#..
.#HHhhhssbbkkbbkb#...
.#hHHhhhssbbbbbbb#...
..#hHHhhhssbkbkbk#...
..#hhHHhhhsskbkb#....
.#hhhHHHhhhhhhhh##...
.#rhhHHHhhhhrh#bb#...
.#rhhhHHhHHhhhhsb#...
..#rhhHHhhhhh####....
..#rrhhHHhrh#........
.#rrhhHhhrh#.........
#rrhh#hhrh#..........
#rh#.#hrh#...........
.##...#h#............
"""

def rows(art):
    return [r for r in art.split("\n") if r]

def draw(lines, name, step):
    im = Image.new("RGBA", (32, 32))
    left, top = (32 - len(lines[0])) // 2, 5
    for y, row in enumerate(lines):
        # The torn end sways
        sway = (1 if y % 4 < 2 else 0) if step and y >= 19 else 0
        for x, c in enumerate(row):
            if c != ".":
                alpha = 255 if y < 17 else 255 - (y - 16) * 22 # and thins out into nothing
                if 0 <= left + x + sway < 32:
                    im.putpixel((left + x + sway, top + y), INK[c] + (alpha,))
    im.save(OUT + name + ".png")

for art, view in ((SIDE, ""), (FRONT, "_down"), (BACK, "_up")):
    lines = rows(art)
    if view:
        lines = [r + r[-2::-1] for r in lines]
    assert len({len(r) for r in lines}) == 1, (view, [len(r) for r in lines])
    for step in (0, 1):
        draw(lines, "lich_%s%s" % ("ab"[step], view), step)
