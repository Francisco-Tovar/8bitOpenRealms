"""Draws the camp fire: one row per stage (Camp.STAGES), from embers in the ash to a bonfire, twelve
frames each. Needs Pillow:
    python -P tools/build_fire_art.py [out.png]
"""
import math
import random
import sys
from multiprocessing import Pool

from PIL import Image

OUT = "src/Assets/World/npc/camp_fire.png"
W, H = 72, 96      # Of one frame
CX, CY = 36, 80    # The middle of the hearth in it
FRAMES = 12

FLAME = [(0.08, "5c1010"), (0.26, "b3261a"), (0.6, "ea5a1a"), (1.3, "ff9a26"), (2.3, "ffd047"), (3.7, "fff3b0")]
WOOD = ["1d0f0a", "3a2014", "573220", "754730", "936044"]
CHAR = ["0b0808", "161112", "231b1b", "33292a", "463a39"]
STONE = ["16171d", "2a2d37", "424754", "5f6675", "868d9b"]
GLOW = ["6e1710", "b3301a", "f0641e", "ffb03a", "ffe07a"]
ASH = ["1a1717", "262122", "352e2f"]
WARM = (255, 138, 44)
BLACK = "000000"

# ring: half width of the ring of stones. flames: place, height and half width of its
# tongues. logs: from, to and thickness, from the middle of the hearth, y up. burnt: how much of the wood is charred. glow: how brightly it glows.
STAGES = [
    dict(ring=12, stones=9, gaps=(2, 6), flames=[], heat=0.12, burnt=1.0, glow=0.75,
         back=[((-9, 2), (6, 4), 1.9)], front=[((-4, -2), (9, 1), 1.9)]),
    dict(ring=14, stones=11, gaps=(3,), flames=[(0, 17, 4.6), (-4, 8, 2.6)], heat=0.35, burnt=0.75, glow=0.8,
         back=[((-10, 2), (5, 6), 2.0), ((10, 2), (-5, 6), 2.0)], front=[((-8, -3), (7, 0), 2.0)]),
    dict(ring=16, stones=13, gaps=(), flames=[(0, 31, 7.0), (-6, 17, 4.0), (6, 20, 4.0)], heat=0.55, burnt=0.4, glow=0.85,
         back=[((-12, 1), (4, 15), 2.1), ((12, 1), (-4, 15), 2.1), ((-7, -1), (2, 16), 2.0)],
         front=[((-13, -2), (-8, 5), 2.1), ((13, -2), (8, 5), 2.1), ((-11, -4), (11, -4), 2.1)]),
    dict(ring=20, stones=16, gaps=(), flames=[(-1, 49, 9.5), (-9, 28, 5.5), (9, 33, 5.5), (3, 40, 6.0)], heat=0.8, burnt=0.3, glow=0.95,
         back=[((-14, 3), (14, 3), 2.4), ((-15, 1), (5, 21), 2.3), ((15, 1), (-5, 21), 2.3), ((-9, -1), (3, 23), 2.2)],
         front=[((-15, -2), (-9, 6), 2.4), ((15, -2), (9, 6), 2.4), ((-14, -5), (14, -5), 2.5)]),
    dict(ring=26, stones=21, gaps=(), flames=[(0, 73, 13.0), (-13, 42, 7.5), (13, 48, 7.5), (-6, 60, 8.0), (7, 56, 8.0)], heat=1.0, burnt=0.25, glow=1.0,
         back=[((-19, 4), (19, 4), 2.7), ((-19, 9), (19, 9), 2.6), ((-20, 2), (7, 36), 2.5), ((20, 2), (-7, 36), 2.5), ((-11, 0), (4, 39), 2.4)],
         front=[((-20, -3), (-14, 7), 2.7), ((20, -3), (14, 7), 2.7),
                ((-19, -6), (19, -6), 2.8), ((-19, 0), (-12, 10), 2.5), ((19, 0), (12, 10), 2.5), ((-18, -1), (18, -1), 2.6)]),
]


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))


FLAMES = [rgb(color) for _, color in FLAME] # From cool to hot


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def noise(x, y, seed):
    return random.Random(x * 7919 + y * 104729 + seed * 31).random()


class Frame:
    def __init__(self):
        self.px = {}

    def put(self, x, y, color):
        if 0 <= x < W and 0 <= y < H:
            self.px[(x, y)] = color

    def shape(self, pixels):
        """Pixels with a black line around them."""
        for x, y in pixels:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in pixels:
                    self.put(x + dx, y + dy, rgb(BLACK))
        for (x, y), color in pixels.items():
            self.put(x, y, color)


def log(frame, stage, spot, index, t):
    (x0, y0), (x1, y1), r = spot
    x0, x1, y0, y1 = CX + x0, CX + x1, CY - y0, CY - y1
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    pixels = {}
    for y in range(int(min(y0, y1) - r - 1), int(max(y0, y1) + r + 2)):
        for x in range(int(min(x0, x1) - r - 1), int(max(x0, x1) + r + 2)):
            along = ((x - x0) * dx + (y - y0) * dy) / length
            off = ((x - x0) * dy - (y - y0) * dx) / length * (1 if dx >= 0 else -1)
            if not -0.4 <= along <= length + 0.4 or abs(off) > r:
                continue
            # The heart of the fire is in the middle: the wood is burnt there, and glows in the cracks
            near = max(0.0, 1.0 - math.hypot((x - CX) / (stage["ring"] * 0.95), (y - CY + 3) / (stage["ring"] * 0.8)))
            burnt = near + stage["burnt"] * 0.75 > 0.55 + 0.35 * noise(int(along), 0, index)
            ramp = CHAR if burnt else WOOD
            tone = 2 + (1 if off > r * 0.35 else 0) - (1 if off < -r * 0.35 else 0) # Lit from above
            grain = noise(int(along / 2), round(off), index + 9)
            color = rgb(ramp[max(0, min(4, tone + (1 if grain > 0.82 else -1 if grain < 0.16 else 0)))])
            crack = noise(int(along), round(off) + 50, index + 3)
            if burnt and crack < 0.36 * stage["glow"]:
                pulse = 0.5 + 0.5 * math.sin(math.tau * (t + crack * 9.0))
                color = rgb(GLOW[min(4, int(near * 2.2 * stage["glow"] + pulse * 1.9 + 0.2))])
            elif not burnt:
                color = mix(color, WARM, 0.30 * stage["heat"] * near)
            pixels[(x, y)] = color
    # The sawn end that looks at us
    low = (x0, y0) if y0 >= y1 else (x1, y1)
    if y0 != y1 and stage["burnt"] < 1.0:
        for y in range(int(low[1] - r), int(low[1] + r + 1)):
            for x in range(int(low[0] - r), int(low[0] + r + 1)):
                far = math.hypot(x - low[0], y - low[1])
                if far <= r:
                    pixels[(x, y)] = rgb("b07a4c" if far > 1.2 else "7c5233")
    frame.shape(pixels)


def stones(frame, stage, front):
    count = stage["stones"]
    spots = []
    for i in range(count):
        if i in stage["gaps"]:
            continue
        angle = math.tau * (i + 0.5 * noise(i, 1, 4) - 0.25) / count
        spots.append((math.sin(angle), i, math.cos(angle)))
    for s, i, c in sorted(spots):
        if (s > 0.12) != front:
            continue
        x0, y0 = CX + c * stage["ring"], CY + s * stage["ring"] * 0.42 + 1
        rx = 2.5 + 1.1 * noise(i, 2, 4) + stage["ring"] * 0.02
        ry = rx * (0.72 + 0.15 * noise(i, 3, 4))
        pixels = {}
        for y in range(int(y0 - ry - 1), int(y0 + ry + 2)):
            for x in range(int(x0 - rx - 1), int(x0 + rx + 2)):
                ex, ey = (x - x0) / rx, (y - y0) / ry
                if ex * ex + ey * ey > 1.0:
                    continue
                tone = 1.9 - ey * 1.5 + (noise(x, y, 6) - 0.5) * 0.9
                color = rgb(STONE[max(0, min(4, round(tone)))])
                # The side that faces the fire is warm
                facing = -ex * c - ey * (s * 0.9 if s > 0 else -0.2)
                color = mix(color, WARM, max(0.0, min(1.0, facing)) * 0.62 * stage["heat"])
                pixels[(x, y)] = color
        frame.shape(pixels)


def ash(frame, stage, t):
    for y in range(CY - 12, CY + 13):
        for x in range(CX - 30, CX + 31):
            far = math.hypot((x - CX) / stage["ring"], (y - CY) / (stage["ring"] * 0.42))
            if far > 1.0:
                continue
            grain = noise(x, y, 2)
            color = rgb(ASH[int(grain * 3)])
            if noise(x, y, 8) < (0.62 - 0.55 * far) * stage["glow"]:
                pulse = 0.5 + 0.5 * math.sin(math.tau * (t + grain * 5.0))
                color = rgb(GLOW[min(4, int((1.0 - far) * 1.7 + pulse * 1.7))])
            frame.put(x, y, color)


def tongue(heat, t, seed, middle, height, width, spread=1.0, base=0):
    dice = random.Random(seed)
    blobs = []
    for i in range(int(12 + width * 2.2)):
        side = dice.triangular(-1, 1, 0)
        speed = dice.choice((1, 1, 2)) if height < 40 else 1
        age = (t * speed + dice.random()) % 1.0
        reach = height * (1.0 - 0.62 * abs(side)) * dice.uniform(0.72, 1.0)
        sway = math.sin(math.tau * (t - age * 1.1) + side * 2.0 + seed) * (1.5 + width * 0.34) * age - middle * 0.45 * age
        x = CX + middle + side * width * spread * (1.0 - age) ** 0.7 + sway
        y = CY + 1 - base - age ** 1.05 * reach
        radius = width * dice.uniform(0.42, 0.6) * (1.0 - age) ** 0.62 + 0.7
        blobs.append((x, y, radius))
    for bx, by, radius in blobs:
        for y in range(int(by - radius * 1.5), int(by + radius * 1.2) + 1):
            for x in range(int(bx - radius), int(bx + radius) + 2):
                dy = (y - by) * (0.68 if y < by else 0.95)
                part = 1.0 - ((x - bx) ** 2 + dy * dy) / (radius * radius)
                if part > 0:
                    heat[(x, y)] = heat.get((x, y), 0.0) + part * part


def flames(frame, heat, height, tongues=1):
    for (x, y), value in heat.items():
        # Cooler toward the tips
        value *= (1.05 - 0.5 * max(0.0, (CY - y) / height)) / (0.72 + 0.28 * tongues) # Many tongues do not burn hotter
        if y > CY + 3:
            continue
        for level, color in reversed(FLAME):
            if value > level:
                behind = frame.px.get((x, y))
                if behind not in FLAMES or FLAMES.index(behind) < FLAMES.index(rgb(color)):
                    frame.put(x, y, rgb(color))
                break


def draw(job):
    index, number = job
    stage = STAGES[index]
    t = number / FRAMES
    frame = Frame()
    ash(frame, stage, t)
    stones(frame, stage, False)
    for i, spot in enumerate(stage["back"]):
        log(frame, stage, spot, i, t)
    tongues = stage["flames"]
    heat = {}
    for i, (middle, height, width) in enumerate(tongues):
        tongue(heat, t, 5 + index * 10 + i, middle, height, width)
    if not tongues and number in (3, 4, 5, 6): # Now and then a little flame licks up and dies
        tongue(heat, t, 3, 0, (3, 6, 5, 3)[number - 3], 1.8, 0.6, 3)
    flames(frame, heat, max([8] + [height for _, height, _ in tongues]), max(1, len(tongues)))
    for i, spot in enumerate(stage["front"]):
        log(frame, stage, spot, i + 20, t)
    if tongues: # Low flames in front of the wood
        heat = {}
        _, height, width = tongues[0]
        for i in range(3):
            tongue(heat, t, 90 + index * 10 + i, (i - 1) * width * 0.85, height * (0.24, 0.32, 0.27)[i], width * 0.36, 1.0, -1)
        flames(frame, heat, height * 0.4)
    stones(frame, stage, True)
    return job, frame.px


def main():
    sheet = Image.new("RGBA", (W * FRAMES, H * len(STAGES)))
    jobs = [(s, f) for s in range(len(STAGES)) for f in range(FRAMES)]
    with Pool(4) as pool:
        for (s, f), px in pool.map(draw, jobs):
            for (x, y), color in px.items():
                sheet.putpixel((f * W + x, s * H + y), color + (255,))
    sheet.save(sys.argv[1] if len(sys.argv) > 1 else OUT)


if __name__ == "__main__":
    main()
