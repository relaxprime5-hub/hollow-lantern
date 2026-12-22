#!/usr/bin/env python3
"""Hollow Lantern'in tüm pixel art'ını üretir: python3 tools/make_art.py"""
import os, random, math
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
os.makedirs(OUT, exist_ok=True)

C = {
    ".": None, "k": "#14111f", "w": "#f4f0e8", "s": "#e8b794", "S": "#c28a6b",
    "h": "#6b3f2a", "H": "#4a2a1f", "g": "#2f6b5e", "G": "#22493f", "y": "#ffd35a",
    "Y": "#d9902b", "b": "#5a4636", "B": "#3a2c25", "r": "#a8433f", "R": "#742c30",
    "a": "#b9b4c2", "A": "#7d7890", "o": "#c8702f", "p": "#8f7ad1", "P": "#5c4c94",
    "c": "#cfe8ff", "n": "#2b3a67",
}

def rgba(h, a=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)

def art(rows):
    w = max(len(r) for r in rows)
    im = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if C.get(ch):
                im.putpixel((x, y), rgba(C[ch]))
    return im

def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))

# ---------------- karakterler (16x20, 3 kare x 3 yön) ----------------
HEAD_D = [
    "................",
    ".....kkkkkk.....",
    "....khhhhhhk....",
    "...khhhhhhhhk...",
    "...khhsssshhk...",
    "...khsksskshk...",
    "...khsssssshk...",
    "....kssSSssk....",
]
HEAD_U = [
    "................",
    ".....kkkkkk.....",
    "....khhhhhhk....",
    "...khhhhhhhhk...",
    "...khhhhhhhhk...",
    "...khhhhhhhhk...",
    "...khhHhhHhhk...",
    "....khhhhhhk....",
]
HEAD_S = [
    "................",
    ".....kkkkkk.....",
    "....khhhhhhk....",
    "...khhhhhhhhk...",
    "...khhhhsssk....",
    "...khhhssksk....",
    "...khhhssssk....",
    "....khhsSSk.....",
]
BODY_D = [
    "...kkggggggkk...",
    "..kGggggggggGk..",
    "..kGkggyyggkGk..",
    "..ksksbbbbsksk..",
    "...kkggggggkk...",
    "....kggggggk....",
    "....kGggggGk....",
]
BODY_U = [
    "...kkggggggkk...",
    "..kGggggggggGk..",
    "..kGkggggggkGk..",
    "..kskggggggksk..",
    "...kkggggggkk...",
    "....kggggggk....",
    "....kGggggGk....",
]
BODY_S = [
    "....kkgggk......",
    "....kggggggk....",
    "....kgGGgggk....",
    "....kbGsbbbk....",
    "....kggggggk....",
    "....kggggggk....",
    "....kGggggGk....",
]
LEGS = {
    "d": [
        ["....kBBkkBBk....", "....kBBkkBBk....", "....kkk..kkk....", "................", "................"],
        ["....kBBkkBBk....", "....kkkkkBBk....", ".........kkk....", "................", "................"],
        ["....kBBkkBBk....", "....kBBkkkkk....", "....kkk.........", "................", "................"],
    ],
    "s": [
        [".....kBBBk......", ".....kBBBk......", ".....kkkkkk.....", "................", "................"],
        ["....kBBkBBk.....", "...kBBk..kBBk...", "...kkk....kkk...", "................", "................"],
        [".....kBBBk......", "......kBBBk.....", "......kkkkk.....", "................", "................"],
    ],
}

def character(name, repl, lantern=False, extra=None):
    sheet = Image.new("RGBA", (16 * 3, 20 * 3), (0, 0, 0, 0))
    for row, (head, body, legs) in enumerate([(HEAD_D, BODY_D, "d"), (HEAD_U, BODY_U, "d"), (HEAD_S, BODY_S, "s")]):
        for f in range(3):
            rows = (head + body + LEGS[legs][f])[:20]
            rows = ["".join(repl.get(ch, ch) for ch in r) for r in rows]
            im = art(rows)
            fr = Image.new("RGBA", (16, 20), (0, 0, 0, 0))
            fr.alpha_composite(im, (0, 1 if f else 2))
            if lantern and row != 1:
                lx = 0 if row == 0 else 10
                lan = art([".kk.", "kyyk", "kywk", "kYYk", ".kk."])
                fr.alpha_composite(lan, (lx, 11))
            if extra:
                extra(fr, row)
            sheet.alpha_composite(fr, (f * 16, row * 20))
    save(sheet, name)

def apron(fr, row):
    if row != 1:
        d = ImageDraw.Draw(fr)
        d.rectangle([6, 12, 9, 16], fill=rgba("#d8cfc0"))
        d.line([6, 12, 9, 12], fill=rgba("#7d7890"))

def beard(fr, row):
    if row != 1:
        d = ImageDraw.Draw(fr)
        d.rectangle([5 if row == 0 else 8, 8, 10 if row == 0 else 11, 10], fill=rgba("#d8d4e0"))

character("wren", {}, lantern=True)
character("brenna", {"h": "o", "H": "r", "g": "b", "G": "B"}, extra=apron)
character("villager", {"h": "a", "H": "A", "g": "n", "G": "k"}, extra=beard)
character("child", {"h": "H", "g": "r", "G": "R"})

# Moth: 2 kare
m1 = art([
    "...k......k...", "....k....k....", ".kkk.kkkk.kkk.", "kpppkcwwckpppk", "kpwpPwkwkPpwpk",
    "kpppPcwwcPpppk", ".kPPkkccckPPk.", "..kPk.kk.kPk..", "...k......k...", "..............",
])
m2 = art([
    "...k......k...", "....k....k....", ".....kkkk.....", "...kkcwwckk...", "..kpPwkwkPpk..",
    "..kpPcwwcPpk..", "..kwPkccckwk..", "..kPPk.kkPPk..", "...kk....kk...", "..............",
])
moth = Image.new("RGBA", (28, 10))
moth.paste(m1, (0, 0)); moth.paste(m2, (14, 0))
save(moth, "moth")

# ---------------- karolar ----------------
random.seed(7)

def tile(base):
    return Image.new("RGBA", (16, 16), rgba(base))

def speckle(im, color, n, size=1):
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = random.randrange(16 - size), random.randrange(16 - size)
        d.rectangle([x, y, x + size - 1, y + size - 1], fill=rgba(color))

GRASS = "#2e4a44"
def grass(v):
    t = tile(GRASS)
    speckle(t, "#35554c", 10, 2); speckle(t, "#27403c", 8)
    d = ImageDraw.Draw(t)
    if v:
        for _ in range(2 + v):
            x, y = random.randrange(2, 13), random.randrange(3, 13)
            d.line([x, y, x, y + 2], fill=rgba("#4c7a62")); d.line([x + 2, y + 1, x + 2, y + 2], fill=rgba("#4c7a62"))
    if v == 2:
        for _ in range(3):
            x, y = random.randrange(2, 14), random.randrange(2, 14)
            d.point((x, y), fill=rgba("#e8d8ff")); d.point((x, y + 1), fill=rgba("#4c7a62"))
    return t
for v in range(3):
    save(grass(v), "grass%d" % v)

p = tile("#6d5a4c"); speckle(p, "#7d695a", 12, 2); speckle(p, "#594a40", 10); save(p, "path")

for f in range(2):
    wt = tile("#25405f"); d = ImageDraw.Draw(wt)
    for y, x in [(3, 2), (8, 9), (12, 4)]:
        x = (x + f * 3) % 12
        d.line([x, y, x + 3, y], fill=rgba("#4f7ca6"))
    save(wt, "water%d" % f)

fl = tile(GRASS); speckle(fl, "#27403c", 8)
d = ImageDraw.Draw(fl)
for x in (2, 11):
    d.rectangle([x, 3, x + 2, 14], fill=rgba("#6b5140")); d.line([x, 3, x, 14], fill=rgba("#8a6a52")); d.point((x + 1, 2), fill=rgba("#8a6a52"))
d.rectangle([0, 6, 15, 7], fill=rgba("#7a5c48")); d.rectangle([0, 11, 15, 12], fill=rgba("#5a4234"))
save(fl, "fence")

def fence_v(d):
    d.line([7, 0, 7, 15], fill=rgba("#5a4234"), width=3); d.line([7, 0, 7, 15], fill=rgba("#7a5c48"))
    d.rectangle([5, 3, 10, 14], fill=rgba("#6b5140"), outline=rgba("#14111f"))
    d.line([6, 4, 9, 4], fill=rgba("#a07c5c")); d.line([6, 5, 6, 13], fill=rgba("#8a6a52"))
fv = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); fence_v(ImageDraw.Draw(fv)); save(fv, "fence_v")

def bush():
    im = Image.new("RGBA", (16, 13), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for box in ([0, 4, 9, 12], [6, 3, 15, 12], [3, 0, 12, 10]):
        d.ellipse(box, fill=rgba("#24483f"), outline=rgba("#14111f"))
    d.ellipse([4, 2, 10, 7], fill=rgba("#356453"))
    for p in ((5, 6), (11, 7), (8, 3)):
        d.point(p, fill=rgba("#e8d8ff"))
    return im
save(bush(), "bush")

def barrel():
    im = Image.new("RGBA", (12, 15), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([1, 2, 10, 14], fill=rgba("#7a5c48"), outline=rgba("#14111f"))
    d.ellipse([1, 0, 10, 4], fill=rgba("#5a4234"), outline=rgba("#14111f"))
    for y in (5, 11):
        d.line([1, y, 10, y], fill=rgba("#4a4458"))
    d.line([3, 6, 3, 10], fill=rgba("#a07c5c"))
    return im
save(barrel(), "barrel")

def tree():
    im = Image.new("RGBA", (32, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([6, 33, 26, 39], fill=(10, 14, 20, 90))
    d.rectangle([13, 26, 18, 37], fill=rgba("#3d2c2a")); d.line([14, 27, 14, 36], fill=rgba("#5a4038"))
    for w, top, h in [(30, 14, 18), (26, 7, 16), (18, 0, 15)]:
        d.polygon([(16, top), (16 - w // 2, top + h), (16 + w // 2, top + h)], fill=rgba("#1d3a3a"), outline=rgba("#14111f"))
        d.polygon([(16, top + 2), (16 - w // 2 + 5, top + h - 3), (15, top + h - 3)], fill=rgba("#2c5650"))
    return im
save(tree(), "tree")

def house(roof, roof2, name):
    im = Image.new("RGBA", (64, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([4, 26, 59, 55], fill=rgba("#b7a48c"), outline=rgba("#14111f"))
    for x in (4, 22, 41, 57):
        d.rectangle([x, 26, x + 2, 55], fill=rgba("#5a4234"))
    d.rectangle([4, 26, 59, 28], fill=rgba("#5a4234"))
    d.polygon([(0, 28), (12, 3), (51, 3), (63, 28)], fill=rgba(roof), outline=rgba("#14111f"))
    for y in range(8, 28, 5):
        inset = int(12 * (28 - y) / 25)
        d.line([inset + 1, y, 62 - inset, y], fill=rgba(roof2))
        for x in range(inset + 4 + (y % 2) * 3, 60 - inset, 7):
            d.line([x, y + 1, x, y + 3], fill=rgba(roof2))
    d.rectangle([27, 38, 36, 55], fill=rgba("#4a2a1f"), outline=rgba("#14111f")); d.point((34, 47), fill=rgba("#ffd35a"))
    for x in (10, 45):
        d.rectangle([x, 35, x + 8, 43], fill=rgba("#ffd35a"), outline=rgba("#3a2c25"))
        d.line([x + 4, 35, x + 4, 43], fill=rgba("#3a2c25")); d.line([x, 39, x + 8, 39], fill=rgba("#3a2c25"))
    save(im, name)
house("#8d4648", "#682f38", "house_red")
house("#47558a", "#333d68", "house_blue")
house("#6a6276", "#4a4458", "forge")

def simple(w, h, fn, name):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); fn(ImageDraw.Draw(im)); save(im, name)

def lamp(d):
    d.rectangle([7, 8, 8, 23], fill=rgba("#2a2433")); d.rectangle([5, 22, 10, 23], fill=rgba("#2a2433"))
    d.rectangle([4, 2, 11, 9], fill=rgba("#ffd35a"), outline=rgba("#2a2433")); d.rectangle([6, 4, 9, 7], fill=rgba("#fff3b8"))
    d.line([5, 1, 10, 1], fill=rgba("#2a2433")); d.point((7, 0), fill=rgba("#2a2433"))
simple(16, 24, lamp, "lamp")

for f in range(2):
    def fire(d, f=f):
        d.ellipse([1, 10, 14, 15], fill=rgba("#4a4458"))
        d.line([3, 13, 12, 10], fill=rgba("#5a4234"), width=2); d.line([3, 10, 12, 13], fill=rgba("#5a4234"), width=2)
        d.polygon([(8, 1 + f * 2), (12, 9), (8, 12), (4, 9)], fill=rgba("#e0702f"))
        d.polygon([(7 + f * 2, 5), (10, 10), (8, 12), (6, 10)], fill=rgba("#ffd35a"))
    simple(16, 16, fire, "fire%d" % f)

def sign(d):
    d.rectangle([7, 8, 8, 15], fill=rgba("#5a4234"))
    d.rectangle([2, 2, 13, 9], fill=rgba("#8a6a52"), outline=rgba("#14111f"))
    d.line([4, 4, 11, 4], fill=rgba("#3a2c25")); d.line([4, 6, 9, 6], fill=rgba("#3a2c25"))
simple(16, 16, sign, "sign")

def well(d):
    d.ellipse([1, 12, 30, 28], fill=rgba("#7d7890"), outline=rgba("#14111f"))
    d.ellipse([6, 14, 25, 23], fill=rgba("#14111f"))
    for x in (3, 27):
        d.rectangle([x, 2, x + 1, 19], fill=rgba("#5a4234"))
    d.polygon([(0, 7), (16, 0), (31, 7)], fill=rgba("#8d4648"), outline=rgba("#14111f"))
simple(32, 30, well, "well")

def anvil(d):
    d.polygon([(1, 3), (14, 3), (12, 7), (5, 7)], fill=rgba("#7d7890"), outline=rgba("#14111f"))
    d.rectangle([6, 8, 10, 11], fill=rgba("#4a4458")); d.rectangle([3, 12, 13, 15], fill=rgba("#4a4458"), outline=rgba("#14111f"))
simple(16, 16, anvil, "anvil")

# ---------------- ışık ve sis ----------------
def glow():
    n = 96; im = Image.new("RGBA", (n, n))
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - n / 2 + .5, y - n / 2 + .5) / (n / 2)
            a = max(0, 1 - r)
            a = int(a * 5) / 5.0  # basamaklı: pixel hissi
            im.putpixel((x, y), (255, 196, 90, int(90 * a)))
    save(im, "glow")
glow()

def fog():
    n = 128; im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    base = Image.new("L", (n, n), 0); d = ImageDraw.Draw(base)
    random.seed(3)
    for _ in range(26):
        x, y, rx, ry = random.randrange(n), random.randrange(n), random.randrange(10, 28), random.randrange(4, 11)
        v = random.randrange(30, 70)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.ellipse([x - rx + ox, y - ry + oy, x + rx + ox, y + ry + oy], fill=v)
    im.paste((190, 196, 230, 255), (0, 0, n, n)); im.putalpha(base)
    save(im, "fog")
fog()

# ---------------- savaş ----------------
def ringer(freed=False):
    """Hollowed: The Bell Ringer. 72x72."""
    im = Image.new("RGBA", (72, 72), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    W = rgba("#f4f0e8"); K = rgba("#0b0912"); G = rgba("#8b86a8")
    body = rgba("#e9e4f2") if freed else rgba("#171327")
    edge = W if not freed else rgba("#ffd35a")
    # pelerin
    d.polygon([(36, 14), (56, 34), (62, 68), (52, 62), (45, 70), (36, 63), (27, 70), (20, 62), (10, 68), (16, 34)], fill=body, outline=edge)
    for x in (24, 36, 48):
        d.line([x, 44, x - 2 if x < 36 else x + 2 if x > 36 else x, 60], fill=G)
    # kukuleta + yüz
    d.ellipse([22, 4, 50, 34], fill=body, outline=edge)
    d.ellipse([27, 11, 45, 31], fill=K if not freed else rgba("#e8b794"))
    if freed:
        d.arc([30, 17, 34, 21], 200, 340, fill=K); d.arc([38, 17, 42, 21], 200, 340, fill=K); d.arc([32, 21, 40, 27], 20, 160, fill=K)
    else:
        d.rectangle([31, 18, 33, 21], fill=W); d.rectangle([39, 18, 41, 21], fill=W)
        d.line([36, 22, 36, 24], fill=G)
    # kol + çan
    d.line([52, 36, 64, 30], fill=edge, width=3)
    d.line([64, 30, 64, 36], fill=G)
    d.polygon([(60, 36), (68, 36), (71, 46), (57, 46)], fill=rgba("#d9902b"), outline=rgba("#ffd35a"))
    d.rectangle([63, 47, 65, 49], fill=rgba("#ffd35a"))
    d.line([20, 36, 10, 46], fill=edge, width=3)
    return im
save(ringer(), "ringer")
save(ringer(True), "ringer_free")

save(art([".kk.kk.", "kyykyyk", "kywyyyk", "kyyyyyk", ".kyyyk.", "..kyk..", "...k..."]), "heart")
save(art(["...kk...", "..kyyk..", ".kywyyk.", ".kyyyyk.", ".kYyyYk.", "kYYYYYYk", "kkkkkkkk", "...yy..."]), "b_bell")
save(art(["...wwww", "...w..w", "...w..w", "...w...", "...w...", ".www...", "wwww...", ".ww...."]), "b_note")
save(art([".cccc.", "cwwwwc", "cwwwwc", "cwwwwc", "cwwwwc", ".cccc."]), "b_orb")

def title_lantern():
    im = Image.new("RGBA", (48, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    K = rgba("#14111f"); M = rgba("#6a6276")
    d.arc([15, 0, 33, 18], 180, 360, fill=M, width=2)
    d.polygon([(10, 17), (38, 17), (32, 9), (16, 9)], fill=M, outline=K)
    d.rectangle([12, 18, 36, 50], fill=rgba("#ffd35a"), outline=K)
    d.polygon([(24, 22), (31, 38), (24, 46), (17, 38)], fill=rgba("#fff3b8"))
    d.polygon([(24, 32), (28, 40), (24, 45), (20, 40)], fill=rgba("#ffffff"))
    for x in (12, 23, 35):
        d.rectangle([x, 18, x + 1, 50], fill=M)
    d.polygon([(8, 51), (40, 51), (36, 58), (12, 58)], fill=M, outline=K)
    save(im, "title_lantern")
title_lantern()

# ================= tam demo ekleri =================
K = rgba("#0b0912"); W = rgba("#f4f0e8"); GOLD = rgba("#ffd35a")

def enemy(name, fn):
    for freed in (False, True):
        im = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
        fn(ImageDraw.Draw(im), freed, rgba("#e9e4f2") if freed else rgba("#171327"), GOLD if freed else W)
        save(im, name + ("_free" if freed else ""))

def face(d, freed, x, y, eyes="#f4f0e8"):
    if freed:
        d.ellipse([x - 9, y - 10, x + 9, y + 10], fill=rgba("#e8b794"))
        d.arc([x - 6, y - 3, x - 2, y + 1], 200, 340, fill=K); d.arc([x + 2, y - 3, x + 6, y + 1], 200, 340, fill=K)
        d.arc([x - 4, y + 1, x + 4, y + 7], 20, 160, fill=K)
    else:
        d.ellipse([x - 9, y - 10, x + 9, y + 10], fill=K)
        d.rectangle([x - 5, y - 2, x - 3, y + 1], fill=rgba(eyes)); d.rectangle([x + 3, y - 2, x + 5, y + 1], fill=rgba(eyes))

def seamstress(d, freed, body, edge):
    d.polygon([(36, 12), (50, 32), (64, 69), (8, 69), (22, 32)], fill=body, outline=edge)
    for y in (48, 58):
        for x in range(16, 58, 6):
            d.line([x, y, x + 2, y + 2], fill=rgba("#a8433f"))
    d.ellipse([22, 4, 50, 34], fill=body, outline=edge)
    face(d, freed, 36, 21)
    d.ellipse([29, 1, 43, 10], fill=body, outline=edge)
    d.line([20, 38, 8, 28], fill=edge, width=3); d.line([52, 38, 62, 46], fill=edge, width=3)
    d.line([4, 8, 14, 40], fill=rgba("#b9b4c2"), width=2); d.ellipse([3, 5, 8, 11], outline=rgba("#b9b4c2"))
    d.arc([8, 20, 66, 66], 0, 160, fill=rgba("#a8433f"))
    d.rectangle([56, 46, 68, 56], fill=rgba("#742c30"), outline=edge)
enemy("seamstress", seamstress)

def seeker(d, freed, body, edge):
    d.polygon([(36, 30), (48, 42), (54, 64), (18, 64), (24, 42)], fill=body, outline=edge)
    d.line([30, 64, 28, 71], fill=edge, width=3); d.line([42, 64, 44, 71], fill=edge, width=3)
    d.ellipse([20, 10, 52, 42], fill=body, outline=edge)
    face(d, freed, 36, 28, "#8fd6b8")
    for sx in (17, 49):
        d.ellipse([sx, 14, sx + 9, 30], fill=body, outline=edge)
    d.polygon([(36, 11), (27, 5), (27, 16)], fill=rgba("#a8433f"), outline=edge); d.polygon([(36, 11), (45, 5), (45, 16)], fill=rgba("#a8433f"), outline=edge)
    if not freed:
        d.ellipse([25, 34, 33, 42], fill=body, outline=edge); d.ellipse([39, 34, 47, 42], fill=body, outline=edge)
    else:
        d.line([24, 44, 12, 34], fill=edge, width=3); d.line([48, 44, 60, 34], fill=edge, width=3)
enemy("seeker", seeker)

def hunter(d, freed, body, edge):
    d.polygon([(36, 10), (58, 30), (66, 70), (50, 66), (36, 71), (22, 66), (6, 70), (14, 30)], fill=body, outline=edge)
    for x, y in ((16, 34), (20, 30), (52, 30), (56, 34), (24, 28), (48, 28)):
        d.polygon([(x - 4, y + 8), (x, y - 2), (x + 4, y + 8)], fill=rgba("#5a4636"))
    d.ellipse([22, 8, 50, 38], fill=body, outline=edge)
    face(d, freed, 36, 24, "#ffb04a")
    d.polygon([(14, 16), (58, 16), (48, 10), (44, 1), (28, 1), (24, 10)], fill=rgba("#3a2c25"), outline=edge)
    d.line([28, 9, 44, 9], fill=rgba("#a8433f"), width=2)
    d.polygon([(27, 34), (45, 34), (36, 50)], fill=rgba("#b9b4c2"))
    d.arc([46, 20, 70, 68], 270, 90, fill=rgba("#c8702f"), width=3); d.line([58, 20, 58, 68], fill=W)
    d.line([18, 42, 58, 44], fill=edge, width=2)
    if freed:
        d.rectangle([10, 46, 22, 50], fill=rgba("#a07c5c"), outline=K)
enemy("hunter", hunter)

def calder():
    im = Image.new("RGBA", (72, 72), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    A = rgba("#b9b4c2"); A2 = rgba("#7d7890")
    d.polygon([(20, 26), (52, 26), (62, 70), (10, 70)], fill=rgba("#742c30"), outline=K)
    d.rectangle([24, 30, 48, 56], fill=A, outline=K); d.line([36, 30, 36, 56], fill=A2)
    d.ellipse([15, 26, 29, 40], fill=A, outline=K); d.ellipse([43, 26, 57, 40], fill=A, outline=K)
    d.rectangle([26, 56, 33, 71], fill=A2, outline=K); d.rectangle([39, 56, 46, 71], fill=A2, outline=K)
    d.rounded_rectangle([25, 6, 47, 28], radius=7, fill=A, outline=K)
    d.rectangle([28, 15, 44, 18], fill=K); d.point((32, 16), fill=GOLD); d.point((40, 16), fill=GOLD)
    d.polygon([(36, 6), (33, 0), (44, 1), (40, 6)], fill=rgba("#a8433f"))
    d.line([60, 4, 60, 52], fill=W, width=3); d.line([54, 46, 66, 46], fill=A2, width=3); d.line([60, 48, 60, 56], fill=rgba("#5a4234"), width=3)
    d.rectangle([6, 44, 16, 58], fill=GOLD, outline=K); d.line([11, 34, 11, 44], fill=A2); d.line([9, 49, 13, 53], fill=W)
    save(im, "calder")
calder()

character("marta", {"h": "a", "H": "A", "g": "r", "G": "R"}, extra=apron)
character("tom_npc", {"h": "a", "H": "A", "g": "n", "G": "k"}, extra=beard)
def helmet(fr, row):
    d = ImageDraw.Draw(fr)
    d.rectangle([4, 3, 11, 6], fill=rgba("#b9b4c2"), outline=rgba("#14111f"))
    if row == 0:
        d.line([5, 7, 10, 7], fill=rgba("#14111f"))
character("calder_npc", {"h": "a", "H": "A", "g": "a", "G": "A", "b": "r", "B": "R"}, extra=helmet)

# orman karoları
for v in range(3):
    t = tile("#213a39"); speckle(t, "#28453f", 8, 2); speckle(t, "#1a2f30", 10)
    if v:
        d = ImageDraw.Draw(t)
        for _ in range(v * 2):
            x, y = random.randrange(2, 13), random.randrange(3, 13)
            d.line([x, y, x + 1, y + 2], fill=rgba("#35584a"))
    if v == 2:
        speckle(t, "#8d6a4a", 4)
    save(t, "moss%d" % v)
t = tile("#4c4446"); speckle(t, "#5a5052", 10, 2); speckle(t, "#3b3538", 10); save(t, "trail")
t = tile("#4a4458"); d = ImageDraw.Draw(t)
for y in (0, 8):
    d.line([0, y, 15, y], fill=rgba("#2a2433")); d.line([4 + y, y, 4 + y, y + 7], fill=rgba("#2a2433"))
speckle(t, "#5a546a", 8); save(t, "rock")

def small(w, h, name, fn):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); fn(ImageDraw.Draw(im)); save(im, name)

def shroom(d):
    for x, y in ((2, 7), (8, 4)):
        d.rectangle([x + 2, y + 3, x + 3, y + 8], fill=rgba("#d8cfc0"))
        d.pieslice([x, y, x + 6, y + 8], 180, 360, fill=rgba("#8fd6ff"), outline=K)
small(16, 16, "mushroom", shroom)
def bunny(d):
    d.ellipse([4, 8, 12, 15], fill=rgba("#e9e4f2"), outline=K); d.ellipse([5, 4, 11, 10], fill=rgba("#e9e4f2"), outline=K)
    d.rectangle([5, 0, 6, 5], fill=rgba("#e9e4f2"), outline=K); d.rectangle([10, 1, 11, 5], fill=rgba("#e9e4f2"), outline=K)
    d.point((7, 7), fill=K); d.point((9, 7), fill=K); d.line([6, 11, 10, 11], fill=rgba("#a8433f"))
small(16, 16, "bunny", bunny)
def stump(d):
    d.rectangle([2, 6, 13, 14], fill=rgba("#5a4038"), outline=K); d.ellipse([2, 3, 13, 9], fill=rgba("#a07c5c"), outline=K); d.ellipse([5, 5, 10, 7], outline=rgba("#5a4038"))
small(16, 16, "stump", stump)
def grave(d):
    d.rounded_rectangle([3, 1, 12, 15], radius=4, fill=rgba("#7d7890"), outline=K)
    d.line([7, 4, 7, 10], fill=rgba("#3a2c25")); d.line([5, 6, 10, 6], fill=rgba("#3a2c25")); d.rectangle([1, 14, 14, 15], fill=rgba("#2f6b5e"))
small(16, 16, "grave", grave)
def chest(d):
    d.rectangle([2, 6, 13, 14], fill=rgba("#7a5c48"), outline=K); d.pieslice([2, 2, 13, 11], 180, 360, fill=rgba("#8a6a52"), outline=K)
    d.rectangle([7, 7, 8, 10], fill=GOLD)
small(16, 16, "chest", chest)
def thorns(d):
    for i in range(3):
        d.arc([-4 + i * 4, 2 + i * 2, 12 + i * 4, 18 + i], 180, 360, fill=rgba("#3d2c3a"), width=2)
    for x, y in ((2, 4), (7, 2), (12, 6), (5, 9), (10, 11), (14, 12), (1, 12)):
        d.line([x, y, x + 1, y - 2], fill=rgba("#c4a8ff"))
    d.line([0, 14, 15, 13], fill=rgba("#3d2c3a"), width=3)
small(16, 16, "thorns", thorns)
def gate(open_):
    def fn(d):
        d.rectangle([0, 6, 9, 47], fill=rgba("#6a6276"), outline=K); d.rectangle([38, 6, 47, 47], fill=rgba("#6a6276"), outline=K)
        d.pieslice([0, 0, 47, 24], 180, 360, fill=rgba("#6a6276"), outline=K)
        d.rectangle([10, 12, 37, 47], fill=rgba("#e0702f") if open_ else rgba("#3a2c25"), outline=K)
        if open_:
            d.polygon([(14, 47), (21, 16), (27, 16), (34, 47)], fill=rgba("#ffd35a"))
        else:
            for x in (16, 23, 30):
                d.line([x, 13, x, 46], fill=rgba("#7d7890"), width=2)
            d.line([11, 30, 36, 30], fill=rgba("#7d7890"), width=2)
    small(48, 48, "egate_open" if open_ else "egate", fn)
gate(False); gate(True)

# mermiler
save(art(["w.......", ".aaaaaaa", "w......."]), "b_needle")
save(art([".rrrr.", "rrrrrr", "rwrrwr", "rrrrrr", "rwrrwr", ".rrrr."]), "b_button")
save(art(["...k...", ".BBBBB.", "BBBBBBB", ".ooooo.", ".ooooo.", "..ooo..", "...o..."]), "b_acorn")
save(art([".aaaaa.", "akkkkka", "akwkwka", "akkkkka", ".aaaaa."]), "b_eye")
save(art([".w.w.", ".www.", "..h..", "..h..", "..h..", "..h..", "..h..", ".aaa.", "..a.."]), "b_arrow")
save(art(["kk....kk", "kakkkkak", "kaaaaaak", "kaoaaoak", "kaaaaaak", ".kaaaak.", "..kkkk.."]), "b_hound")

# uygulama ikonu
ic = Image.new("RGBA", (48, 48), rgba("#0d0a1c"))
g = Image.open(os.path.join(OUT, "glow.png")).resize((48, 48), Image.NEAREST); ic.alpha_composite(g); ic.alpha_composite(g)
lan = Image.open(os.path.join(OUT, "title_lantern.png")).resize((30, 40), Image.NEAREST); ic.alpha_composite(lan, (9, 4))
ic.resize((192, 192), Image.NEAREST).save(os.path.join(OUT, "icon192.png"))
big = Image.new("RGBA", (432, 432), (0, 0, 0, 0)); big.alpha_composite(lan.resize((180, 240), Image.NEAREST), (126, 96)); big.save(os.path.join(OUT, "icon_fg.png"))
Image.new("RGBA", (432, 432), rgba("#0d0a1c")).save(os.path.join(OUT, "icon_bg.png"))

def tree_var(name, leaf, leaf2, shape):
    im = Image.new("RGBA", (32, 42), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([6, 35, 26, 41], fill=(10, 14, 20, 90))
    d.rectangle([13, 26, 18, 39], fill=rgba("#3d2c2a")); d.line([14, 27, 14, 38], fill=rgba("#5a4038"))
    if shape == "round":
        for box in ([1, 12, 20, 30], [12, 12, 31, 30], [5, 2, 27, 22]):
            d.ellipse(box, fill=rgba(leaf), outline=rgba("#14111f"))
        d.ellipse([8, 5, 19, 15], fill=rgba(leaf2))
        d.ellipse([6, 17, 26, 27], fill=rgba(leaf))
    else:
        d.line([16, 28, 16, 4], fill=rgba("#3d2c2a"), width=4)
        for a, b in (((16, 24), (4, 12)), ((16, 18), (28, 8)), ((16, 12), (8, 2)), ((6, 14), (3, 6)), ((25, 11), (30, 14))):
            d.line([a, b], fill=rgba("#5a4038"), width=2)
        d.point((8, 2), fill=rgba("#c4a8ff")); d.point((28, 7), fill=rgba("#c4a8ff"))
    save(im, name)
tree_var("tree_round", "#24483f", "#356453", "round")
tree_var("tree_violet", "#2c2f52", "#474a7a", "round")
tree_var("tree_dead", "#000000", "#000000", "dead")

def tuft(name, stem, bloom):
    im = Image.new("RGBA", (9, 7), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for x0, x1, y1 in ((3, 1, 2), (4, 4, 1), (5, 7, 3)):
        d.line([x0, 6, x1, y1], fill=rgba(stem))
        d.point((x1, y1), fill=rgba(bloom))
        if bloom != stem:
            d.point((x1 - 1, y1), fill=rgba(bloom)); d.point((x1, y1 - 1), fill=rgba(bloom))
    save(im, name)
tuft("tuft", "#4c7a62", "#4c7a62")
tuft("flower_blue", "#3f6655", "#8fd6ff")
tuft("flower_violet", "#3f6655", "#c4a8ff")

def log():
    im = Image.new("RGBA", (30, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([4, 2, 26, 11], fill=rgba("#5a4038"), outline=rgba("#14111f"))
    d.ellipse([0, 2, 8, 11], fill=rgba("#a07c5c"), outline=rgba("#14111f")); d.ellipse([2, 4, 6, 9], outline=rgba("#5a4038"))
    d.line([10, 5, 22, 5], fill=rgba("#7a5c48")); d.rectangle([15, 1, 20, 3], fill=rgba("#2f6b5e"))
    save(im, "log")
log()

def arrows():
    im = Image.new("RGBA", (14, 14), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for x, t in ((3, 1), (8, -1)):
        d.line([x + t * 2, 2, x, 13], fill=rgba("#a07c5c"))
        d.line([x + t * 2 - 2, 1, x + t * 2, 4], fill=rgba("#f4f0e8")); d.line([x + t * 2 + 2, 1, x + t * 2, 4], fill=rgba("#f4f0e8"))
    save(im, "arrows")
arrows()

def spool():
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 3, 9, 9], fill=rgba("#a8433f"), outline=rgba("#14111f"))
    d.rectangle([1, 1, 10, 3], fill=rgba("#a07c5c"), outline=rgba("#14111f")); d.rectangle([1, 9, 10, 11], fill=rgba("#a07c5c"), outline=rgba("#14111f"))
    d.line([9, 6, 11, 11], fill=rgba("#f08a86"))
    save(im, "spool")
spool()

# ================= bölüm 2 =================
def bellows(d, freed, body, edge):
    d.polygon([(36, 16), (60, 34), (58, 70), (14, 70), (12, 34)], fill=body, outline=edge)
    d.ellipse([22, 6, 50, 36], fill=body, outline=edge); face(d, freed, 36, 23, "#ffb04a")
    d.polygon([(26, 32), (46, 32), (42, 52), (36, 46), (30, 52)], fill=rgba("#c8702f") if not freed else GOLD)
    d.polygon([(4, 44), (22, 36), (22, 56)], fill=rgba("#7a5c48"), outline=edge); d.line([22, 40, 28, 46], fill=edge, width=3)
    for y in (41, 46, 51):
        d.line([10, y, 20, y - 2], fill=rgba("#3a2c25"))
    d.rectangle([24, 58, 48, 70], fill=rgba("#4a4458"), outline=K)
    d.polygon([(30, 58), (36, 50), (42, 58)], fill=rgba("#e0702f"))
enemy("bellows", bellows)

def canary(d, freed, body, edge):
    d.arc([10, 4, 62, 56], 180, 360, fill=rgba("#d9902b"), width=2)
    for x in (10, 20, 30, 42, 52, 61):
        d.line([x, 30 if x in (10, 61) else 12 if x in (20, 52) else 6, x, 62], fill=rgba("#d9902b"))
    d.rectangle([8, 62, 64, 66], fill=rgba("#d9902b"), outline=K)
    y = rgba("#ffe27a") if freed else body
    d.ellipse([22, 26, 52, 56], fill=y, outline=edge); d.ellipse([26, 12, 48, 34], fill=y, outline=edge)
    d.polygon([(47, 22), (57, 25), (47, 28)], fill=rgba("#e0702f"), outline=K)
    if freed:
        d.arc([38, 18, 44, 24], 200, 340, fill=K)
        d.polygon([(26, 36), (6, 22), (22, 48)], fill=y, outline=edge)
    else:
        d.rectangle([39, 20, 42, 23], fill=W)
        d.arc([26, 32, 46, 50], 30, 150, fill=edge)
    d.line([32, 56, 30, 62], fill=edge, width=2); d.line([42, 56, 44, 62], fill=edge, width=2)
enemy("canary", canary)

def ghorin(d, freed, body, edge):
    d.polygon([(36, 20), (64, 38), (62, 70), (10, 70), (8, 38)], fill=body, outline=edge)
    d.ellipse([20, 10, 52, 42], fill=body, outline=edge); face(d, freed, 36, 27, "#8fd6ff")
    d.pieslice([17, 4, 55, 36], 180, 360, fill=rgba("#7d7890"), outline=edge)
    d.rectangle([31, 8, 41, 15], fill=GOLD, outline=K)
    d.polygon([(22, 36), (50, 36), (56, 52), (46, 48), (42, 66), (36, 54), (30, 66), (26, 48), (16, 52)], fill=rgba("#b9b4c2") if not freed else W, outline=K)
    d.line([62, 14, 62, 68], fill=rgba("#a07c5c"), width=3)
    d.arc([46, 8, 78, 34], 200, 340, fill=rgba("#b9b4c2"), width=4)
    d.ellipse([4, 46, 18, 60], fill=rgba("#5a4636"), outline=edge)
enemy("ghorin", ghorin)

def ferryman(d, freed, body, edge):
    d.polygon([(34, 16), (48, 30), (52, 54), (18, 54), (22, 30)], fill=body, outline=edge)
    d.polygon([(34, 2), (50, 22), (44, 30), (24, 30), (18, 22)], fill=body, outline=edge); face(d, freed, 34, 21, "#cfe8ff")
    d.polygon([(2, 52), (70, 52), (58, 66), (14, 66)], fill=rgba("#5a4038"), outline=edge)
    d.line([10, 58, 62, 58], fill=rgba("#7a5c48"))
    d.line([60, 4, 48, 70], fill=rgba("#a07c5c"), width=3); d.ellipse([43, 62, 53, 71], fill=rgba("#a07c5c"), outline=K)
    for x in (0, 18, 36, 54):
        d.arc([x, 64, x + 18, 74], 180, 360, fill=rgba("#4f7ca6"), width=2)
    d.rectangle([8, 36, 15, 46], fill=GOLD if freed else rgba("#2b3a67"), outline=edge)
enemy("ferryman", ferryman)

def marrow(d, freed, body, edge):
    d.polygon([(36, 22), (52, 36), (66, 70), (52, 66), (44, 71), (36, 64), (28, 71), (20, 66), (6, 70), (20, 36)], fill=body, outline=edge)
    d.ellipse([25, 14, 47, 38], fill=rgba("#9fb58c") if not freed else rgba("#e8b794"), outline=K)
    if freed:
        d.arc([28, 22, 34, 28], 200, 340, fill=K); d.arc([38, 22, 44, 28], 200, 340, fill=K); d.arc([31, 27, 41, 34], 20, 160, fill=K)
    else:
        d.rectangle([29, 23, 33, 25], fill=GOLD); d.rectangle([39, 23, 43, 25], fill=GOLD); d.line([31, 32, 41, 30], fill=K)
    d.polygon([(8, 20), (64, 20), (46, 14), (44, 0), (30, 6), (26, 14)], fill=rgba("#3b2b52"), outline=edge)
    d.line([27, 14, 46, 14], fill=rgba("#6fcf6a"), width=2)
    d.line([62, 24, 66, 68], fill=rgba("#a07c5c"), width=2); d.ellipse([57, 14, 69, 26], fill=rgba("#6fcf6a"), outline=K)
    d.line([30, 40, 36, 48], fill=rgba("#cfe8ff")); d.line([42, 40, 36, 48], fill=rgba("#cfe8ff")); d.ellipse([33, 47, 39, 53], fill=rgba("#8fd6ff"), outline=K)
enemy("marrow", marrow)

def dwarf(name, hair, hair2, coat, coat2):
    character(name, {"h": hair, "H": hair2, "g": coat, "G": coat2}, extra=beard)
dwarf("dunna", "o", "r", "b", "B")
dwarf("dwarf1", "a", "A", "g", "G")
dwarf("dwarf2", "h", "H", "r", "R")
character("nib", {"h": "Y", "H": "o", "g": "g", "G": "G"})

# maden
for v in range(3):
    t = tile("#4a3b3a"); speckle(t, "#564543", 9, 2); speckle(t, "#3b2e2f", 10)
    if v == 2:
        speckle(t, "#8d6a4a", 3)
    save(t, "cave%d" % v)
t = tile("#241d2b"); speckle(t, "#2c2434", 9, 2); speckle(t, "#1b1520", 8); save(t, "cavewall")
t = tile("#3a3044"); d = ImageDraw.Draw(t)
d.rectangle([0, 0, 15, 3], fill=rgba("#5a4e66")); d.line([0, 4, 15, 4], fill=rgba("#15101c"))
for x, y in ((3, 6), (11, 9), (7, 12)):
    d.line([x, y, x + 2, y + 3], fill=rgba("#241d2b"))
save(t, "caveface")
t = tile("#4a3b3a"); d = ImageDraw.Draw(t)
for x in (1, 6, 11):
    d.rectangle([x, 2, x + 2, 13], fill=rgba("#5a4038"))
d.line([0, 4, 15, 4], fill=rgba("#b9b4c2")); d.line([0, 11, 15, 11], fill=rgba("#b9b4c2"))
save(t, "rail")
for f in range(2):
    t = tile("#b8421f"); d = ImageDraw.Draw(t)
    for x, y in ((2, 3), (9, 8), (5, 12)):
        x = (x + f * 3) % 11
        d.rectangle([x, y, x + 4, y + 1], fill=rgba("#ff9d2e"))
        d.point((x + 2, y - 1), fill=rgba("#ffd35a"))
    save(t, "lava%d" % f)

def crystal(name, a, b):
    def fn(d):
        d.polygon([(4, 15), (2, 8), (5, 4), (8, 15)], fill=rgba(a), outline=K)
        d.polygon([(7, 15), (8, 2), (11, 0), (13, 15)], fill=rgba(b), outline=K)
        d.line([10, 3, 10, 11], fill=W)
    small(16, 16, name, fn)
crystal("crystal_blue", "#4f7ca6", "#8fd6ff"); crystal("crystal_red", "#742c30", "#f08a86")
def rubble(d):
    for box in ([0, 8, 8, 15], [7, 6, 15, 15], [3, 1, 11, 9]):
        d.ellipse(box, fill=rgba("#6a6276"), outline=K)
    d.point((6, 3), fill=W)
small(16, 16, "rubble", rubble)
def cart(d):
    d.polygon([(2, 4), (21, 4), (18, 13), (5, 13)], fill=rgba("#7d7890"), outline=K)
    d.ellipse([4, 12, 9, 17], fill=rgba("#4a4458"), outline=K); d.ellipse([14, 12, 19, 17], fill=rgba("#4a4458"), outline=K)
    d.ellipse([6, 1, 12, 6], fill=rgba("#d9902b"), outline=K); d.ellipse([11, 1, 17, 6], fill=GOLD, outline=K)
small(24, 18, "minecart", cart)
def plate(d):
    d.rectangle([1, 2, 22, 17], fill=rgba("#a07c5c"), outline=K); d.rectangle([3, 4, 20, 15], outline=rgba("#5a4234"))
    for y in (6, 9, 12):
        d.line([6, y, 17, y], fill=rgba("#3a2c25"))
    d.rectangle([9, 18, 14, 23], fill=rgba("#5a4038"))
small(24, 24, "plate", plate)
def helmet(d):
    d.pieslice([2, 4, 13, 18], 180, 360, fill=rgba("#d9902b"), outline=K); d.line([1, 11, 14, 11], fill=rgba("#a07c5c"), width=2); d.rectangle([6, 5, 9, 8], fill=W)
small(16, 16, "helmet", helmet)

# bataklık
for v in range(3):
    t = tile("#3c4a2e"); speckle(t, "#46553a", 9, 2); speckle(t, "#2f3a26", 10)
    if v == 2:
        speckle(t, "#7a6a48", 3)
    save(t, "mud%d" % v)
for f in range(2):
    t = tile("#16302e"); d = ImageDraw.Draw(t)
    for x, y in ((3, 4), (9, 11)):
        x = (x + f * 3) % 12
        d.line([x, y, x + 3, y], fill=rgba("#2c5650"))
    d.point((13 - f * 4, 2), fill=rgba("#6fcf6a"))
    save(t, "bog%d" % f)
def reeds(d):
    for x, h in ((2, 9), (5, 13), (8, 8), (11, 12)):
        d.line([x, 15, x + 1, 15 - h], fill=rgba("#5d7a3e"))
    d.rectangle([5, 1, 6, 4], fill=rgba("#7a4a2a")); d.rectangle([11, 2, 12, 5], fill=rgba("#7a4a2a"))
small(14, 16, "reeds", reeds)
def lily(d):
    d.pieslice([0, 1, 13, 9], 30, 330, fill=rgba("#3f7a4a"), outline=rgba("#1d3a2a"))
    d.ellipse([4, 2, 8, 6], fill=rgba("#f0a8c8"))
small(14, 10, "lily", lily)
for lit in (False, True):
    def fn(d, lit=lit):
        d.rectangle([7, 9, 8, 23], fill=rgba("#3d2c2a"))
        d.rectangle([3, 1, 12, 10], fill=rgba("#8fe08a") if lit else rgba("#2a2433"), outline=K)
        if lit:
            d.rectangle([6, 4, 9, 7], fill=rgba("#e8ffd8"))
        d.line([2, 0, 13, 0], fill=rgba("#3d2c2a"))
    small(16, 24, "marshlamp_on" if lit else "marshlamp", fn)
def frog(d):
    d.ellipse([2, 6, 13, 15], fill=rgba("#6fcf6a"), outline=K)
    for x in (3, 9):
        d.ellipse([x, 3, x + 3, 7], fill=rgba("#6fcf6a"), outline=K); d.point((x + 2, 5), fill=K)
    d.line([5, 11, 10, 11], fill=rgba("#2f6b5e"))
small(16, 16, "frog", frog)
def roots(d):
    for a, b in (((0, 15), (10, 2)), ((15, 15), (4, 4)), ((3, 15), (13, 8)), ((8, 15), (6, 0))):
        d.line([a, b], fill=rgba("#4a3428"), width=3)
    for p in ((5, 5), (11, 9), (7, 2)):
        d.point(p, fill=rgba("#6fcf6a"))
small(16, 16, "roots", roots)

# kayıt taşı (2 kare)
for f in range(2):
    def fn(d, f=f):
        d.polygon([(2, 23), (4, 18), (11, 18), (13, 23)], fill=rgba("#6a6276"), outline=K)
        d.rectangle([5, 14, 10, 18], fill=rgba("#7d7890"), outline=K)
        d.polygon([(7, 1 + f), (12, 8 + f), (7, 13 + f), (2, 8 + f)], fill=rgba("#ffd35a"), outline=rgba("#d9902b"))
        d.polygon([(7, 4 + f), (9, 8 + f), (7, 10 + f), (5, 8 + f)], fill=rgba("#fffbe0"))
        d.point((13 - f * 12, 3 + f * 2), fill=W); d.point((1 + f * 12, 12), fill=rgba("#fff3b8"))
    small(16, 24, "save%d" % f, fn)

# mermiler
save(art(["...o...", "..oyo..", ".oyyyo.", ".oywyo.", "..ooo.."]), "b_ember")
save(art(["...w", "..wa", ".wwa", ".wa.", "wa..", "a..."]), "b_feather")
save(art([".aaaaaaa.", "aa..B..aa", "a...B...a", "....B....", "....B....", "....B....", "....B...."]), "b_pick")
save(art(["...AAAA...", ".AAaaaaA..", ".AaaaaaaA.", "AaaaAaaaaA", "AaaaaaaAaA", "AaAaaaaaaA", ".AaaaaaaA.", ".AAaaaaAA.", "...AAAA..."]), "b_rock")
save(art(["..c..", "..c..", ".ccc.", "cwccc", "ccccc", ".ccc."]), "b_drop")
save(art([".wwwww.", "wwwwwww", "wkkwkkw", "wkkwkkw", "wwwkwww", ".wwwww.", ".wkwkw."]), "b_skull")
save(art([".w.", ".w.", ".w.", ".w.", ".w.", "aaa", ".B.", ".B."]), "b_sword")

# ================= bölüm 3 =================
def squire(d, freed, body, edge):
    d.polygon([(36, 26), (50, 38), (50, 70), (22, 70), (22, 38)], fill=body, outline=edge)
    d.ellipse([24, 8, 48, 34], fill=body, outline=edge); face(d, freed, 36, 21, "#ffd35a")
    d.pieslice([22, 4, 50, 28], 180, 360, fill=rgba("#7d7890"), outline=edge)
    d.polygon([(2, 34), (20, 34), (20, 50), (11, 62), (2, 50)], fill=rgba("#742c30") if not freed else rgba("#d84a4a"), outline=edge)
    d.line([11, 40, 11, 54], fill=GOLD, width=2); d.line([6, 44, 16, 44], fill=GOLD, width=2)
    d.line([60, 2, 56, 70], fill=rgba("#a07c5c"), width=3); d.polygon([(60, 0), (64, 12), (56, 11)], fill=rgba("#b9b4c2"), outline=K)
enemy("squire", squire)

def chronicler(d, freed, body, edge):
    d.polygon([(36, 22), (56, 70), (16, 70)], fill=body, outline=edge)
    d.ellipse([24, 6, 48, 32], fill=body, outline=edge); face(d, freed, 36, 19, "#8fd6ff")
    for x in (28, 38):
        d.ellipse([x, 15, x + 7, 22], outline=GOLD)
    d.line([35, 18, 38, 18], fill=GOLD)
    d.polygon([(14, 46), (36, 52), (58, 46), (58, 60), (36, 66), (14, 60)], fill=rgba("#e8dcc0"), outline=K)
    d.line([36, 52, 36, 66], fill=K)
    for y in (52, 56):
        d.line([18, y, 32, y + 4], fill=rgba("#5a4038")); d.line([40, y + 4, 54, y], fill=rgba("#5a4038"))
    d.line([60, 12, 50, 44], fill=W, width=2); d.polygon([(60, 12), (68, 2), (66, 18)], fill=W, outline=K)
    for p in ((8, 20), (10, 34), (64, 36)):
        d.ellipse([p[0], p[1], p[0] + 4, p[1] + 5], fill=rgba("#2b3a67") if not freed else GOLD)
enemy("chronicler", chronicler)

def mothe(d, freed, body, edge):
    wing = rgba("#4a3a66") if not freed else rgba("#c4a8ff")
    d.polygon([(34, 30), (0, 6), (4, 40), (18, 46), (6, 66), (34, 50)], fill=wing, outline=edge)
    d.polygon([(38, 30), (71, 6), (68, 40), (54, 46), (66, 66), (38, 50)], fill=wing, outline=edge)
    for x in (13, 59):
        d.ellipse([x - 4, 22, x + 4, 30], fill=GOLD if freed else rgba("#ff8a3a"), outline=K)
    d.polygon([(36, 26), (46, 70), (26, 70)], fill=body, outline=edge)
    d.ellipse([26, 12, 46, 34], fill=body, outline=edge); face(d, freed, 36, 23, "#c4a8ff")
    d.arc([18, 0, 36, 24], 200, 320, fill=edge, width=2); d.arc([36, 0, 54, 24], 220, 340, fill=edge, width=2)
    d.rectangle([32, 48, 40, 58], fill=GOLD if freed else rgba("#2a2433"), outline=edge)
enemy("mothe", mothe)

def orsic(d, freed, body, edge):
    d.polygon([(36, 18), (58, 32), (66, 71), (6, 71), (14, 32)], fill=body, outline=edge)
    d.line([24, 34, 20, 70], fill=rgba("#742c30"), width=4); d.line([48, 34, 52, 70], fill=rgba("#742c30"), width=4)
    d.ellipse([24, 8, 48, 34], fill=body, outline=edge); face(d, freed, 36, 20, "#ff9d2e")
    d.polygon([(24, 12), (22, 0), (30, 6), (36, 0), (42, 6), (50, 0), (48, 12)], fill=GOLD, outline=K)
    d.polygon([(27, 30), (45, 30), (42, 46), (36, 40), (30, 46)], fill=rgba("#b9b4c2") if not freed else W, outline=K)
    d.ellipse([22, 44, 50, 70], fill=rgba("#ffb04a") if not freed else rgba("#fff3b8"), outline=K)
    d.ellipse([29, 50, 43, 64], fill=rgba("#fffbe0"))
    d.line([36, 44, 36, 70], fill=rgba("#a07c5c"), width=2); d.line([22, 57, 50, 57], fill=rgba("#a07c5c"), width=2)
    if not freed:
        for x, y in ((29, 52), (41, 62)):
            d.point((x, y), fill=K); d.point((x + 3, y), fill=K); d.line([x, y + 3, x + 3, y + 3], fill=K)
enemy("orsic", orsic)

def calder3(d, freed, body, edge):
    d.polygon([(36, 22), (60, 34), (64, 70), (8, 70), (12, 34)], fill=rgba("#742c30"), outline=edge)
    d.rectangle([24, 28, 48, 54], fill=body, outline=edge); d.rectangle([27, 54, 34, 70], fill=body, outline=edge); d.rectangle([38, 54, 45, 70], fill=body, outline=edge)
    d.ellipse([15, 26, 29, 40], fill=body, outline=edge); d.ellipse([43, 26, 57, 40], fill=body, outline=edge)
    d.ellipse([25, 6, 47, 32], fill=body, outline=edge)
    if freed:
        face(d, True, 36, 20)
    else:
        d.rectangle([28, 16, 44, 22], fill=K); d.point((32, 19), fill=GOLD); d.point((40, 19), fill=GOLD)
    d.polygon([(33, 0), (41, 0), (37, 9)], fill=rgba("#d84a4a"))
    d.line([62, 4, 62, 58], fill=W, width=3); d.line([56, 46, 68, 46], fill=GOLD, width=3)
    d.rectangle([3, 44, 13, 58], fill=GOLD if not freed else rgba("#4a4458"), outline=K); d.line([8, 32, 8, 44], fill=rgba("#7d7890"))
enemy("calder3", calder3)

character("ede", {"h": "a", "H": "A", "g": "a", "G": "A", "b": "a", "B": "A"})

for v in range(3):
    t = tile("#343148"); d = ImageDraw.Draw(t)
    d.line([0, 0, 15, 0], fill=rgba("#27253a")); d.line([0, 8, 15, 8], fill=rgba("#27253a"))
    d.line([4, 0, 4, 8], fill=rgba("#27253a")); d.line([11, 8, 11, 15], fill=rgba("#27253a"))
    speckle(t, "#3e3b54", 4)
    if v == 2:
        d.line([6, 3, 9, 6], fill=rgba("#1c1a2a")); d.line([9, 6, 8, 12], fill=rgba("#1c1a2a"))
    save(t, "stone%d" % v)
for v in range(3):
    t = tile("#4a1f2c"); speckle(t, "#5a2835", 8, 2); speckle(t, "#3b1824", 6); save(t, "carpet%d" % v)
t = tile("#17141f"); speckle(t, "#1f1b2a", 8, 2); save(t, "kwall")
t = tile("#514c68"); d = ImageDraw.Draw(t)
for y in (0, 5, 10):
    d.line([0, y, 15, y], fill=rgba("#2c2940"))
    for x in ((3, 11) if y != 5 else (7, 15)):
        d.line([x, y, x, y + 5], fill=rgba("#2c2940"))
d.line([0, 15, 15, 15], fill=rgba("#15101c"))
save(t, "kface")

def banner(d):
    d.line([1, 1, 14, 1], fill=rgba("#a07c5c"), width=2)
    d.polygon([(3, 2), (12, 2), (12, 22), (8, 18), (3, 22)], fill=rgba("#742c30"), outline=K)
    d.rectangle([6, 6, 9, 11], fill=GOLD); d.point((7, 4), fill=GOLD); d.line([5, 13, 10, 13], fill=GOLD)
small(16, 24, "banner", banner)
for f in range(2):
    def fn(d, f=f):
        d.polygon([(2, 9), (13, 9), (10, 14), (5, 14)], fill=rgba("#4a4458"), outline=K)
        d.line([7, 14, 7, 23], fill=rgba("#4a4458"), width=2); d.line([3, 23, 12, 23], fill=rgba("#4a4458"))
        d.polygon([(4, 9), (6, 2 + f * 2), (8, 6), (10, 1 + (1 - f) * 2), (12, 9)], fill=rgba("#ff9d2e"))
        d.polygon([(6, 9), (8, 5 + f), (10, 9)], fill=rgba("#ffd35a"))
    small(16, 24, "brazier%d" % f, fn)
def cage(d):
    d.arc([1, 1, 14, 14], 180, 360, fill=rgba("#7d7890"))
    d.rectangle([5, 10, 10, 18], fill=rgba("#2a2433"), outline=K)
    for x in (1, 5, 10, 14):
        d.line([x, 6, x, 21], fill=rgba("#7d7890"))
    d.rectangle([0, 21, 15, 23], fill=rgba("#4a4458"), outline=K)
small(16, 24, "cage", cage)
def book(d):
    d.polygon([(1, 5), (7, 7), (14, 5), (14, 13), (7, 15), (1, 13)], fill=rgba("#e8dcc0"), outline=K)
    d.line([7, 7, 7, 15], fill=K); d.line([3, 8, 5, 9], fill=rgba("#5a4038")); d.line([9, 9, 12, 8], fill=rgba("#5a4038"))
small(16, 16, "book", book)
def shard(d):
    d.polygon([(7, 7), (1, 2), (2, 10), (7, 9)], fill=rgba("#c4a8ff"), outline=K)
    d.polygon([(8, 7), (14, 2), (13, 10), (8, 9)], fill=rgba("#c4a8ff"), outline=K)
    d.line([7, 5, 7, 12], fill=W, width=2); d.point((4, 5), fill=W); d.point((11, 5), fill=W); d.point((7, 1), fill=GOLD); d.point((13, 13), fill=GOLD)
small(16, 16, "shard", shard)
def cdoor(open_):
    def fn(d):
        d.rectangle([0, 0, 47, 39], fill=rgba("#514c68"), outline=K)
        for y in range(5, 40, 7):
            d.line([0, y, 47, y], fill=rgba("#2c2940"))
        d.pieslice([8, 4, 39, 36], 180, 360, fill=rgba("#0b0912")); d.rectangle([8, 20, 39, 39], fill=rgba("#0b0912"))
        if open_:
            d.polygon([(18, 39), (22, 12), (26, 12), (30, 39)], fill=rgba("#c4a8ff")); d.line([24, 10, 24, 39], fill=W, width=2)
        else:
            for x in (13, 19, 25, 31, 36):
                d.line([x, 8, x, 39], fill=rgba("#7d7890"), width=2)
            d.line([9, 22, 38, 22], fill=rgba("#7d7890"), width=2); d.ellipse([20, 18, 27, 25], fill=GOLD, outline=K)
    small(48, 40, "cdoor_open" if open_ else "cdoor", fn)
cdoor(False); cdoor(True)

save(art(["ww..........", ".wwwwaaaaaaa", "ww.........."]), "b_lance")
save(art([".....w", "...www", ".wwaww", "wwaaw.", ".wwaw.", "...ww."]), "b_page")
save(art(["cc...cc", "cccwccc", ".ccwcc.", "..cwc..", ".cc.cc.", ".c...c."]), "b_moth")
save(art(["..o..", ".oyo.", "oywyo", ".oyo.", "..o.."]), "b_spark")
for n in ("b_page", "b_moth"):
    im = Image.open(os.path.join(OUT, n + ".png"))
    save(im.resize((im.width * 2, im.height * 2), Image.NEAREST) if n == "b_page" else im, n)

# ================= bölüm 4 =================
def herald(d, freed, body, edge):
    d.polygon([(34, 28), (52, 70), (16, 70)], fill=body, outline=edge)
    d.polygon([(28, 34), (40, 34), (44, 64), (24, 64)], fill=rgba("#742c30") if not freed else rgba("#d84a4a"), outline=edge)
    d.rectangle([32, 42, 36, 52], fill=GOLD)
    d.ellipse([22, 10, 46, 34], fill=body, outline=edge); face(d, freed, 34, 23, "#ffd35a")
    d.polygon([(20, 12), (48, 12), (40, 4), (28, 4)], fill=rgba("#2b3a67"), outline=edge)
    d.line([44, 6, 56, 0], fill=rgba("#d84a4a"), width=3)
    d.line([40, 28, 60, 24], fill=GOLD, width=3); d.polygon([(58, 24), (70, 14), (70, 34)], fill=GOLD, outline=K)
enemy("herald", herald)

def headsman(d, freed, body, edge):
    d.polygon([(36, 20), (62, 36), (58, 70), (14, 70), (10, 36)], fill=body, outline=edge)
    d.polygon([(36, 4), (52, 34), (20, 34)], fill=rgba("#5a1d24") if not freed else rgba("#e8e2f0"), outline=edge)
    if freed:
        face(d, True, 36, 24)
    else:
        d.rectangle([28, 22, 33, 25], fill=W); d.rectangle([39, 22, 44, 25], fill=W)
    d.line([60, 8, 54, 70], fill=rgba("#a07c5c"), width=4)
    d.polygon([(60, 8), (44, 2), (40, 20), (58, 24)], fill=rgba("#b9b4c2"), outline=K)
    d.line([18, 46, 54, 46], fill=rgba("#a07c5c"), width=3)
enemy("headsman", headsman)

def aldric(d, freed, body, edge):
    d.polygon([(36, 20), (62, 30), (70, 71), (2, 71), (10, 30)], fill=rgba("#742c30") if not freed else rgba("#d9902b"), outline=edge)
    d.polygon([(36, 24), (50, 70), (22, 70)], fill=body, outline=edge)
    for x in (16, 26, 46, 56):
        d.ellipse([x - 3, 30, x + 3, 36], fill=W, outline=K)
    d.ellipse([24, 10, 48, 36], fill=body, outline=edge); face(d, freed, 36, 23, "#ff5a4a")
    d.polygon([(24, 14), (22, 0), (29, 7), (36, 0), (43, 7), (50, 0), (48, 14)], fill=GOLD, outline=K)
    d.point((36, 10), fill=rgba("#d84a4a"))
    d.polygon([(26, 32), (46, 32), (42, 50), (36, 56), (30, 50)], fill=rgba("#b9b4c2"), outline=K)
    d.line([62, 20, 62, 68], fill=GOLD, width=3); d.ellipse([57, 10, 67, 20], fill=rgba("#8fd6ff"), outline=K)
enemy("aldric", aldric)

def hollow(d, freed, body, edge):
    base = rgba("#1b1430") if not freed else rgba("#fff3b8")
    for i, (x, y, r) in enumerate(((36, 40, 28), (18, 46, 17), (54, 46, 17), (26, 22, 15), (48, 20, 15), (36, 58, 14))):
        d.ellipse([x - r, y - r, x + r, y + r], fill=base)
    for x, y in ((36, 38), (18, 44), (54, 44), (26, 22), (48, 20), (30, 58), (46, 57)):
        if freed:
            d.ellipse([x - 6, y - 7, x + 6, y + 7], fill=rgba("#e8b794"), outline=GOLD)
            d.point((x - 2, y - 1), fill=K); d.point((x + 2, y - 1), fill=K); d.arc([x - 3, y, x + 3, y + 4], 20, 160, fill=K)
        else:
            d.rectangle([x - 4, y - 2, x - 2, y], fill=W); d.rectangle([x + 2, y - 2, x + 4, y], fill=W)
            d.ellipse([x - 2, y + 3, x + 2, y + 7], fill=K)
enemy("hollow", hollow)

character("lyra", {"h": "o", "H": "r", "g": "Y", "G": "o", "b": "a", "B": "A"})

def throne(d):
    d.polygon([(4, 39), (4, 8), (10, 2), (16, 0), (22, 2), (28, 8), (28, 39)], fill=rgba("#742c30"), outline=K)
    d.rectangle([2, 24, 30, 30], fill=GOLD, outline=K); d.rectangle([2, 30, 7, 39], fill=GOLD, outline=K); d.rectangle([25, 30, 30, 39], fill=GOLD, outline=K)
    d.ellipse([12, 6, 20, 14], fill=rgba("#8fd6ff"), outline=K)
small(32, 40, "throne", throne)
def window(d):
    d.pieslice([1, 0, 14, 14], 180, 360, fill=rgba("#2b3a67"), outline=GOLD); d.rectangle([1, 7, 14, 23], fill=rgba("#2b3a67"), outline=GOLD)
    d.line([7, 1, 7, 23], fill=GOLD); d.line([1, 12, 14, 12], fill=GOLD)
    d.polygon([(7, 6), (10, 12), (7, 18), (4, 12)], fill=rgba("#ffd35a"))
small(16, 24, "window", window)
def pillar(d):
    d.rectangle([3, 3, 12, 30], fill=rgba("#7d7890"), outline=K); d.rectangle([1, 0, 14, 4], fill=rgba("#b9b4c2"), outline=K)
    d.rectangle([1, 29, 14, 31], fill=rgba("#6a6276"), outline=K)
    for x in (6, 9):
        d.line([x, 5, x, 28], fill=rgba("#6a6276"))
small(16, 32, "pillar", pillar)

save(art([".aaaaa.", "akkkkka", "akkwkka", "akwwwka", "akkwkka", "akkkkka", ".aaaaa."]), "b_void")

for n in ("b_pick", "b_feather"):
    im = Image.open(os.path.join(OUT, n + ".png"))
    save(im.resize((im.width * 2, im.height * 2), Image.NEAREST), n)

print("ok", len(os.listdir(OUT)), "dosya")
