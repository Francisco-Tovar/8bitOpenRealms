"""Draws the crabs, the rolly polly and the bat. Run from the project folder:  python tools/make_mobs.py"""
import math, os
from PIL import Image

OUT = "src/Assets/monsters/"

def grid(text):
    rows = [r for r in text.strip("\n").split("\n")]
    wide = max(len(r) for r in rows)
    return [r.ljust(wide, ".") for r in rows]

def mirror(rows):
    return [r + r[::-1] for r in rows]

def flip(rows):
    return [r[::-1] for r in rows]

def stamp(im, rows, x, y, ink):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != "." and 0 <= x + i < im.width and 0 <= y + j < im.height:
                im.putpixel((x + i, y + j), ink[c] + (255,))

def save(im, name):
    path = OUT + name + ".png"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)

# --- Crab: a crusted, spiked shell, eyes that glow under a heavy brow, and one claw far too big --------------
CRAB = {"#": (0, 0, 0), "H": (232, 112, 72), "R": (186, 48, 38), "M": (136, 30, 32), "D": (84, 18, 28), "y": (255, 214, 74),
        "Y": (255, 140, 40), "b": (226, 210, 176), "k": (30, 6, 12), "c": (196, 168, 130)}
SHELL = mirror(grid("""
....#..#..
..##H##H##
.#HHRRHRRH
#HRRRcRRRR
#RRcRRRRcR
#RRRRRRRRR
#MMMMMRRRM
#MkkkkMMMM
#MkyYykkMM
.#MkkyykDD
.#DMMkkDbk
..#DDDbkbk
...#######
"""))
SHELL_BACK = mirror(grid("""
....#..#..
..##H##H##
.#HHRRHRRH
#HRRRcRRRR
#RRcRRRRcR
#RRRRMMRRR
#RRMRRRRMR
#RMRRcRRRM
#MMMRRRMMM
.#MMMMMMMD
.#DDMMMDDD
..#DDDDDDD
...#######
"""))
LEGS = {"a": grid("""
..###....
.#MRM##..
#M##MMM#.
#D#.##MMM
#D###.##D
.#MRM##..
#M##MMM##
#D#.##DDD
.#.#M###.
..#D#....
..##.....
"""), "b": grid("""
.........
..###....
.#MRM###.
#M##MMMMM
#D#.###DD
.##MM##..
.#M##MM##
.#D##.DDD
..##M###.
...#D#...
...##....
""")}
BIG = grid("""
...###..##.
..#HRR##RR#
.#HRR#b.#R#
#HRR#b..#R#
#HRRR#bb#M#
#RRcRR##RM#
#RRRRRRRMM#
#MRRcRRMM#.
.#MRRRMMM#.
..#MMMM##..
...###DM#..
.....#DD#..
""")
SMALL = grid("""
..##.##.
.#H#.#R#
#HR#b#R#
#RR##RM#
#RRRRMM#
.#MMMM#.
..##DD#.
....##..
""")

def crab():
    number = 1
    for view in ("down", "left", "right", "up"):
        for step in range(3):
            im = Image.new("RGBA", (36, 26))
            bob = 0 if step == 1 else 1
            for side in (0, 1):
                legs = LEGS["a" if (step == 0) != bool(side) else "b"]
                stamp(im, flip(legs) if side else legs, 24 if side else 3, 13, CRAB)
            # The big claw goes ahead; seen from behind it is on his other side
            big_left = view in ("left", "up")
            lift = (0, 1, 2)[step]
            claws = [(BIG, 2, 1 + lift), (flip(SMALL), 25, 5 - lift)] if big_left else [(SMALL, 3, 5 - lift), (flip(BIG), 23, 1 + lift)]
            if view == "up":
                for art, x, y in claws:
                    stamp(im, art, x, y, CRAB)
            stamp(im, SHELL_BACK if view == "up" else SHELL, 8, 7 + bob, CRAB)
            if view != "up":
                for art, x, y in claws:
                    stamp(im, art, x, y, CRAB)
            save(im, "crab/%03d" % number)
            number += 2 if number == 10 else 1 # 011 was never part of the set

# --- The big blue crab: crowned, with a snarl. Left halves, mirrored to the right ----------------------------
KING = {"K": (0, 0, 0), "H": (143, 180, 255), "R": (74, 120, 224), "M": (51, 85, 181), "D": (34, 58, 125), "y": (242, 193, 78),
        "Y": (181, 132, 42), "o": (255, 122, 48), "w": (255, 236, 170), "k": (20, 14, 44), "b": (236, 226, 200)}
KING_FRONT = grid("""
...KKK..K.........
..KHHK.KRK...K..KK
.KHRK.KRRK..KyKKyy
KHRRKKRRRK..KyyKyy
KRRRRRRRMK.KKKKKKK
KRRRRRRRMK.KooMMKK
KRRRRRRMK..KoooooK
.KRRRRMMKKKKKKKKKR
..KMMMMKKRRRKKRHHH
...KKKDKRRRHHHHHHH
.....KKMRRRRHHRRRR
....KKMRRyRRRRRRyR
...KKKMRRRRMKKKKKK
..KMMKMMRMKbbkbbkb
.KMKKKDMMKkbkkbkkk
.KK.KMDDMMKKKKKKKK
""")
KING_BACK = grid("""
...KKK..K.........
..KHHK.KRK...K..KK
.KHRK.KRRK..KyKKyy
KHRRKKRRRK..KyyKyy
KRRRRRRRMK..KKKKKK
KRRRRRRRMK.KRMMK.K
KRRRRRRMK..KRMMKKR
.KRRRRMMKKKKRMKRRH
..KMMMMKKRRRKKRHHH
...KKKDKRRRHHHHHHH
.....KKMRRHRRRRRRH
....KKMRRyRRRRRRyR
...KKKMRRRRMRRRRMR
..KMMKMMRRRRMRRMRR
.KMKKKDMMRRRRMMRRR
.KK.KMDDMMMMMMMMMM
""")
KING_LEGS = {"a": grid("""
...KMKKDDDDDDDDDDD
..KMMKKMKKKKKKKKKK
..KMK.KMMK.KMK....
..KK..KMK..KMK....
......KK...KK.....
"""), "b": grid("""
....KMKDDDDDDDDDDD
...KMKKMMKKKKKKKKK
..KMK..KMMK.KMK...
..KK....KMK..KMK..
.........KK...KK..
""")}

def king():
    number = 1
    for view in ("down", "left", "right", "up"):
        shell = KING_BACK if view == "up" else KING_FRONT
        for step in range(3):
            im = Image.new("RGBA", (38, 22))
            bob = 0 if step == 1 else 1
            for side in (0, 1):
                legs = KING_LEGS["a" if step == 1 or (step == 0) != bool(side) else "b"]
                for art, y in ((legs, 16 + bob), (shell, bob)):
                    stamp(im, flip(art) if side else art, 19 if side else 1, y, KING)
            if view != "up": # Two bright points: where he looks
                for left in (13, 20):
                    x = left + {"left": 0, "down": 2, "right": 3}[view]
                    for dx in (0, 1):
                        im.putpixel((x + dx, 6 + bob), KING["w"] + (255,))
            save(im, "elite_crab/%03d" % number)
            number += 2 if number == 10 else 1

# --- Rolly polly: plate after plate of slate ------------------------------------------------------------------
BUG = {"#": (0, 0, 0), "H": (176, 176, 190), "R": (124, 124, 146), "M": (88, 86, 112), "D": (56, 52, 78), "L": (150, 104, 74),
       "l": (100, 66, 52), "y": (255, 190, 70), "b": (196, 158, 118), "B": (150, 112, 84)}
BUG_SIDE = grid("""
......########........
....##HHH#HHH###......
...#HHRR#HHRR#HR##....
..#HRRR#HRRR#HRR#R#...
.#HRRR#RRRR#RRRM#RR#..
.#RRRM#RRRM#RRRM#RRM##
#RRRM#RRRM#RRRMM#RyRM#
#RRMM#RRMM#RRMMD#RRRM#
#MMD#MMMD#MMMDD#MMMD#.
#DDD#DDDD#DDDD##DDD#..
.####.####.####.###...
""")
BUG_FRONT = mirror(grid("""
....#####
..##HHHHH
.#HHRRRRR
#HRR#####
#R##HHHHH
##HHRRRRR
#HRRRMMMM
#R#######
##RRRRRRR
#RRyyRRRR
#MRRyRRMM
.#MMMMMMD
..#DDDDDD
...######
"""))
BUG_BACK = mirror(grid("""
....#####
..##RRRRR
.#RRRMMMM
#RR######
#R#HHHHHH
##HHRRRRR
#HRRRRRMM
#R#######
##HHHHHHH
#HRRRRRRR
#RRRMMMMM
.########
.#RRRRRRR
..#MMMMDD
...######
"""))
BELLY = grid("""
......#########.......
...###bbbbbbbbb###....
..#bbBbbBbbBbbBbbb##..
.#bbBbbBbbBbbBbbb#RR#.
#RbBbbBbbBbbBbbb#RyRM#
#RRBBBBBBBBBBBB#RRRRM#
#RRR#RRRR#RRRR#RRMMM#.
.#MMM#MMMM#MMMM#MMD#..
..#DDD#DDDD#DDDD###...
...##############.....
""")

def legs_row(im, x0, x1, y, step, up=False):
    for n, x in enumerate(range(x0, x1, 4)):
        kick = 1 if (n + step) % 2 else 0
        d = -1 if up else 1
        for px, py, c in ((x, y, "#"), (x + 1, y, "L"), (x + 2, y, "#"), (x + kick, y + d, "#"), (x + 1 + kick, y + d, "l"), (x + 2 + kick, y + d, "#"), (x + 1 + kick, y + 2 * d, "#")):
            if 0 <= px < im.width and 0 <= py < im.height:
                im.putpixel((px, py), BUG[c] + (255,))

def feelers(im, points):
    for x, y in points:
        im.putpixel((x, y), (0, 0, 0, 255))

def rolly():
    for step in range(3):
        for view in ("right", "left"):
            im = Image.new("RGBA", (28, 20))
            legs_row(im, 4, 19, 15, step)
            stamp(im, BUG_SIDE, 2, 5 + step % 2, BUG)
            feelers(im, [(23, 10), (24, 9), (25, 8 + step % 2), (24, 12), (25, 13), (26, 13 + step % 2)])
            save(im if view == "right" else im.transpose(Image.FLIP_LEFT_RIGHT), "rolly/%s_%d" % (view, step))
        for view, art in (("down", BUG_FRONT), ("up", BUG_BACK)):
            im = Image.new("RGBA", (28, 20))
            for side in (0, 1):
                for n in range(3):
                    y, out = 7 + n * 4, (n + step + side) % 2
                    for k, c in enumerate("LLl#"):
                        x = (5 - k - out) if side == 0 else (22 + k + out)
                        for dy, ink in ((-1, "#"), (1, "#"), (0, c)):
                            if 0 <= x < 28 and im.getpixel((x, y + dy + k // 2))[3] == 0 or ink == c:
                                im.putpixel((x, y + dy + k // 2), BUG[ink] + (255,))
            if view == "down":
                feelers(im, [(9, 17), (8, 18), (7, 18 + step % 2), (18, 17), (19, 18), (20, 18 + step % 2)])
            stamp(im, art, 5, 2 + step % 2, BUG)
            save(im, "rolly/%s_%d" % (view, step))
    for turn in range(4): # Curled up: eight plates around, turning under a light that stays where it is
        im = Image.new("RGBA", (28, 20))
        cx, cy, r = 13.5, 10.5, 8.2
        for y in range(20):
            for x in range(28):
                dx, dy = x - cx, y - cy
                far = math.hypot(dx, dy)
                if far > r + 0.3:
                    continue
                # The seams bend, so that it looks like a shell and not like a wheel
                seam = (math.degrees(math.atan2(dy, dx)) - turn * 15 + far * 5) % 60
                light = (-dx * 0.5 - dy * 0.9) / r
                c = "H" if light > 0.55 else ("R" if light > 0.0 else ("M" if light > -0.55 else "D"))
                if far > r - 0.9 or (seam * math.radians(1) * far < 1.0 and far > 2.0):
                    c = "#"
                im.putpixel((x, y), BUG[c] + (255,))
        save(im, "rolly/roll_%d" % turn)
    for step in range(2): # On his back, legs in the air
        im = Image.new("RGBA", (28, 20))
        legs_row(im, 6, 17, 8, step, True)
        stamp(im, BELLY, 3, 8, BUG)
        save(im, "rolly/dazed_%d" % step)

# --- Bat --------------------------------------------------------------------------------------------------------
BAT = {"#": (0, 0, 0), "P": (126, 92, 138), "B": (160, 124, 164), "M": (158, 64, 88), "N": (88, 34, 60), "D": (66, 44, 78),
       "r": (255, 84, 62), "w": (244, 238, 226), "k": (30, 10, 24), "e": (186, 96, 104)}
BAT_BODY = mirror(grid("""
.##..
#P#..
#eP##
#PPPP
#PBBP
#rrPP
#PrrP
#PPPk
.#Pwk
.#BBB
..#BP
..#DD
...##
"""))
BAT_BACK = mirror(grid("""
.##..
#P#..
#PP##
#PPPP
#PBPP
#PPPP
#PPBP
#PPPP
.#PPP
.#PBP
..#PP
..#DD
...##
"""))
WINGS = {"up": (grid("""
.##.........
#NM#........
#NMM##......
#NMMMM##....
#NM#MMMM##..
##.#NMM#MM##
#...#NM##MMM
.....#N#.#MM
......##..##
"""), -5), "mid": (grid("""
....#####...
..##MMMMM###
.#NMMMMMMMMM
#NMM#MMM#MMM
#NM#.#MM#.#M
##....#M#..#
#......#....
"""), 3), "down": (grid("""
.........###
.......##MMM
.....##MMMMM
...##MMMMMMM
..#NMMM#MMMM
.#NMMM#.#MM#
.#NMM#..#M#.
#NMM#....#..
#NM#........
###.........
"""), 4)}
BAT_SIDE = grid("""
.......##.##..
......#P##P#..
.....#ePP#eP#.
...##PPPPPPP#.
..#PBPPPPPrr##
.#BBPPPPPPPrP#
#BBBPPPPPPPPk#
#BBBBPPPPPw#w.
.#DBBBPPP##...
..##DDD##.....
...#k##k#.....
""")
SIDE_WINGS = {"up": (grid("""
.##.......
#NM#......
#NMM##....
#NMMMM#...
.#N#MMM#..
.##.#MMM#.
.#...#MMM#
......#NM#
.......##.
"""), 2, -6), "mid": (grid("""
..###.....
##MMM###..
#NMMMMMM#.
#N##MMMM#.
##..#NM#..
#....##...
"""), 1, 2), "down": (grid("""
...####...
..#MMMM#..
.#NMMMM#..
.#NMMM#...
#NM#NM#...
#N#.#N#...
##...#....
"""), 1, 6)}

def bat():
    for n, flap in enumerate(("up", "mid", "down", "mid")):
        rise = {"up": 1, "mid": 0, "down": -1}[flap]
        for view, body in (("down", BAT_BODY), ("up", BAT_BACK)):
            im = Image.new("RGBA", (34, 24))
            wing, y = WINGS[flap]
            stamp(im, wing, 1, 8 + y + rise, BAT)
            stamp(im, flip(wing), 21, 8 + y + rise, BAT)
            stamp(im, body, 12, 6 + rise, BAT)
            save(im, "bat/%s_%d" % (view, n))
        im = Image.new("RGBA", (34, 24))
        wing, x, y = SIDE_WINGS[flap]
        stamp(im, BAT_SIDE, 10, 8 + rise, BAT)
        stamp(im, wing, 8 + x, 8 + y + rise, BAT)
        save(im, "bat/right_%d" % n)
        save(im.transpose(Image.FLIP_LEFT_RIGHT), "bat/left_%d" % n)

crab()
king()
rolly()
bat()
