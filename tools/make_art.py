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

print("ok", len(os.listdir(OUT)), "dosya")
