"""Makes the specialization emblems (src/Assets/EMBLEMS/<Job>_<tab>.png).

Most are badges from the asset library as they are; the missing ones are put together from the
separate layers of the same artist's files. Needs Pillow.
    python tools/make_emblems.py [library folder] [out folder]
"""
import glob
import os
import struct
import sys

from PIL import Image, ImageFilter

LIB = sys.argv[1] if len(sys.argv) > 1 else "D:/GameAssets"
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "../src/Assets/EMBLEMS")
SIZE = 400
STEP = 3  # Reads every third pixel of the 2500-3000 px layers
WORK = 800

# Tabs: 0 Berserker, 1 Vanguard, 2 Warlord
READY = {
    "Warrior_0": "warrior", "Warrior_1": "humans",
    "Druid_0": "hunter", "Druid_1": "beastmen", "Druid_2": "wood_elves",
    "Assassin_0": "assassin", "Assassin_2": "rogue",
    "Barbarian_0": "orcs", "Barbarian_1": "barbarian", "Barbarian_2": "werewolf",
    "Necromancer_0": "necro", "Necromancer_1": "undead",
    "Sorceress_1": "elves", "Sorceress_2": "mage",
}
# Bottom to top: (badge, layer, x, y, scale, options). x and y move the layer on an 800 px canvas;
# options: hue (turn, 0-1), sat, lum, rot, box (use only this part), shadow (off for things at the very back)
MADE = {
    "Warrior_2": [
        ("humans", 2, 0, -10, 1.0, {"shadow": 0}),
        ("paladin", 3, 0, -10, 1.12, {"lum": 0.85}),
        ("paladin", 6, 0, -10, 1.12, {}),
        ("warrior", 7, -18, -70, 1.05, {}),
        ("priest", 6, 0, 55, 0.92, {"sat": 0.6}),
    ],
    "Assassin_1": [
        ("rogue", 1, 0, 10, 1.05, {"shadow": 0}),
        ("assassin", 1, 0, -20, 1.0, {"shadow": 0}),
        ("assassin", 5, 0, 0, 1.0, {"shadow": 0}),
        ("assassin", 3, 0, 0, 1.0, {}),
        ("elves", 3, 0, 15, 0.92, {"hue": 0.47, "sat": 1.15, "lum": 0.92}),
    ],
    "Necromancer_2": [
        ("necro", 3, 0, 40, 1.0, {"shadow": 0}),
        ("necro", 6, 0, 0, 1.15, {"shadow": 0}),
        ("necro", 4, 0, 0, 1.0, {}),
        ("alchemy", 4, 0, 55, 0.95, {"hue": 0.42, "sat": 0.9, "lum": 0.85}),
        ("necro", 10, 0, 175, 0.52, {}),
    ],
    "Sorceress_0": [
        ("mage", 7, 0, 40, 1.0, {"box": (0, 0, 300, 800), "shadow": 0}),
        ("mage", 7, 0, 40, 1.0, {"box": (500, 0, 800, 800), "shadow": 0}),
        ("demons", 1, 0, 0, 1.0, {"hue": 0.13, "sat": 0.85, "shadow": 0}),
        ("mage", 2, 0, 0, 0.74, {}),
        ("mage", 7, 24, 246, 2.1, {"box": (300, 0, 500, 186)}),
        ("mage", 9, 0, 40, 1.0, {"shadow": 0}),
    ],
}


def read_layers(path):
    buf = open(path, "rb").read()
    pos = 12
    _ch, height, width, _depth, _mode = struct.unpack_from(">HIIHH", buf, pos)
    pos += 14
    for _ in range(2):
        pos += 4 + struct.unpack_from(">I", buf, pos)[0]
    pos += 8
    count = abs(struct.unpack_from(">h", buf, pos)[0])
    pos += 2
    layers = []
    for _ in range(count):
        t, l, b, r, n = struct.unpack_from(">iiiiH", buf, pos)
        pos += 18
        channels = [struct.unpack_from(">hI", buf, pos + 6 * i) for i in range(n)]
        pos += 6 * n + 12
        pos += 4 + struct.unpack_from(">I", buf, pos)[0]
        layers.append((l, t, r, b, channels))
    result = []
    for l, t, r, b, channels in layers:
        spots = []
        for cid, size in channels:
            spots.append((cid, pos))
            pos += size
        result.append((l, t, r, b, spots))
    return width, height, result, buf


def layer_image(doc, index):
    width, height, layers, buf = doc
    l, t, r, b, spots = layers[index]
    w, h = r - l, b - t
    x0, y0 = -l % STEP, -t % STEP
    planes = {}
    for cid, p in spots:
        if cid < -1:
            continue
        packed = struct.unpack_from(">H", buf, p)[0]
        p += 2
        rows = []
        if packed == 0:
            rows = [buf[p + y * w:p + y * w + w][x0::STEP] for y in range(y0, h, STEP)]
        else:
            lengths = struct.unpack_from(">%dH" % h, buf, p)
            starts = [p + 2 * h]
            for n in lengths:
                starts.append(starts[-1] + n)
            for y in range(y0, h, STEP):
                a, end, row = starts[y], starts[y + 1], []
                while a < end:
                    k = buf[a]
                    a += 1
                    if k < 128:
                        row.append(buf[a:a + k + 1])
                        a += k + 1
                    elif k > 128:
                        row.append(buf[a:a + 1] * (257 - k))
                        a += 1
                rows.append(b"".join(row).ljust(w, b"\0")[x0:w:STEP])
        planes[cid] = Image.frombytes("L", (len(rows[0]), len(rows)), b"".join(rows))
    solid = Image.new("L", planes[0].size, 255)
    im = Image.merge("RGBA", [planes[0], planes[1], planes[2], planes.get(-1, solid)])
    full = Image.new("RGBA", (-(-width // STEP), -(-height // STEP)))
    full.paste(im, ((l + x0) // STEP, (t + y0) // STEP))
    return full.resize((WORK, WORK), Image.BICUBIC)


def recolor(im, hue=0.0, sat=1.0, lum=1.0):
    h, s, v = im.convert("RGB").convert("HSV").split()
    h = h.point(lambda p: int(p + hue * 256) % 256)
    s = s.point(lambda p: min(255, int(p * sat)))
    v = v.point(lambda p: min(255, int(p * lum)))
    out = Image.merge("HSV", (h, s, v)).convert("RGB").convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def find(folder, badge):
    for path in glob.glob("%s/%s/*" % (LIB, folder)):
        if os.path.splitext(os.path.basename(path))[0].lower() == badge:
            return path
    return None


def finish(name, im):
    im = im.crop(im.getbbox())
    im.thumbnail((SIZE - 8, SIZE - 8), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.alpha_composite(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2))
    out.save("%s/%s.png" % (OUT, name), optimize=True)
    print(name)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, badge in READY.items():
        path = find("rpgclassbadges/Badge_png", "badge_" + badge) or find("rpgclassbadges/*", "badge_" + badge) or find("racesbadges/RacesBadges_png", badge)
        finish(name, Image.open(path).convert("RGBA").reduce(3))
    docs = {}
    for name, recipe in MADE.items():
        canvas = Image.new("RGBA", (WORK + 200, WORK + 200))
        for badge, layer, x, y, scale, opt in recipe:
            if badge not in docs:
                docs[badge] = read_layers(find("rpgclassbadges/Badge_psd", "badge_" + badge) or find("racesbadges/RacesBadges_psd", badge) or find("rpgprofessionsbadges/RpgProfessionsBadges_psd", badge))
            im = layer_image(docs[badge], layer)
            if opt.get("box"):
                part = Image.new("RGBA", im.size)
                part.paste(im.crop(opt["box"]), opt["box"][:2])
                im = part
            box = im.getbbox()
            mid = ((box[0] + box[2]) / 2 + 100 + x, (box[1] + box[3]) / 2 + 100 + y)
            im = im.crop(box)
            im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
            if opt.get("rot"):
                im = im.rotate(opt["rot"], Image.BICUBIC, True)
            im = recolor(im, opt.get("hue", 0.0), opt.get("sat", 1.0), opt.get("lum", 1.0))
            place = Image.new("RGBA", canvas.size)
            place.alpha_composite(im, (int(mid[0] - im.width / 2), int(mid[1] - im.height / 2)))
            if opt.get("shadow", 1):
                dark = place.getchannel("A").filter(ImageFilter.GaussianBlur(14)).point(lambda p: int(p * 0.75))
                dark = Image.composite(dark, Image.new("L", canvas.size), canvas.getchannel("A").point(lambda p: 255 if p > 128 else 0))
                shade = Image.new("RGBA", canvas.size, (12, 8, 16, 255))
                shade.putalpha(dark)
                canvas.alpha_composite(shade, (0, 8), (0, 0, canvas.width, canvas.height - 8))
            canvas.alpha_composite(place)
        finish(name, canvas)


main()
