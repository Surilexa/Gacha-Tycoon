"""The pieces of the outfit sets. Each function returns the meshes of one piece. A mesh named Piece__Part belongs on that part of
the body (left and right share one), the rest hang on the spot of their slot (see PLACES in OutfitModels.luau)."""
import math
import numpy as np
from kit import *
from cloth import *


def part(piece, name=None):
    return Cloth(piece + ("__" + name if name else ""))


def cat_ears(m, outer, inner, at=0.42, tall=0.52, wide=0.40, lean=16, band=None):
    """Two ears that stand on the head, hollow in front."""
    fur, soft = m.strip(outer, edge=0.2), m.strip(inner, edge=0.25)
    for s in (-1, 1):
        root = Place((s * at, 0.60, -0.02), turn(x=-6, z=-s * lean, y=-s * 14))
        side = np.array([(-0.5 * wide, 0), (-0.46 * wide, 0.30 * tall), (-0.22 * wide, 0.76 * tall), (0, tall), (0.24 * wide, 0.74 * tall), (0.46 * wide, 0.28 * tall), (0.5 * wide, 0)])
        m.solid(side, 0.16, root.on((0, 0, 0.08)), fur, bevel=0.10)
        m.solid(side * [0.68, 0.74] + [0, 0.05], 0.03, root.on((0, 0, -0.075)), soft, bevel=0.2)


# Sugar Bunny --------------------------------------------------------------------------------------------------
MINT, CREAM, CANDY, SKY, PALE = "7fe0dc", "fff3cf", "f7a3cc", "8fdcf0", "fdeef6"


def head_sugar_ears():
    m = part("Head_SugarEars")
    cat_ears(m, ["f59ccc", "ffc9e2", "fff0f8"], ["43c9d6", "9ff0ee"], tall=0.58, wide=0.42, lean=12)
    star = m.strip(["ffd85a", "fff6b8"])
    points = [(math.cos(k * math.pi / 4 + math.pi / 2) * (0.17 if k % 2 == 0 else 0.06), math.sin(k * math.pi / 4 + math.pi / 2) * (0.17 if k % 2 == 0 else 0.06)) for k in range(8)]
    m.solid(points, 0.05, Place((-0.34, 0.30, -0.72), turn(y=22, x=12, z=12)), star, bevel=0.35, domed=0.03)
    m.solid(np.array(points) * 0.55, 0.04, Place((-0.50, 0.17, -0.64), turn(y=34, x=8)), star, bevel=0.35, domed=0.02)
    return [m]


def outfit_sugar_puff():
    fade = ["9be4ec", "c9f0d8", "fff2c6", "ffd9c8", "f9b0d4", "f394c6"]
    m = part("Outfit_SugarPuff", "UpperTorso")
    shell = body(wide=1.10, deep=0.66, hem=-0.02, bottom=-1.22)
    p = shell.paint(fade)
    p.wrinkles(0.055, 0.45, 0.12, 4, lambda y, s: np.clip((0.35 - y) * 1.1, 0.25, 1)).grain(0.03)
    p.band(-1.02, -1.3, "f7a9d0").rib(-1.03, -1.25)
    p.groove([(-9, -1.02), (9, -1.02)], 0.03, 0.03)
    for s in (-1, 1):  # the slits of the pocket
        p.groove([(s * 0.36, -0.30), (s * 0.66, -0.74)], 0.09, 0.05)
        p.line([(s * 0.36, -0.30), (s * 0.66, -0.74)], 0.07, "eafcff").line([(s * 0.36, -0.30), (s * 0.66, -0.74)], 0.02, "7ccfe0")
    p.groove([(-0.42, -0.28), (0.42, -0.28)], 0.02, 0.02)
    p.stitches([(-0.36, -0.24), (0.36, -0.24)], "ffffff")
    m.shell(shell, p, cap_top="fff2c6", cap_bottom="e58fbd")
    hood(m, ["ffc4de", "ffd3dc", "ffe6cf"], 2, 0.34)
    cord, tip, bead = m.flat("eafcff"), m.strip(["58c3d8", "9fe9f2"]), m.strip(["f2c440", "ffe89a"])
    for s in (-1, 1):
        m.cord([shell.point(s * 0.13, 0.64, 0.05), shell.point(s * 0.17, 0.42, 0.06), shell.point(s * 0.19, 0.16, 0.05)], 0.028, cord)
        m.egg((0.09, 0.09, 0.09), shell.spot(s * 0.13, 0.62, 0.08), bead, n=5)
        m.tube([shell.point(s * 0.19, 0.18, 0.05), shell.point(s * 0.19, 0.02, 0.05)], 0.045, tip, n=2)
    a = part("Outfit_SugarPuff", "UpperArm")
    shell = upper_arm(0.56, 0.12)
    p = shell.paint(["a9e6ea", "d8f1d4", "fff0c8", "ffe2c4"]).wrinkles(0.05, 0.3, 0.10, 5).grain(0.03)
    a.shell(shell, p, cap_bottom="ffdcb8")
    b = part("Outfit_SugarPuff", "LowerArm")
    shell = lower_arm(0.56, 0.16, 0.47)
    p = shell.paint(["ffe4c2", "ffd3cc", "f9b4d3"]).wrinkles(0.06, 0.22, 0.10, 6).grain(0.03)
    p.band(-0.35, -0.7, "fbfdff").rib(-0.35, -0.7, 0.09, 0.025)
    b.shell(shell, p, cap_top="ffe4c2", cap_bottom="e8eef4")
    return [m, a, b]


def legs_sugar_pleats():
    m = part("Legs_SugarPleats", "LowerTorso")
    def trim(p, shell, hem):
        p.band(hem + 0.17, hem + 0.12, "ffffff").band(hem + 0.07, hem - 0.1, "ffd9ec")
    skirt(m, ["f48fc0", "f7a6cd", "f28dbf"], 24, 0.10, paint=trim, waist="e97fb4")
    leg = part("Legs_SugarPleats", "UpperLeg")
    shorts(leg, "d76fa4")
    return [m, leg]


def sneaker(m, upper, sole_paint, low=0.06, high=0.50, tall=0.24, long=0.76, wide=0.53, lace="ffffff", eyelet=None, tops=None, ankle=0.50, tongue=None, inside="f2e6ee"):
    """A shoe with a thick sole. upper(p, shell) and sole_paint(p, shell) paint it."""
    base = sole(-0.16, tall, long, wide)
    p = base.paint("ffffff", density=90)
    sole_paint(p, base)
    m.shell(base, p, cap_top="ffffff", cap_bottom="d8d2da")
    top = shoe(low, high, long - 0.03, wide - 0.02, ankle=ankle)
    p = top.paint("ffffff", density=120)
    upper(p, top)
    m.shell(top, p, cap_top=inside)
    band = m.flat(lace)
    tops = tops or [0.14, 0.22, 0.30, 0.38]
    laces(m, top, band, tops, 0.15, eyelet=m.flat(eyelet) if eyelet else None)
    if tongue:
        m.slab(top.spot(0, high - 0.02, 0.02, x=-8), 0.30, 0.24, 0.07, m.flat(tongue), 0.4)
    m.bow(top.spot(0, tops[-1] + 0.02, 0.06), 0.34, lace, lace)
    return top


def feet_sugar_stripes():
    leg = part("Feet_SugarStripes", "LowerLeg")
    shell = sock(0.66)
    p = shell.paint("fbfdff").grain(0.03)
    for k in range(6):
        y = 0.46 - k * 0.20
        p.band(y, y - 0.10, "55d3d2")
    p.band(0.70, 0.50, "ffffff").rib(0.70, 0.50, 0.07, 0.025)
    leg.shell(shell, p, cap_top="ffffff")
    m = part("Feet_SugarStripes", "Foot")
    def upper(p, t):
        p.poly([(-9, 0.6), (9, 0.6), (9, 0), (-9, 0)], "f7a8d0")
        p.poly([(-0.62, -0.1), (0.62, -0.1), (0.40, 0.19), (-0.40, 0.19)], "fbe9f5")  # the toe
        for s in (-1, 1):
            p.poly([(s * 0.42, 0.5), (s * 0.78, 0.36), (s * 0.98, 0.0), (s * 0.60, 0.0)], "86e4e2")
            p.poly([(s * 1.15, 0.42), (s * 1.62, 0.42), (s * 1.62, 0.16), (s * 1.30, 0.10)], "d9b8ee")
            p.groove([(s * 0.42, 0.5), (s * 0.60, 0.0)], 0.03, 0.02).groove([(s * 0.78, 0.36), (s * 0.98, 0.0)], 0.03, 0.02)
            p.stitches([(s * 0.70, 0.40), (s * 0.90, 0.02)], "ffffff")
        p.area(-0.17, 0.17, 0.6, 0.12, "fdf4fa")
        p.band(0.60, 0.45, "ec8dbf")
    def under(p, t):
        p.band(-0.02, -0.06, "f7a8d0")
        for k in range(30):
            p.area(-2.4 + k * 0.17, -2.4 + k * 0.17 + 0.05, -0.08, -0.16, "e3d3e8")
    sneaker(m, upper, under, eyelet="55d3d2", tongue="86e4e2")
    return [leg, m]


def straps(m, color, wide=0.17, x=0.62, front=-1.22, top=0.80):
    """Of a backpack: over the shoulders and back under the arms. Measured from the middle of the back."""
    band = m.strip([color, color], edge=0.2)
    for s in (-1, 1):
        path = curve([(s * x, 0.50, 0.24), (s * x, top + 0.05, 0.06), (s * x, top + 0.10, -0.45), (s * x, top - 0.12, front + 0.18), (s * (x + 0.02), 0.25, front), (s * (x + 0.12), -0.35, front + 0.02), (s * (x + 0.50), -0.62, front + 0.45), (s * (x + 0.52), -0.66, -0.35), (s * (x + 0.10), -0.60, 0.24)], 34)
        outs = path - np.array([s * x * 0.7, 0.0, -0.5])
        m.sheet(path, outs, wide, band, 0.06)


def pack(wide=0.85, tall=1.35, deep=0.42, y=0.0, z=0.46, boxy=3.6, levels=16, cols=40):
    """The bag of a backpack. Its front looks away from the wearer."""
    h = tall / 2
    return Shell([(h, wide * 0.55, deep * 0.45, 0, 0, 2.6), (h - 0.06, wide * 0.80, deep * 0.75, 0, 0, 3), (h - 0.22, wide * 0.97, deep * 0.96, 0, 0, boxy), (0, wide, deep, 0, 0, boxy), (-h + 0.24, wide, deep, 0, 0, boxy), (-h + 0.06, wide * 0.86, deep * 0.84, 0, 0, 3), (-h, wide * 0.6, deep * 0.55, 0, 0, 2.6)],
        levels, cols, Place((0, y, z), turn(y=180)))


def back_bunny_pack():
    m = part("Back_BunnyPack")
    straps(m, "eaf6ff")
    shell = pack(0.92, 1.40, 0.46, -0.02, 0.50)
    p = shell.paint(["f9b9da", "f3a0cc"]).wrinkles(0.03, 0.4, 0.15, 7).grain(0.03)
    p.groove([(-9, -0.02), (9, -0.02)], 0.03, 0.02).stitches([(-1.4, -0.06), (1.4, -0.06)], "ffe6f3")
    m.shell(shell, p, cap_top="f9b9da", cap_bottom="e58fbd")
    flap = m.strip(["fbc6e0", "f7acd3"], edge=0.10)
    m.slab(shell.spot(0, 0.28, 0.0), 1.36, 0.66, 0.10, flap, 0.35, domed=0.02)
    pocket = m.strip(["f191c3", "f7b0d6"], edge=0.1)
    m.slab(shell.spot(0, -0.36, 0.0), 1.10, 0.46, 0.14, pocket, 0.3, domed=0.02)
    white, mint, gold, pink = m.strip(["ece4ee", "ffffff"]), m.strip(["5fcfd6", "b2f1ee"]), m.strip(["e0a93a", "ffe69a"]), m.flat("ff8fb8")
    m.slab(shell.spot(0, 0.02, 0.10), 0.18, 0.22, 0.05, mint)
    m.button(shell.spot(0, -0.02, 0.15), 0.09, gold)
    for s in (-1, 1):
        m.slab(shell.spot(s * 0.36, 0.62, 0.02), 0.12, 0.10, 0.05, white)
    # The rabbit at its side.
    r = Place((-1.02, 0.18, 0.40), turn(y=150, z=-6))
    m.egg((0.40, 0.42, 0.34), r.on((0, -0.30, 0)), white, n=9)
    m.egg((0.38, 0.34, 0.33), r, white, n=9)
    for s in (-1, 1):
        ear = r.on((s * 0.09, 0.14, 0), z=-s * 9)
        m.egg((0.11, 0.40, 0.08), ear.on((0, 0.17, 0)), white, n=8)
        m.egg((0.06, 0.28, 0.03), ear.on((0, 0.17, -0.04)), pink, n=6)
        m.egg((0.04, 0.055, 0.03), r.on((s * 0.075, 0.01, -0.16)), m.flat("3a2a3c"), n=4)
        m.egg((0.06, 0.03, 0.02), r.on((s * 0.12, -0.045, -0.15)), pink, n=4)
        m.egg((0.12, 0.17, 0.12), r.on((s * 0.17, -0.27, -0.09)), white, n=6)
        m.egg((0.14, 0.12, 0.18), r.on((s * 0.12, -0.47, -0.10)), white, n=6)
    m.egg((0.035, 0.025, 0.02), r.on((0, -0.03, -0.168)), pink, n=4)
    m.bow(r.on((0, -0.155, -0.17)), 0.26, "7fe0dc", "46bcc8")
    # Long ribbons.
    ribbon = m.strip(["dff6fb", "a5e6ee", "f3fcff", "8fdcf0"], edge=0.15)
    for s in (-1, 1):
        m.ribbon([(s * 0.70, -0.60, 0.55), (s * 1.10, -0.95, 0.72), (s * 1.72, -0.70, 0.45), (s * 1.98, 0.02, 0.20), (s * 1.86, 0.62, 0.40), (s * 1.50, 0.72, 0.68)], 0.17, ribbon, face=(s * 0.4, 0.5, 1), roll=60, n=26)
        m.ribbon([(s * 0.62, -0.62, 0.60), (s * 0.80, -1.05, 0.80), (s * 1.10, -1.45, 0.72), (s * 1.06, -1.95, 0.95)], 0.24, ribbon, face=(0, 0, 1), roll=50, n=18)
        m.ribbon([(s * 0.50, -0.64, 0.62), (s * 0.42, -1.10, 0.85), (s * 0.62, -1.50, 0.80), (s * 0.48, -1.80, 0.98)], 0.20, ribbon, face=(0, 0, 1), roll=-50, n=18)
        m.bow(Place((s * 0.62, -0.60, 0.72), turn(y=180)), 0.5, "a5e6ee", "5fcfd6")
    return [m]


def hand_sugar_satchel():
    m = part("Hand_SugarSatchel")
    pink, dark, gold, white = m.strip(["ee8fc0", "f9b9da"], edge=0.1), m.strip(["e070aa", "f191c3"], edge=0.12), m.strip(["d59a2e", "ffe69a"]), m.flat("fff4fa")
    shell = Shell([(0.36, 0.32, 0.18, 0, 0, 4), (0.32, 0.39, 0.23, 0, 0, 5), (-0.30, 0.40, 0.25, 0, 0, 5), (-0.36, 0.36, 0.21, 0, 0, 4)], 9, 32, Place((0, -0.46, 0.18)))
    p = shell.paint(["f7b0d6", "f29ac9"]).grain(0.03)
    p.stitches([(-9, -0.27), (9, -0.27)], "ffe6f3")
    m.shell(shell, p, cap_top="f9b9da", cap_bottom="e070aa")
    m.slab(shell.spot(0, 0.14, 0.0), 0.74, 0.40, 0.06, pink, 0.3)
    m.slab(shell.spot(0, -0.19, 0.0), 0.46, 0.22, 0.07, dark, 0.3)
    m.slab(shell.spot(0, 0.0, 0.06), 0.11, 0.20, 0.03, dark, 0.3)
    m.button(shell.spot(0, -0.04, 0.09), 0.10, gold)
    m.tube([(-0.26, -0.12, 0.18), (-0.24, 0.10, 0.22), (0, 0.20, 0.26), (0.24, 0.10, 0.22), (0.26, -0.12, 0.18)], 0.035, dark, n=14)
    m.bow(shell.spot(-0.30, 0.22, 0.08), 0.24, "7fe0dc", "46bcc8")
    return [m]


# Paw Print ----------------------------------------------------------------------------------------------------
INK, SNOW, BLUSH = "24222a", "fbf9f8", "f3a3a8"


def cat_face(m, place, size, fur, line, blush, ears=True):
    """A small flat cat head with closed, happy eyes. Our own drawing."""
    m.egg((size, size * 0.80, size * 0.34), place, fur, n=9, power=0.85)
    for s in (-1, 1):
        if ears:
            ear = place.on((s * size * 0.30, size * 0.30, 0), z=-s * 20)
            m.solid(np.array([(-0.16, 0), (-0.10, 0.18), (0, 0.27), (0.10, 0.18), (0.16, 0)]) * size, size * 0.18, ear.on((0, 0, size * 0.09)), fur, bevel=0.2)
            m.solid(np.array([(-0.09, 0.02), (0, 0.18), (0.09, 0.02)]) * size, 0.02 * size, ear.on((0, 0, -size * 0.085)), blush, bevel=0.2)
        eye = [(s * size * 0.12, -0.01 * size, -size * 0.170), (s * size * 0.20, 0.05 * size, -size * 0.162), (s * size * 0.28, -0.01 * size, -size * 0.148)]
        m.tube(place.points(eye), 0.018 * size, line, n=5, ring=5)
        m.egg((0.13 * size, 0.07 * size, 0.03 * size), place.on((s * size * 0.29, -0.12 * size, -size * 0.138), y=-s * 24), blush, n=5)
        mouth = [(0, -0.10 * size, -size * 0.176), (s * 0.05 * size, -0.15 * size, -size * 0.172), (s * 0.11 * size, -0.11 * size, -size * 0.170)]
        m.tube(place.points(mouth), 0.014 * size, line, n=4, ring=5)
    m.egg((0.06 * size, 0.04 * size, 0.03 * size), place.on((0, -0.075 * size, -size * 0.175)), blush, n=4)


def head_paw_clip():
    m = part("Head_PawClip")
    fur, line, blush = m.strip(["ece6e6", "ffffff"]), m.flat("3a2f33"), m.flat("f7a8b0")
    cat_face(m, Place((-0.42, 0.50, -0.70), turn(y=30, x=26, z=10)), 0.40, fur, line, blush)
    clip = m.strip(["ff9fb4", "ffc7d2"])
    m.slab(Place((-0.66, 0.24, -0.58), turn(y=48, x=8, z=-34)), 0.30, 0.07, 0.04, clip, 0.45)
    m.slab(Place((-0.70, 0.10, -0.52), turn(y=54, x=4, z=-34)), 0.24, 0.06, 0.04, fur, 0.45)
    return [m]


def outfit_paw_hoodie():
    m = part("Outfit_PawHoodie", "UpperTorso")
    shell = body(wide=1.11, deep=0.67, hem=-0.02, bottom=-1.24)
    p = shell.paint(["fffdfb", "f6f1f0"])
    p.wrinkles(0.055, 0.45, 0.12, 14, lambda y, s: np.clip((0.2 - y) * 1.1, 0.2, 1)).grain(0.025)
    p.band(-1.02, -1.3, "f1ebea").rib(-1.03, -1.27).groove([(-9, -1.02), (9, -1.02)], 0.03, 0.03)
    # A cat that looks out from the front.
    line = "3b2c30"
    p.poly([(0.05, 0.26), (0.11, 0.55), (0.30, 0.36)], line).poly([(0.10, 0.31), (0.13, 0.47), (0.24, 0.36)], "f4a0aa")
    p.poly([(-0.66, 0.24), (-0.56, 0.54), (-0.36, 0.38)], line).poly([(-0.61, 0.29), (-0.54, 0.45), (-0.43, 0.37)], "f4a0aa")
    p.line([(0.30, 0.36), (0.40, 0.22), (0.41, 0.02), (0.28, -0.14), (-0.10, -0.20), (-0.50, -0.14), (-0.68, 0.02), (-0.68, 0.18), (-0.62, 0.30)], 0.03, line, True)
    p.line([(0.05, 0.38), (-0.14, 0.41), (-0.36, 0.38)], 0.03, line, True)
    for c in (0.12, -0.38):
        p.line([(c - 0.10, 0.06), (c, 0.15), (c + 0.10, 0.06)], 0.035, line, True)
    p.dot(0.27, -0.02, 0.075, "f9bfc5", 0.6).dot(-0.54, -0.02, 0.075, "f9bfc5", 0.6)
    p.dot(-0.13, 0.03, 0.035, "f08c98", 0.7)
    p.line([(-0.13, 0.01), (-0.18, -0.05), (-0.24, -0.02)], 0.022, line, True).line([(-0.13, 0.01), (-0.08, -0.05), (-0.02, -0.02)], 0.022, line, True)
    for s, c in ((1, 0.41), (-1, -0.68)):
        for k in (0, 1):
            p.line([(c, 0.06 - k * 0.08), (c + s * 0.15, 0.09 - k * 0.12)], 0.018, line)
    for s, y, size, turned in ((-0.46, -0.52, 0.30, 14), (0.34, -0.70, 0.32, -16), (1.5, -0.10, 0.26, 20), (2.2, -0.55, 0.30, -10), (-1.7, -0.35, 0.28, 8), (-2.5, 0.1, 0.26, -18), (2.7, 0.25, 0.24, 6)):
        p.stamp("paw", s, y, size, line, turned)
    m.shell(shell, p, cap_top="f6f1f0", cap_bottom="ded6d6")
    hood(m, ["ffffff", "f8f3f2", "efe8e7"], 12, 0.34)
    cord = m.flat("f4eeee")
    tip = m.flat("3b2c30")
    for s in (-1, 1):
        m.cord([shell.point(s * 0.13, 0.66, 0.05), shell.point(s * 0.20, 0.48, 0.07), shell.point(s * 0.22, 0.30, 0.05)], 0.028, cord)
        m.tube([shell.point(s * 0.22, 0.31, 0.05), shell.point(s * 0.225, 0.22, 0.05)], 0.036, tip, n=2)
    a = part("Outfit_PawHoodie", "UpperArm")
    shell = upper_arm(0.56, 0.12)
    p = shell.paint(["fffdfb", "faf6f5"]).wrinkles(0.05, 0.3, 0.10, 15).grain(0.025)
    for s in (1, -1):
        p.stamp("paw", s * shell.around / 4, 0.02, 0.34, line, 12 * s).stamp("paw", s * (shell.around / 4 + 0.36), -0.36, 0.24, line, -18)
    a.shell(shell, p, cap_bottom="efe8e7")
    b = part("Outfit_PawHoodie", "LowerArm")
    shell = lower_arm(0.56, 0.17, 0.48)
    p = shell.paint(["faf6f5", "f4eeed"]).wrinkles(0.06, 0.22, 0.10, 16).grain(0.025)
    for s in (1, -1):
        p.stamp("paw", s * shell.around / 4, 0.12, 0.28, line, -14)
    p.band(-0.35, -0.7, "ece5e4").rib(-0.35, -0.7, 0.09, 0.025)
    b.shell(shell, p, cap_top="faf6f5", cap_bottom="ded6d6")
    return [m, a, b]


def legs_ink_pleats():
    m = part("Legs_InkPleats", "LowerTorso")
    skirt(m, ["34313b", "2a2731", "24212a"], 26, 0.10, waist="2a2730", inside="16141b")
    leg = part("Legs_InkPleats", "UpperLeg")
    shorts(leg, "211f27")
    return [m, leg]


def slouch(name, top=0.12, wide=0.60, step=0.17, color="fdfbfa", rib=True):
    leg = part(name, "LowerLeg")
    shell = Shell([(top + 0.04, 0.55, 0.55, 0, 0, 4.6), (top - 0.10, 0.58, 0.58, 0, 0, 4), ((top - 0.62) / 2, wide + 0.02, wide + 0.02, 0, 0, 3.6), (-0.50, wide, wide, 0, 0, 3.4), (-0.64, 0.46, 0.46, 0, 0, 3.2)], 24, 28)
    p = shell.paint(color)
    if rib:
        p.rib(top + 0.1, -0.7, 0.10, 0.02)
    p.rings(top - 0.10, -0.58, step, 0.10).grain(0.02)
    leg.shell(shell, p, cap_top=color)
    return leg


def feet_paw_runners():
    leg = slouch("Feet_PawRunners", 0.10, 0.60)
    m = part("Feet_PawRunners", "Foot")
    def upper(p, t):
        p.band(0.7, -0.2, "fbf9f8")
        for s in (-1, 1):
            p.poly([(s * 0.36, 0.50), (s * 0.48, 0.50), (s * 0.86, 0.02), (s * 0.72, 0.02)], INK)
            p.poly([(s * 0.95, 0.42), (s * 1.06, 0.42), (s * 1.34, 0.02), (s * 1.22, 0.02)], INK)
            p.poly([(s * 0.55, 0.33), (s * 1.10, 0.33), (s * 1.16, 0.25), (s * 0.61, 0.25)], INK)
            p.groove([(s * 0.20, 0.5), (s * 0.44, 0.0)], 0.025, 0.02)
        p.poly([(-0.42, 0.17), (0.42, 0.17), (0.52, 0.10), (-0.52, 0.10)], INK)
        p.area(-0.16, 0.16, 0.6, 0.18, "f0ecec")
    def under(p, t):
        for s in (-1, 1):
            for k in range(6):
                c = s * (0.35 + k * 0.36)
                p.poly([(c, -0.05), (c + 0.18, -0.05), (c + 0.12, -0.2), (c + 0.05, -0.2)], INK)
        p.groove([(-9, 0.02), (9, 0.02)], 0.03, 0.03)
    sneaker(m, upper, under, tall=0.28, long=0.79, eyelet=INK, tongue="f4f1f1", low=0.10)
    m.slab(Place((0, 0.42, -0.57), turn(x=-18)), 0.20, 0.13, 0.05, m.flat(INK), 0.3)
    return [leg, m]


def back_cat_bag():
    m = part("Back_CatBag")
    black = m.strip(["211f27", "35323c", "211f27"], edge=0.2)
    # The strap: from the left hip over the chest and the right shoulder, and down again behind.
    path = curve([(-1.10, -1.02, -1.42), (-0.62, -0.46, -1.28), (0.0, 0.20, -1.28), (0.52, 0.66, -1.10), (0.72, 0.92, -0.62), (0.66, 0.90, -0.05), (0.30, 0.50, 0.28), (-0.45, -0.20, 0.30), (-1.12, -0.80, 0.10), (-1.30, -0.98, -0.60), (-1.12, -1.05, -1.36)], 50)
    m.sheet(path, path - np.array([0, 0, -0.5]), 0.17, black, 0.06)
    shell = Shell([(0.40, 0.30, 0.14, 0, 0, 2.6), (0.34, 0.46, 0.22, 0, 0, 3), (0.10, 0.54, 0.28, 0, 0, 3.4), (-0.22, 0.54, 0.29, 0, 0, 3.4), (-0.38, 0.44, 0.22, 0, 0, 3), (-0.44, 0.28, 0.14, 0, 0, 2.6)], 14, 34, Place((-0.72, -1.40, -1.62), turn(y=16, x=-10, z=-4)))
    p = shell.paint(["3a3742", "26242c"]).grain(0.05)
    p.groove([(-9, 0.20), (9, 0.20)], 0.03, 0.02)
    white = "f4f0f2"
    for s in (-1, 1):
        p.line([(s * 0.10, -0.02), (s * 0.18, 0.05), (s * 0.27, -0.02)], 0.035, white, True)
        p.dot(s * 0.32, -0.12, 0.055, "f2a0ac", 0.6)
        for k in (0, 1):
            p.line([(s * 0.36, -0.03 - k * 0.07), (s * 0.48, -0.01 - k * 0.10)], 0.016, white)
        p.line([(0, -0.09), (s * 0.045, -0.14), (s * 0.095, -0.10)], 0.022, white, True)
    p.dot(0, -0.075, 0.03, "f2a0ac", 0.7)
    m.shell(shell, p, cap_top="26242c", cap_bottom="1c1a21")
    fur, pink = m.strip(["26242c", "46424f"]), m.flat("f2a0ac")
    for s in (-1, 1):
        ear = shell.place.on((s * 0.28, 0.33, -0.02), z=-s * 14)
        m.solid(np.array([(-0.15, 0), (-0.09, 0.17), (0, 0.25), (0.09, 0.17), (0.15, 0)]), 0.12, ear.on((0, 0, 0.06)), fur, bevel=0.15)
        m.solid(np.array([(-0.08, 0.02), (0, 0.16), (0.08, 0.02)]), 0.02, ear.on((0, 0, -0.06)), pink, bevel=0.2)
    m.slab(shell.spot(0, 0.30, -0.02), 0.20, 0.22, 0.07, black, 0.35)
    # A bear on a ring.
    gold, cream, line, blush = m.strip(["c98f3c", "ffe2a0"]), m.strip(["e6dcd8", "ffffff"]), m.flat("3a2f33"), m.flat("f4b0b6")
    ring = shell.place.on((0.40, 0.12, -0.32))
    a = np.linspace(0, TAU, 17)
    m.tube(ring.points(np.column_stack([np.cos(a) * 0.075, np.sin(a) * 0.075, a * 0])), 0.018, gold, n=20, ring=5)
    m.tube(ring.points([(0, -0.07, 0), (0.01, -0.14, -0.01), (0, -0.20, 0)]), 0.02, gold, n=5, ring=5)
    bear = ring.on((0, -0.36, -0.02))
    m.egg((0.30, 0.27, 0.24), bear, cream, n=8)
    m.egg((0.26, 0.27, 0.20), bear.on((0, -0.23, 0)), cream, n=8)
    for s in (-1, 1):
        m.egg((0.11, 0.11, 0.08), bear.on((s * 0.11, 0.12, 0)), cream, n=6)
        m.egg((0.06, 0.06, 0.03), bear.on((s * 0.11, 0.12, -0.035)), blush, n=5)
        m.egg((0.03, 0.04, 0.02), bear.on((s * 0.06, 0.01, -0.115)), line, n=4)
        m.egg((0.09, 0.14, 0.09), bear.on((s * 0.12, -0.21, -0.05)), cream, n=6)
        m.egg((0.10, 0.10, 0.13), bear.on((s * 0.08, -0.35, -0.05)), cream, n=6)
    m.egg((0.035, 0.025, 0.02), bear.on((0, -0.035, -0.12)), line, n=4)
    m.bow(bear.on((0, -0.12, -0.11)), 0.20, "f49aa8", "d86f82")
    return [m]


# Violet Blossom -----------------------------------------------------------------------------------------------
NIGHT, VIOLET, ORCHID, CRIMSON, GILT = "2c1440", "6a2f9e", "c98af0", "b5173f", "e3b45c"


def scatter(p, count, colors, size=(0.12, 0.26), seed=0, top=9, bottom=-9, left=None, right=None):
    """Blossoms strewn over the cloth, with a light heart."""
    rng = np.random.default_rng(seed)
    a = p.shell.around / 2
    high, low = min(top, p.y.max()), max(bottom, p.y.min())
    for k in range(count):
        s, y = rng.uniform(-a if left is None else left, a if right is None else right), rng.uniform(low, high)
        r = rng.uniform(*size)
        p.stamp("blossom", s, y, r, colors[k % len(colors)], rng.uniform(0, 72)).dot(s, y, r * 0.11, "fff0d0")
    return p


def head_blossom_pin():
    m = part("Head_BlossomPin")
    petals, light = m.strip(["7b3fb8", "c48af0", "ead0ff"]), m.strip(["d86aa8", "ffb3d9", "fff0fa"])
    gold, red, pearl = m.strip(["b98334", "ffe3a0"]), m.strip(["8f1132", "d42a55"]), m.strip(["c79af0", "ffffff"])
    pin = Place((-0.66, 0.36, -0.52), turn(y=38, x=8, z=6))
    m.flower(pin, 0.50, petals, gold)
    m.flower(pin.on((0.20, -0.26, -0.02), z=20), 0.34, light, gold)
    m.flower(pin.on((-0.22, -0.20, 0.03), z=40), 0.32, petals, gold)
    m.flower(pin.on((0.14, 0.28, 0.02), z=10), 0.30, light, gold)
    m.flower(pin.on((-0.22, 0.20, 0.05), z=30), 0.24, petals, gold)
    leaf = np.array([(0, 0), (0.05, 0.08), (0.055, 0.18), (0, 0.32), (-0.055, 0.18), (-0.05, 0.08)])
    for k, (x, y, z) in enumerate(((0.30, 0.10, -50), (-0.34, 0.02, 70), (0.02, 0.44, 5), (0.32, -0.36, -120), (-0.30, -0.38, 130))):
        m.solid(leaf, 0.02, pin.on((x, y, 0.05), z=z), gold, bevel=0.3)
    for k in range(3):
        top = pin.on(((k - 1) * 0.13, -0.40 - abs(k - 1) * -0.06, -0.02))
        for i in range(4 - abs(k - 1)):
            m.egg((0.055,) * 3, top.on((0, -i * 0.07, 0)), pearl if i % 2 else gold, n=5)
        m.tassel(top.on((0, -0.30 + abs(k - 1) * 0.07, 0)), 0.52, gold, red)
    return [m]


def outfit_blossom():
    m = part("Outfit_Blossom", "UpperTorso")
    shell = body(wide=1.06, deep=0.62, waist=0.05, hem=0.03, bottom=-1.10)
    p = shell.paint(["ffffff", "fbf6ff", "efe0fb", "d9bff2"]).wrinkles(0.03, 0.5, 0.2, 21).grain(0.02)
    scatter(p, 26, ["d7b0f3", "e9c8fb", "c58fe9"], (0.12, 0.24), 5, 0.6, -0.2)
    # The collar crosses in front, the wearer's left over the right.
    p.poly([(-0.62, 0.9), (0.62, 0.9), (0.02, 0.02)], "fdfbff")
    for s in (1, -1):
        low = (-s * 0.24, -0.34)
        for wide, color in ((0.30, NIGHT), (0.21, CRIMSON), (0.10, "f6e8ff")):
            p.line([(s * 0.60, 0.86), (s * 0.30, 0.34), low], wide, color)
        p.stitches([(s * 0.71, 0.80), (s * 0.41, 0.28), (low[0] + s * 0.10, low[1])], GILT, 0.09, 0.02)
        p.groove([(s * 0.75, 0.82), (s * 0.45, 0.30), (low[0] + s * 0.14, low[1])], 0.03, 0.02)
    # The sash.
    p.band(-0.26, -0.86, CRIMSON).band(-0.26, -0.31, GILT).band(-0.81, -0.86, GILT).band(-0.86, -1.3, NIGHT)
    p.raise_(lambda q: q.band(-0.26, -0.86, "ffffff"), 0.035)
    for k in range(24):
        c = -shell.around / 2 + k * shell.around / 24
        p.stamp("blossom", c, -0.44, 0.13, "e2617f").stamp("blossom", c + 0.13, -0.70, 0.13, "8d0f2e")
    p.band(-0.53, -0.60, "7a0c28")
    m.shell(shell, p, cap_top="fdfbff", cap_bottom=NIGHT)
    gold, pink, violet, red = m.strip(["b98334", "ffe3a0"]), m.strip(["d86aa8", "ffd0e8"]), m.strip(["6a2f9e", "d6a6f7"]), m.strip(["8f1132", "d42a55"])
    cord = m.strip(["f0c65f", "fff0b8", "f0c65f"])
    around = [shell.point(s, -0.56 + 0.015 * math.sin(s * 9), 0.06) for s in np.linspace(-shell.around / 2, shell.around / 2, 40)]
    m.tube(around, 0.04, cord, n=60, ring=6)
    knot = shell.spot(0, -0.56, 0.08)
    m.flower(knot, 0.44, violet, gold)
    m.flower(knot.on((0.24, 0.05, 0.02), z=30), 0.26, pink, gold)
    m.flower(knot.on((-0.24, 0.05, 0.02), z=10), 0.26, pink, gold)
    for s in (-1, 1):
        m.cord(knot.points([(s * 0.10, -0.10, 0.0), (s * 0.20, -0.36, -0.04), (s * 0.16, -0.56, -0.05)]), 0.025, cord)
        m.tassel(knot.on((s * 0.16, -0.58, -0.05)), 0.55, gold, violet)
    m.bow(Place((0, -0.50, 0.70), turn(y=180)), 1.35, "c81f4a", "7a0c28", 0.85, 0.24)
    a = part("Outfit_Blossom", "UpperArm")
    shell = upper_arm(0.56, 0.08)
    p = shell.paint(["ffffff", "f8f0fe", "ecdcfa"]).wrinkles(0.035, 0.3, 0.14, 22).grain(0.02)
    scatter(p, 12, ["dcb6f5", "c58fe9"], (0.12, 0.22), 6)
    p.band(0.46, 0.41, CRIMSON).band(0.38, 0.36, GILT)
    a.shell(shell, p, cap_bottom="ecdcfa")
    b = part("Outfit_Blossom", "LowerArm")
    shell = Shell([(0.58, 0.62, 0.64, 0, 0, 3), (0.2, 0.66, 0.74, 0, 0.05, 2.8), (-0.4, 0.74, 0.96, 0, 0.14, 2.5), (-1.0, 0.80, 1.14, 0, 0.24, 2.4)], 16, 40)
    p = shell.paint(["ecdcfa", "d3aef2", "9a5bd0", "5c2790"]).wrinkles(0.05, 0.25, 0.4, 23).grain(0.02)
    scatter(p, 46, ["f3d3ff", "ffffff", "e8a3e0", "ffc3e6"], (0.13, 0.30), 7, 0.2, -0.82)
    p.band(-0.84, -1.1, CRIMSON).band(-0.84, -0.88, GILT).band(-0.97, -1.0, GILT)
    b.shell(shell, p, cap_top="ecdcfa", inside=CRIMSON)
    return [m, a, b]


def legs_blossom_pleats():
    m = part("Legs_BlossomPleats", "LowerTorso")
    def trim(p, shell, hem):
        scatter(p, 60, ["c98af0", "8d4fc4", "f0a8dc", "e6c8ff"], (0.12, 0.27), 8, -0.1, hem + 0.2)
        p.band(hem + 0.14, hem + 0.10, GILT).band(hem + 0.07, hem - 0.1, "7d1f5a")
    shell = skirt(m, ["3f1d5c", "38194f", "2d1340"], 24, 0.10, paint=trim, waist=NIGHT, inside="1a0b26")
    gold, violet = m.strip(["b98334", "ffe3a0"]), m.strip(["6a2f9e", "d6a6f7"])
    apron = m.strip(["4d2473", "3a1a58"], edge=0.1)
    for s in (-1, 1):
        path = [(s * 0.15, 0.10), (s * 0.55, -0.12), (s * 1.05, -0.10)]
        m.strap(shell, path, 0.05, gold, 0.05, 0.03)
        m.flower(shell.spot(s * 0.62, -0.18, 0.08), 0.24, violet, gold)
    leg = part("Legs_BlossomPleats", "UpperLeg")
    shorts(leg, "2a1240")
    band = Shell([(-0.24, 0.55, 0.55, 0, 0, 5), (-0.31, 0.56, 0.56, 0, 0, 5), (-0.38, 0.55, 0.55, 0, 0, 5)], 3, 24)
    p = band.paint(NIGHT, density=80).band(-0.22, -0.26, GILT).band(-0.36, -0.40, GILT)
    leg.shell(band, p, cap_top=NIGHT, cap_bottom=NIGHT)
    leg.bow(band.spot(0, -0.31, 0.03), 0.42, "c81f4a", "7a0c28", 0.26, 0.10)
    leg.flower(band.spot(0, -0.31, 0.07), 0.22, leg.strip(["d86aa8", "ffd0e8"]), leg.strip(["b98334", "ffe3a0"]))
    return [m, leg]


def feet_blossom_boots():
    leg = slouch("Feet_BlossomBoots", -0.02, 0.57, 0.20, "fdfaff", False)
    # The stocking under it goes up to the knee.
    knee = sock(0.66)
    p = knee.paint(["fdfaff", "f1e9fb"]).rib(0.7, -0.7, 0.10, 0.012).band(0.60, 0.53, "8a4fc4").band(0.50, 0.48, "d42a55")
    leg.shell(knee, p, cap_top="ffffff")
    red = leg.strip(["8f1132", "d42a55", "8f1132"], edge=0.2)
    tie = Shell([(-0.20, 0.61, 0.61, 0, 0, 3.6), (-0.32, 0.61, 0.61, 0, 0, 3.6)], 2, 28)
    leg.shell(tie, tie.paint("c81f4a", density=60).groove([(-9, -0.26), (9, -0.26)], 0.02, 0.02), cap_top="8f1132", cap_bottom="8f1132")
    for s in (-1, 1):
        leg.bow(tie.spot(s * tie.around / 4, -0.26, 0.03), 0.52, "d42a55", "8f1132", 0.42, 0.12)
    m = part("Feet_BlossomBoots", "Foot")
    base = Shell([(0.10, 0.50, 0.70, 0, -0.17, 2.7), (0.04, 0.52, 0.73, 0, -0.17, 2.7), (-0.16, 0.50, 0.70, 0, -0.16, 2.7)], 5, 40)
    p = base.paint(["5a3a24", "7a4f2e"], density=80).band(0.12, 0.06, GILT)
    for k in range(4):
        p.groove([(-9, 0.02 - k * 0.045), (9, 0.02 - k * 0.045)], 0.014, 0.012)
    m.shell(base, p, cap_top="5a3a24", cap_bottom="3a2416")
    top = shoe(0.08, 0.56, 0.69, 0.49, ankle=0.52)
    p = top.paint(["4a2168", "341548", "2a103c"], density=120).grain(0.03)
    p.band(0.60, 0.51, GILT)
    p.line([(-0.62, 0.02), (-0.36, 0.22), (0, 0.27), (0.36, 0.22), (0.62, 0.02)], 0.03, GILT, True)
    for s in (-1, 1):
        p.line([(s * 0.16, 0.5), (s * 0.20, 0.30), (s * 0.34, 0.20)], 0.026, GILT, True)
        p.stamp("blossom", s * 0.92, 0.26, 0.26, "c98af0").stamp("blossom", s * 1.30, 0.34, 0.18, "e6a0d8").stamp("blossom", s * 0.70, 0.10, 0.14, GILT)
    m.shell(top, p, cap_top="fdfaff")
    gold = m.strip(["b98334", "ffe3a0"])
    cord = m.flat("d42a55")
    laces(m, top, cord, [0.24, 0.32, 0.40, 0.48], 0.13, gold, 0.02)
    m.bow(top.spot(0, 0.22, 0.05), 0.34, "d42a55", "8f1132")
    m.flower(top.spot(0, 0.22, 0.09), 0.16, m.strip(["d86aa8", "ffd0e8"]), gold)
    return [leg, m]


def back_blossom_train():
    m = part("Back_BlossomTrain")
    back = turn(y=180)
    # The coat behind, open in front, in two layers.
    for layer, (length, wide, colors, seed) in enumerate(((-3.05, 1.70, [VIOLET, NIGHT, "3a1a58"], 31), (-2.45, 1.86, ["fbf4ff", "d9b8f5", "9a4fc4", "a81d5a"], 32))):
        shell = Shell([(-0.55, 1.10, 0.66, 0, 0, 2.8), (-1.0, 1.20 + layer * 0.05, 0.80 + layer * 0.05, 0, 0, 2.6), ((length - 1) / 2, wide * 0.86, 1.10 + layer * 0.08, 0, 0, 2.4), (length, wide, 1.50 + layer * 0.10, 0, 0, 2.2)], 20, 56, Place((0, 0, -0.42), back))
        p = shell.paint(colors, density=100).wrinkles(0.03, 0.25, 0.8, seed)
        p.pleats(11, 0.16, -0.7, 0.5).grain(0.02)
        scatter(p, 90 if layer == 0 else 80, ["f3d3ff", "ffffff", "e79be0", "ffc3e6", "b678e6"], (0.14, 0.36), seed, -1.0 if layer == 0 else -1.3, length + 0.15)
        p.band(length + 0.16, length + 0.11, GILT).band(length + 0.07, length - 0.1, "6a2f9e" if layer == 0 else CRIMSON)
        reach = shell.around * (0.32 if layer == 0 else 0.36)
        if layer == 0:
            m.shell(shell, p, inside="5b2a86", span=(-reach, reach), hem=lambda s: 0.10 * math.cos(s * 3.4) - 0.1 * abs(s))
        else:  # two wings of cloth, parted behind
            for s in (-1, 1):
                m.shell(shell, p, inside=CRIMSON, span=(s * 0.34, s * reach) if s > 0 else (-reach, -0.34), hem=lambda k: -0.28 * abs(k) + 0.45)
    red, gold = m.strip(["8f1132", "d42a55", "c81f4a"], edge=0.2), m.strip(["b98334", "ffe3a0"])
    violet, white = m.strip(["5a1fa0", "b56af5", "efd6ff"], gloss=0.4), m.strip(["d8cfe0", "ffffff"])
    m.bow(Place((0, -0.55, 0.42), back), 1.9, "d42a55", "8f1132")
    for s in (-1, 1):
        m.ribbon([(s * 0.10, -0.60, 0.46), (s * 0.55, -1.0, 0.98), (s * 1.30, -1.05, 1.10), (s * 1.95, -1.30, 0.90), (s * 2.30, -1.10, 1.05)], 0.26, red, face=(0, 0.3, 1), roll=50, n=26)
        m.ribbon([(s * 0.06, -0.62, 0.48), (s * 0.22, -1.25, 1.05), (s * 0.18, -1.95, 1.30), (s * 0.42, -2.55, 1.62)], 0.24, red, face=(0, 0.3, 1), roll=30, n=20)
        charm = Place((s * 1.72, -2.15, 0.10))
        m.cord(charm.points([(-s * 0.20, 0.42, -0.02), (0, 0.18, 0), (0, 0, 0)]), 0.022, gold)
        m.egg((0.22,) * 3, charm.on((0, -0.06, 0)), violet, n=8)
        m.egg((0.13,) * 3, charm.on((0, -0.23, 0)), gold, n=6)
        m.egg((0.16, 0.12, 0.16), charm.on((0, -0.34, 0)), white, n=6)
        m.tassel(charm.on((0, -0.44, 0)), 0.80, gold, red)
    return [m]


# Neon Encore --------------------------------------------------------------------------------------------------
COAL, NEON, AQUA, ROSE = "1e1c24", "ff4fa8", "35d3f2", "e79ab5"


def head_neon_cat():
    m = part("Head_NeonCat")
    cat_ears(m, ["17151c", "2c2933", "3a3644"], ["ff2f94", "ff8cc8"], 0.44, 0.60, 0.44, 14)
    black, pink, grey = m.strip(["17151c", "3a3644", "17151c"], edge=0.2), m.flat("ff4fa8"), m.strip(["4a4654", "7b7688"])
    a = np.linspace(-0.08, math.pi + 0.08, 22)
    m.sheet(np.column_stack([np.cos(a) * 0.88, np.sin(a) * 0.86 + 0.02, a * 0 - 0.02]), np.column_stack([np.cos(a), np.sin(a), a * 0]), 0.16, black, 0.06, 1)
    m.sheet(np.column_stack([np.cos(a) * 0.945, np.sin(a) * 0.925 + 0.02, a * 0 - 0.02]), np.column_stack([np.cos(a), np.sin(a), a * 0]), 0.04, pink, 0.015, 1)
    for s in (-1, 1):
        cup = Place((s * 0.80, -0.02, -0.02), turn(y=-s * 90))
        m.button(cup, 0.50, grey, 0.10)
        m.button(cup.on((0, 0, -0.08)), 0.46, black, 0.14)
        ring = np.linspace(0, TAU, 22)
        m.tube(cup.points(np.column_stack([np.cos(ring) * 0.17, np.sin(ring) * 0.17, ring * 0 - 0.225])), 0.018, pink, n=26, ring=5)
        m.solid(np.array(STAMPS["star"][0]) * 0.22, 0.02, cup.on((0, 0, -0.22)), pink, bevel=0.2)
    m.cord([(-0.86, -0.20, -0.10), (-0.84, -0.36, -0.40), (-0.62, -0.42, -0.62), (-0.42, -0.40, -0.72)], 0.022, black)
    m.egg((0.10, 0.07, 0.07), Place((-0.40, -0.40, -0.73)), grey, n=5)
    return [m]


def crossed(p, middle, top, bottom, wide, color, count=4, eyelets="cfc8d6"):
    """Lacing drawn on the cloth."""
    step = (top - bottom) / count
    for k in range(count):
        y = top - k * step
        for s in (-1, 1):
            p.line([(middle + s * wide, y), (middle - s * wide, y - step)], 0.045, color)
            p.dot(middle + s * wide, y, 0.03, eyelets)
    for s in (-1, 1):
        p.dot(middle + s * wide, bottom, 0.03, eyelets)
    return p


def outfit_neon_bomber():
    m = part("Outfit_NeonBomber", "UpperTorso")
    shell = body(wide=1.10, deep=0.66, hem=0.0, bottom=-1.06)
    p = shell.paint(["f0aac2", "e58fb0", "d97fa4"])
    p.wrinkles(0.05, 0.4, 0.14, 41).grain(0.03)
    a = shell.around / 2
    p.band(0.9, 0.34, "f4f1f6").band(0.36, 0.30, COAL)
    # Open in front, over a white shirt that is closed up to the neck.
    p.poly([(-0.34, 0.9), (0.34, 0.9), (0.44, -1.2), (-0.44, -1.2)], "faf8fc")
    for s in (-1, 1):
        p.poly([(s * 0.30, 0.9), (s * 0.42, 0.9), (s * 0.54, -1.2), (s * 0.40, -1.2)], COAL)
        p.line([(s * 0.36, 0.9), (s * 0.47, -1.2)], 0.02, "ff7cbc")
        p.groove([(s * 0.29, 0.9), (s * 0.39, -1.2)], 0.05, 0.05)
        p.area(s * 0.62, s * 0.92, -0.36, -0.42, COAL).groove([(s * 0.62, -0.39), (s * 0.92, -0.39)], 0.04, 0.03)
        p.stamp("star", s * 0.78, 0.06, 0.24, NEON if s < 0 else AQUA)
    for k in range(3):
        p.groove([(-0.26, 0.10 - k * 0.32), (0.05, 0.02 - k * 0.32), (0.27, 0.12 - k * 0.32)], 0.03, 0.02, True)
    crossed(p, 0, 0.56, 0.18, 0.07, COAL, 3)
    p.stamp("star", 0.0, -0.18, 0.24, "ff8cc8")
    # A big star on the back.
    p.stamp("star", a, -0.18, 1.0, COAL).stamp("star", a, -0.18, 0.74, NEON).stamp("star", a, -0.18, 0.36, "ffe3f2")
    p.line([(a - 0.55, -0.74), (a - 0.30, -0.60), (a - 0.14, -0.80), (a + 0.06, -0.62), (a + 0.22, -0.78), (a + 0.55, -0.66)], 0.035, AQUA)
    p.band(-0.84, -1.2, COAL).rib(-0.84, -1.2, 0.08, 0.025)
    p.poly([(-0.36, -0.84), (0.36, -0.84), (0.38, -1.2), (-0.38, -1.2)], "f1edf4")
    p.groove([(-9, -0.84), (9, -0.84)], 0.03, 0.03)
    m.shell(shell, p, cap_top="f4f1f6", cap_bottom=COAL)
    black, white, steel = m.strip(["17151c", "35323e", "17151c"], edge=0.2), m.strip(["ece8f0", "ffffff"]), m.strip(["6f6a7c", "b9b4c6"])
    collar = [(0.24, 0.72, -0.56), (0.52, 0.86, -0.36), (0.62, 0.92, 0.05), (0.40, 0.95, 0.40), (0, 0.96, 0.48), (-0.40, 0.95, 0.40), (-0.62, 0.92, 0.05), (-0.52, 0.86, -0.36), (-0.24, 0.72, -0.56)]
    m.tube(collar, 0.10, black, n=30, ring=8)
    choker = [(0.30, 0.84, -0.42), (0, 0.80, -0.56), (-0.30, 0.84, -0.42)]
    m.tube(choker, 0.05, white, n=10, ring=6)
    for s in (-1, 1):
        m.slab(shell.spot(s * 0.16, 0.66, 0.02, z=s * 24), 0.26, 0.14, 0.04, white, 0.2)
        m.strap(shell, [(s * 0.74, 0.60), (s * 0.76, 0.2), (s * 0.80, -0.28)], 0.12, black, 0.02, 0.05)
        m.slab(shell.spot(s * 0.77, 0.12, 0.06), 0.18, 0.12, 0.04, steel, 0.2)
    m.tube([shell.point(0.45, 0.56, 0.02), shell.point(0.55, -0.7, 0.02)], 0.022, steel, n=10, ring=5)
    a_ = part("Outfit_NeonBomber", "UpperArm")
    shell = upper_arm(0.56, 0.10)
    q = shell.around / 4
    p = shell.paint("f4f1f6").wrinkles(0.05, 0.3, 0.12, 42).grain(0.03)
    p.band(0.06, -0.7, "e08fae").band(0.09, 0.02, COAL)
    for s in (-1, 1):
        p.area(s * q - 0.20, s * q + 0.20, 0.44, 0.18, COAL).stamp("star", s * q, 0.31, 0.20, NEON)
        crossed(p, s * q, -0.06, -0.62, 0.13, COAL, 3)
    a_.shell(shell, p, cap_bottom="d97fa4")
    b = part("Outfit_NeonBomber", "LowerArm")
    shell = lower_arm(0.56, 0.17, 0.48)
    q = shell.around / 4
    p = shell.paint(["dc86a8", "cf7ba8", "a878c4"]).wrinkles(0.065, 0.24, 0.12, 43).grain(0.03)
    for s in (-1, 1):
        crossed(p, s * q, 0.52, -0.16, 0.14, COAL, 4)
        p.line([(s * q - 0.26, 0.55), (s * q - 0.24, -0.24)], 0.03, COAL).line([(s * q + 0.26, 0.55), (s * q + 0.24, -0.24)], 0.03, COAL)
    p.band(-0.35, -0.7, COAL).rib(-0.35, -0.7, 0.09, 0.03)
    b.shell(shell, p, cap_top="dc86a8", cap_bottom=COAL)
    return [m, a_, b]


def hanging(m, spot, long, wide, colors, clip, sway=0.04):
    """A strap with a metal clip, hanging from a spot."""
    band = m.strip(colors, edge=0.15)
    m.slab(spot.on((0, 0.02, -0.01)), wide * 1.25, 0.09, 0.05, clip, 0.3)
    m.ribbon(spot.points([(0, 0, -0.03), (sway, -long * 0.35, -0.08), (-sway, -long * 0.7, -0.10), (sway * 0.5, -long, -0.07)]), wide, band, notch=False, face=spot.r @ np.array([0, 0, -1]), n=10, roll=16)
    m.slab(spot.on((sway * 0.5, -long, -0.05)), wide * 1.1, 0.08, 0.05, clip, 0.2)


def legs_neon_shorts():
    m = part("Legs_NeonShorts", "LowerTorso")
    shell = Shell([(0.26, 1.02, 0.56, 0, 0, 3.6), (0, 1.05, 0.59, 0, 0, 3.6), (-0.30, 1.08, 0.60, 0, 0, 3.6)], 8, 44)
    p = shell.paint(["2b2833", "211f28"]).wrinkles(0.03, 0.4, 0.1, 44).grain(0.04)
    p.band(0.12, -0.02, "141219").groove([(-9, 0.12), (9, 0.12)], 0.02, 0.02).groove([(-9, -0.02), (9, -0.02)], 0.02, 0.02)
    p.groove([(0, -0.02), (0, -0.4)], 0.03, 0.02)
    m.shell(shell, p, cap_top=COAL, cap_bottom="141219")
    steel, pink = m.strip(["8a8598", "dcd8e6"]), m.flat(NEON)
    m.slab(shell.spot(0, 0.05, 0.0), 0.26, 0.17, 0.05, steel, 0.25)
    m.slab(shell.spot(0, 0.05, 0.03), 0.14, 0.08, 0.04, m.flat("141219"), 0.2)
    for s, colors in ((-0.62, ["1d86c8", "35d3f2", "1b2f52"]), (-0.86, ["2b2833", "4a4654"]), (0.66, ["c92f80", "ff7cbc", "ff4fa8"])):
        hanging(m, shell.spot(s, 0.0, 0.05), 0.95 if s != -0.86 else 0.7, 0.11, colors, steel)
    for s in (-1, 1):
        for k in range(8):
            t = k / 7
            m.egg((0.055, 0.035, 0.035), shell.spot(s * (0.35 + t * 0.85), -0.04 - 0.22 * math.sin(t * math.pi), 0.05, z=k * 40), steel, n=4)
    leg = part("Legs_NeonShorts", "UpperLeg")
    shell = Shell([(0.62, 0.53, 0.55, 0, 0, 4.4), (0.2, 0.56, 0.59, 0, 0, 4.2), (-0.12, 0.59, 0.63, 0, 0, 4)], 8, 26)
    p = shell.paint(["282530", "1f1d26"]).wrinkles(0.04, 0.3, 0.1, 45).grain(0.04)
    p.band(-0.05, -0.2, "17151c").band(-0.02, -0.045, NEON)
    leg.shell(shell, p, inside="100e14", cap_top=COAL)
    return [m, leg]


def feet_neon_boots():
    leg = part("Feet_NeonBoots", "LowerLeg")
    shell = Shell([(0.66, 0.55, 0.55, 0, 0, 4.6), (0.58, 0.55, 0.55, 0, 0, 4.6), (0.06, 0.53, 0.53, 0, 0, 4.2), (-0.62, 0.50, 0.50, 0, 0, 3.4)], 10, 30)
    p = shell.paint("201e27", density=100).rib(0.7, -0.7, 0.09, 0.018)
    p.band(0.56, 0.49, NEON).band(0.43, 0.40, NEON).band(0.05, 0.0, NEON)
    leg.shell(shell, p, cap_top="201e27")
    boot = Shell([(-0.16, 0.60, 0.60, 0, 0, 3.4), (-0.22, 0.62, 0.62, 0, 0, 3.4), (-0.45, 0.57, 0.58, 0, -0.01, 3.3), (-0.72, 0.55, 0.58, 0, -0.02, 3.2)], 9, 34)
    p = boot.paint(["35323e", "1a1820"]).wrinkles(0.02, 0.4, 0.1, 46)
    p.band(-0.10, -0.23, "121017").groove([(-9, -0.24), (9, -0.24)], 0.03, 0.02)
    p.area(-0.17, 0.17, -0.1, -0.8, "121017")
    leg.shell(boot, p, cap_top="17151c", cap_bottom="17151c")
    cord, steel = leg.flat("4a4654"), leg.strip(["8a8598", "dcd8e6"])
    laces(leg, boot, cord, [-0.62, -0.50, -0.38, -0.27], 0.16, steel, 0.024)
    strap = leg.strip(["17151c", "3a3644"], edge=0.2)
    leg.strap(boot, [(-0.9, -0.50), (0, -0.44), (0.9, -0.50)], 0.10, strap, 0.05, 0.04)
    leg.slab(boot.spot(0.52, -0.46, 0.09), 0.15, 0.15, 0.04, steel, 0.25)
    m = part("Feet_NeonBoots", "Foot")
    base = sole(-0.16, 0.26, 0.76, 0.53, heel=0.0)
    p = base.paint(["e0408f", "ff5cb0", "d6347f"], density=90).band(0.12, 0.05, "17151c")
    for k in range(18):
        c = -base.around / 2 + k * base.around / 18
        p.poly([(c, -0.02), (c + 0.13, -0.02), (c + 0.10, -0.2), (c + 0.03, -0.2)], "17151c")
    m.shell(base, p, cap_top="17151c", cap_bottom="c02a72")
    top = shoe(0.08, 0.62, 0.74, 0.52, ankle=0.53)
    p = top.paint(["2c2934", "17151c"]).wrinkles(0.02, 0.4, 0.1, 47)
    p.poly([(-0.60, -0.1), (0.60, -0.1), (0.42, 0.18), (0, 0.24), (-0.42, 0.18)], "3a3644").groove([(-0.62, 0.0), (-0.42, 0.19), (0, 0.25), (0.42, 0.19), (0.62, 0.0)], 0.03, 0.025, True)
    p.area(-0.16, 0.16, 0.7, 0.25, "121017")
    for s in (-1, 1):
        p.stitches([(s * 0.20, 0.6), (s * 0.24, 0.3), (s * 0.50, 0.12)], NEON, 0.07, 0.016)
        p.stamp("star", s * 1.15, 0.30, 0.22, NEON if s > 0 else AQUA)
    m.shell(top, p, cap_top="17151c")
    laces(m, top, m.flat("4a4654"), [0.27, 0.36, 0.45, 0.54], 0.16, m.strip(["8a8598", "dcd8e6"]), 0.024)
    return [leg, m]


def back_neon_guitar():
    m = part("Back_NeonGuitar")
    straps(m, "26232c", 0.16, 0.60)
    tilt = Place((0.05, 0.10, 0.36), turn(y=180, z=10))
    def outline(k):  # half of a guitar case, from the bottom up
        side = [(0, -1.55), (0.42, -1.50), (0.72, -1.24), (0.78, -0.90), (0.68, -0.58), (0.54, -0.32), (0.55, -0.08), (0.60, 0.14), (0.52, 0.36), (0.32, 0.54), (0.22, 0.74), (0.20, 1.30), (0.27, 1.46), (0.28, 1.84), (0.18, 1.98), (0, 2.0)]
        c = curve([(x, y, 0) for x, y in side], 34)[:, :2] * [k, 1]
        return np.vstack([c, (c * [-1, 1])[::-1][1:-1]])
    shape = outline(1)
    black, dark, pink, blue, white, steel = m.strip(["17151c", "2c2933"]), m.flat("121017"), m.flat("ff4fa8"), m.flat("35d3f2"), m.flat("f0ecf4"), m.strip(["8a8598", "dcd8e6"])
    m.solid(shape, 0.50, tilt, black, bevel=0.10, domed=0.0)
    rim = np.vstack([shape, shape[:1]])
    m.tube(tilt.points(np.column_stack([rim * 1.005, np.full(len(rim), -0.24)])), 0.035, dark, n=90, ring=5)
    m.tube(tilt.points(np.column_stack([rim * 1.012, np.full(len(rim), -0.20)])), 0.015, pink, n=90, ring=4)
    front = tilt.on((0, 0, -0.50))
    star = np.array(STAMPS["star"][0])
    m.solid(star * 0.62, 0.015, front.on((0.16, 0.10, 0)), pink)
    m.solid(star * 0.30, 0.02, front.on((0.16, 0.10, 0)), white)
    m.solid(star * 0.26, 0.015, front.on((-0.24, -0.14, 0)), blue)
    def wave(points, band, r=0.016):
        m.tube(front.points([(x, y, -0.008) for x, y in points]), r, band, n=len(points) * 4, ring=4)
    def line(points, band, r=0.016):
        for a, b in zip(points[:-1], points[1:]):
            m.tube(front.points([(*a, -0.008), (*b, -0.008)]), r, band, n=1, ring=4)
    for k, tall in enumerate((0.10, 0.20, 0.34, 0.16, 0.26, 0.40, 0.22, 0.12, 0.30, 0.18, 0.08)):  # sound
        x = -0.45 + k * 0.09
        line([(x, -0.55 - tall / 2), (x, -0.55 + tall / 2)], blue if k % 3 else pink, 0.02)
    line([(-0.50, -1.08), (-0.30, -1.08), (-0.20, -0.90), (-0.08, -1.26), (0.04, -0.98), (0.12, -1.08), (0.50, -1.08)], blue)
    wave([(-0.40, -1.32), (-0.15, -1.26), (0.10, -1.36), (0.38, -1.28)], pink)
    line([(-0.10, 0.80), (0.10, 0.80)], pink); line([(-0.10, 0.88), (0.10, 0.88)], blue)
    m.solid(star * 0.24, 0.015, front.on((0, 1.66, 0)), pink)
    line([(-0.10, 1.10), (0.0, 1.22), (0.10, 1.10)], white); line([(-0.10, 1.00), (0.0, 1.12), (0.10, 1.00)], white)
    for y in (0.62, -0.30, -1.44):
        m.slab(tilt.on((0.0, y, -0.50)), 0.20, 0.10, 0.03, steel, 0.25)
    for y, wide in ((-0.80, 0.80), (0.20, 0.62)):
        m.slab(tilt.on((-wide + 0.02, y, -0.25), y=-90), 0.16, 0.10, 0.03, steel, 0.25)
    band = m.strip(["3a3644", "5a5468", "3a3644"], edge=0.2)
    m.ribbon(tilt.points([(0.25, 0.48, -0.50), (0.45, 0.10, -0.62), (0.55, -0.60, -0.66), (0.62, -1.30, -0.62), (0.40, -1.85, -0.55), (0.10, -1.95, -0.50), (0.0, -1.60, -0.48)]), 0.12, band, notch=False, face=tilt.r @ np.array([0, 0, -1]), roll=30, n=26)
    return [m]


def hand_neon_phone():
    m = part("Hand_NeonPhone")
    black, dark, pink, blue = m.strip(["17151c", "35323e"]), m.strip(["0f0d14", "2a2433", "3b2f47"], edge=0.2), m.flat("ff4fa8"), m.strip(["2a6cff", "35d3f2"])
    phone = Place((0, 0.02, -0.02), turn(x=-14, y=8))
    m.slab(phone.on((0, 0, 0.05)), 0.42, 0.78, 0.09, black, 0.18, 0.06)
    shell = Shell([(0.33, 0.17, 0.02, 0, 0, 4), (-0.33, 0.17, 0.02, 0, 0, 4)], 2, 8)
    screen = m.strip(["1a1038", "5a1f8a", "c02a90", "ff6fb8"])
    m.slab(phone.on((0, 0, -0.035)), 0.36, 0.70, 0.012, screen, 0.12, 0.02)
    m.solid(np.array(STAMPS["star"][0]) * 0.24, 0.01, phone.on((0, 0.10, -0.045)), m.flat("ffffff"))
    for k, tall in enumerate((0.05, 0.12, 0.08, 0.16, 0.06)):
        m.slab(phone.on((-0.10 + k * 0.05, -0.18, -0.045)), 0.025, tall, 0.01, blue, 0.1)
    # The imp that floats beside it.
    imp = Place((0.62, 0.62, -0.12), turn(y=14, z=-6))
    m.egg((0.62, 0.54, 0.50), imp, dark, n=11)
    eye, slit = m.strip(["ff9a2f", "ffe07a"]), m.flat("2a0f16")
    for s in (-1, 1):
        ear = imp.on((s * 0.19, 0.18, 0), z=-s * 20)
        m.solid(np.array([(-0.12, 0), (-0.08, 0.17), (0, 0.29), (0.08, 0.17), (0.12, 0)]), 0.12, ear.on((0, 0, 0.06)), dark, bevel=0.2)
        m.solid(np.array([(-0.06, 0.04), (0, 0.20), (0.06, 0.04)]), 0.02, ear.on((0, 0, -0.06)), pink, bevel=0.2)
        m.egg((0.13, 0.11, 0.05), imp.on((s * 0.13, 0.0, -0.225), y=-s * 14, z=-s * 10), eye, n=7)
        m.egg((0.03, 0.09, 0.03), imp.on((s * 0.13, 0.0, -0.25), y=-s * 14), slit, n=5)
        wing = imp.on((s * 0.28, 0.02, 0.06), y=s * 18)
        m.solid(np.array([(0, 0), (0.10, 0.20), (0.36, 0.24), (0.32, 0.10), (0.30, -0.02), (0.20, 0.0), (0.16, -0.10), (0.08, -0.04)]) * [s, 1], 0.03, wing, dark, bevel=0.1)
        m.egg((0.09, 0.10, 0.09), imp.on((s * 0.12, -0.26, -0.06)), dark, n=5)
    m.solid([(-0.03, 0), (0, -0.05), (0.03, 0)], 0.02, imp.on((-0.05, -0.10, -0.235)), m.flat("ffffff"))
    m.solid([(-0.03, 0), (0, -0.05), (0.03, 0)], 0.02, imp.on((0.05, -0.10, -0.235)), m.flat("ffffff"))
    m.tube(imp.points([(0, -0.10, 0.22), (0.05, -0.20, 0.40), (0.0, -0.05, 0.54), (0.08, 0.12, 0.56)]), lambda t: 0.035 - t * 0.012, dark, n=12)
    m.solid(np.array(STAMPS["star"][0]) * 0.16, 0.02, imp.on((0, 0.13, -0.225), x=20), pink)
    return [m]


# Gothic Lamb --------------------------------------------------------------------------------------------------
SOOT, ASH, BONE = "22202a", "8d8a96", "f3f0f4"


def head_ram_horns():
    m = part("Head_RamHorns")
    horn, pink, pale = m.strip(["55505c", "2c2932", "17151b"], streaks=0.12), m.strip(["f48fb4", "f9b0c8", "fbc0d4"], edge=0.2), m.strip(["fff6f8", "ffffff"])
    dark, white = m.strip(["17151b", "3a3742"]), m.flat("f3f0f4")
    for s in (-1, 1):
        t = np.linspace(0, 1, 30)
        a = math.radians(-60) + t * math.radians(400)
        r = 0.34 * (1 - 0.58 * t)
        path = np.column_stack([s * (0.50 + t * 0.52), 0.60 + np.sin(a) * r + t * 0.05, 0.10 + np.cos(a) * r - 0.10])
        m.tube(path, lambda k: 0.19 * (1 - k * 0.82) + 0.016 * np.abs(np.sin(k * 46)), horn, n=60, ring=10)
        # An ear that hangs to the side.
        ear = Place((s * 0.74, 0.22, -0.02), turn(z=-s * 118, y=-s * 16))
        shape = np.array([(0, 0), (-0.13, 0.10), (-0.20, 0.36), (-0.19, 0.64), (-0.10, 0.88), (0, 0.98), (0.10, 0.88), (0.19, 0.64), (0.20, 0.36), (0.13, 0.10)])
        m.solid(shape, 0.13, ear.on((0, 0, 0.06)), pink, bevel=0.25, domed=0.02)
        m.solid(shape * [0.70, 0.80] + [0, 0.08], 0.03, ear.on((0, 0, -0.065)), pale, bevel=0.2)
        if s < 0:
            m.slab(ear.on((0.0, 0.70, -0.08), z=8), 0.30, 0.20, 0.05, dark, 0.15)
            m.solid(np.array(STAMPS["cross"][0]) * 0.17, 0.012, ear.on((0.0, 0.70, -0.13), z=90), white)
    return [m]


def lace_edge(p, y, color="d9d5de", step=0.09, size=0.022):
    """A stitched row of little crosses."""
    n = round(p.shell.around / step)
    p.line([(-9, y), (9, y)], 0.012, color)
    for k in range(n):
        c = -p.shell.around / 2 + (k + 0.5) * p.shell.around / n
        p.line([(c, y - size * 1.6), (c, y + size * 1.6)], 0.012, color)
    return p


def outfit_gothic_lace():
    m = part("Outfit_GothicLace", "UpperTorso")
    shell = body(wide=1.04, deep=0.60, waist=0.10, hem=0.06, bottom=-1.06)
    p = shell.paint(["2a2832", "211f28"]).grain(0.03)
    p.wrinkles(0.02, 0.5, 0.2, 51)
    p.poly([(-0.52, 0.9), (0.52, 0.9), (0.60, 0.3), (0.54, -0.40), (-0.54, -0.40), (-0.60, 0.3)], "dcd9e0")
    for k in range(-4, 5):
        if k:
            p.groove([(k * 0.12, 0.64), (k * 0.115, -0.40)], 0.018, 0.018)
    p.line([(0, 0.9), (0, -0.4)], 0.14, "e9e6ec").groove([(-0.075, 0.9), (-0.075, -0.4)], 0.02, 0.02).groove([(0.075, 0.9), (0.075, -0.4)], 0.02, 0.02)
    for s in (-1, 1):
        p.line([(s * 0.30, 0.9), (s * 0.40, 0.3), (s * 0.34, -0.42)], 0.07, SOOT, True)
        p.line([(s * 0.55, 0.9), (s * 0.63, 0.3), (s * 0.57, -0.40)], 0.10, SOOT, True)
        p.stamp("cross", s * 0.76, 0.40, 0.30, "e9e6ec")
        p.stamp("cross", s * (shell.around / 2 - 0.45), 0.34, 0.28, "e9e6ec")
    lace_edge(p, 0.58, "c9c5d0")
    # The corset.
    p.band(-0.36, -0.92, "17151b")
    p.raise_(lambda q: q.band(-0.36, -0.92, "ffffff"), 0.045)
    lace_edge(p, -0.41, "b9b5c2").rib(-0.44, -0.86, 0.17, 0.014)
    lace_edge(p, -0.87, "b9b5c2")
    a = shell.around / 2
    crossed(p, a, -0.44, -0.84, 0.10, "cfcbd6", 3)
    m.shell(shell, p, cap_top="2a2832", cap_bottom=SOOT)
    black, silver, white = m.strip(["17151b", "35323d"], edge=0.15), m.strip(["8d8a96", "f3f0f4"]), m.strip(["e4e1e8", "ffffff"])
    m.solid(np.array(STAMPS["cross"][0]) * 0.52, 0.035, shell.spot(0, -0.62, 0.05), silver, bevel=0.2)
    for s in (-1, 1):
        for k in range(3):
            m.button(shell.spot(s * 0.34, -0.48 - k * 0.14, 0.05), 0.05, silver, 0.025)
    for k in range(4):
        m.button(shell.spot(0, 0.34 - k * 0.19, 0.005), 0.065, silver, 0.03)
    ring = np.linspace(0, TAU, 25)
    m.tube(np.column_stack([np.sin(ring) * 0.54, ring * 0 + 0.84, -np.cos(ring) * 0.50]), 0.085, black, n=32, ring=7, squash=1.3)
    m.tube(np.column_stack([np.sin(ring) * 0.55, ring * 0 + 0.95, -np.cos(ring) * 0.51]), 0.03, white, n=32, ring=5)
    tie = Place((0, 0.70, -0.62), turn(x=14))
    m.bow(tie, 0.95, "2a2832", "121016", 0.42, 0.17)
    m.solid(np.array(STAMPS["cross"][0]) * 0.28, 0.03, tie.on((0, -0.04, -0.10)), silver, bevel=0.2)
    a_ = part("Outfit_GothicLace", "UpperArm")
    shell = Shell([(0.70, 0.36, 0.40, 0, 0, 2.4), (0.64, 0.52, 0.54, 0, 0, 2.6), (0.40, 0.68, 0.70, 0, 0, 2.6), (0.12, 0.66, 0.68, 0, 0, 2.6), (-0.10, 0.54, 0.56, 0, 0, 3), (-0.20, 0.52, 0.54, 0, 0, 3), (-0.64, 0.56, 0.57, 0, 0, 3)], 18, 30)
    p = shell.paint(["2e2b36", "211f28"]).grain(0.03)
    p.relief += 0.04 * np.abs(np.sin(p.s / shell.around * math.pi * 14)) * np.exp(-((p.y + 0.06) / 0.14) ** 2)
    p.wrinkles(0.03, 0.2, 0.15, 52)
    for s in (-1, 1):
        p.stamp("cross", s * shell.around / 4, 0.32, 0.34, "e9e6ec").stamp("star", s * (shell.around / 4 + 0.34), 0.40, 0.13, "b9b5c2").stamp("star", s * (shell.around / 4 - 0.34), 0.40, 0.13, "b9b5c2")
    lace_edge(p, -0.14, "e9e6ec")
    a_.shell(shell, p, cap_bottom=SOOT)
    b = part("Outfit_GothicLace", "LowerArm")
    shell = Shell([(0.58, 0.57, 0.58, 0, 0, 3), (0.2, 0.60, 0.62, 0, 0, 2.8), (-0.12, 0.70, 0.73, 0, 0, 2.7), (-0.28, 0.66, 0.68, 0, 0, 2.8), (-0.36, 0.52, 0.52, 0, 0, 3.2), (-0.54, 0.53, 0.53, 0, 0, 3.4)], 18, 30)
    p = shell.paint(["2a2832", "211f28"]).grain(0.03).wrinkles(0.035, 0.18, 0.25, 53)
    p.relief += 0.045 * np.abs(np.sin(p.s / shell.around * math.pi * 14)) * np.exp(-((p.y + 0.30) / 0.12) ** 2)
    p.band(-0.35, -0.7, "17151b")
    lace_edge(p, -0.39, "e9e6ec"); lace_edge(p, -0.50, "e9e6ec")
    b.shell(shell, p, cap_top=SOOT, cap_bottom="17151b")
    c = glove("Outfit_GothicLace", ["ffffff", "e9e6ee"], "d5d1dc")
    return [m, a_, b, c]


def glove(piece, colors, line, wide=0.515):
    """A hand with a thumb and lines between the fingers."""
    c = part(piece, "Hand")
    shell = Shell([(0.16, wide - 0.03, wide - 0.03, 0, 0, 4), (0.05, wide, wide, 0, 0, 4), (-0.10, wide, wide, 0, 0, 3.8), (-0.19, wide - 0.07, wide - 0.07, 0, 0, 3)], 7, 28)
    p = shell.paint(colors, density=90)
    for s in (-1, 1):
        for k in (-0.24, 0, 0.24):
            p.groove([(s * shell.around / 4 + k, 0.0), (s * shell.around / 4 + k, -0.3)], 0.04, 0.035).line([(s * shell.around / 4 + k, 0.0), (s * shell.around / 4 + k, -0.3)], 0.02, line)
    c.shell(shell, p, cap_top=colors[0], cap_bottom=colors[-1])
    return c


def legs_gothic_ruffle():
    m = part("Legs_GothicRuffle", "LowerTorso")
    skirt(m, ["2a2832", "211f28"], 14, 0.09, 0.92, 0.36, inside="121016", waist="17151b")
    for k, (top, long, wide) in enumerate(((-0.42, 0.26, 1.30), (-0.58, 0.27, 1.38), (-0.74, 0.28, 1.47))):
        deep = wide * 0.68 + 0.02 + k * 0.03
        shell = Shell([(top, wide - 0.05, deep - 0.06, 0, 0, 2.8), (top - long * 0.5, wide + 0.03, deep + 0.03, 0, 0, 2.7), (top - long, wide + 0.13, deep + 0.13, 0, 0, 2.6)], 5, 96)
        p = shell.paint([("35323d"), "26242d"], density=100).grain(0.03)
        n = 24 + k * 2
        grow = np.clip((top - p.y) / long, 0, 1)
        p.relief += (0.02 + 0.10 * grow) * np.sin(p.s / shell.around * TAU * n)
        p.band(top - long + 0.05, top - long + 0.035, "8d8a96")
        m.shell(shell, p, inside="121016")
    leg = part("Legs_GothicRuffle", "UpperLeg")
    shorts(leg, "17151b")
    return [m, leg]


def feet_gothic_janes():
    up = part("Feet_GothicJanes", "UpperLeg")
    shell = Shell([(-0.30, 0.545, 0.545, 0, 0, 5), (-0.36, 0.55, 0.55, 0, 0, 5), (-0.62, 0.54, 0.54, 0, 0, 4.8)], 4, 26)
    p = shell.paint("2b2529", density=110).band(-0.28, -0.44, "17151b").grain(0.02)
    lace_edge(p, -0.37, "e9e6ec")
    up.shell(shell, p, cap_top="17151b")
    leg = part("Feet_GothicJanes", "LowerLeg")
    shell = Shell([(0.64, 0.54, 0.54, 0, 0, 4.8), (0.1, 0.53, 0.54, 0, 0.01, 4), (-0.4, 0.49, 0.50, 0, 0, 3.6), (-0.64, 0.45, 0.45, 0, 0, 3.4)], 12, 26)
    p = shell.paint(["2b2529", "332b30", "261f24"]).grain(0.025).wrinkles(0.012, 0.4, 0.1, 55)
    leg.shell(shell, p, cap_top="2b2529")
    m = part("Feet_GothicJanes", "Foot")
    base = Shell([(0.02, 0.50, 0.70, 0, -0.17, 2.7), (-0.05, 0.51, 0.72, 0, -0.17, 2.7), (-0.16, 0.49, 0.69, 0, -0.17, 2.7)], 5, 40)
    m.shell(base, base.paint("17151b", density=80).groove([(-9, -0.05), (9, -0.05)], 0.02, 0.02), cap_top="17151b", cap_bottom="0f0d12")
    top = Shell([(0.30, 0.48, 0.44, 0, 0.06, 3), (0.22, 0.49, 0.50, 0, 0.01, 2.9), (0.12, 0.49, 0.64, 0, -0.12, 2.7), (0.0, 0.50, 0.70, 0, -0.17, 2.7)], 12, 40)
    p = top.paint(["2e2b35", "17151b"])
    p.poly([(-0.52, -0.1), (0.52, -0.1), (0.36, 0.13), (0, 0.17), (-0.36, 0.13)], "3d3a47").groove([(-0.54, 0.0), (-0.36, 0.13), (0, 0.18), (0.36, 0.13), (0.54, 0.0)], 0.025, 0.02, True)
    p.line([(-0.28, 0.115), (-0.12, 0.13)], 0.03, "9b97a8", True)
    m.shell(top, p, cap_top="2b2529")
    stocking = Shell([(0.62, 0.44, 0.44, 0, 0, 3.4), (0.28, 0.45, 0.46, 0, -0.01, 3.2), (0.14, 0.44, 0.56, 0, -0.08, 2.9)], 6, 30)
    m.shell(stocking, stocking.paint("2b2529", density=70), cap_top="2b2529")
    strap, silver = m.strip(["17151b", "4a4654", "17151b"], edge=0.15), m.strip(["8d8a96", "f3f0f4"])
    m.strap(stocking, [(-1.0, 0.20), (-0.5, 0.33), (0, 0.38), (0.5, 0.33), (1.0, 0.20)], 0.11, strap, 0.02, 0.05)
    m.slab(stocking.spot(0.34, 0.36, 0.06), 0.13, 0.13, 0.03, silver, 0.25)
    m.bow(top.spot(0, 0.17, 0.02), 0.26, "35323d", "121016")
    return [up, leg, m]


def back_lamb_tail():
    m = part("Back_LambTail")
    hide = m.strip(["f6b7cf", "c98cc4", "9a5fae", "6d3a86", "a45aa0"], streaks=0.05, edge=0.0)
    belly = m.strip(["fbd6e2", "e6b6d8", "c791cc", "a873b8", "c98cc4"])
    path = [(0, -0.90, -0.10), (0.02, -1.15, 0.36), (0.0, -1.75, 0.74), (-0.10, -2.45, 0.92), (-0.45, -3.05, 1.12), (-1.05, -3.36, 1.24), (-1.62, -3.22, 1.18), (-1.88, -2.80, 1.06), (-1.80, -2.45, 1.00)]
    m.tube(path, lambda t: 0.30 * (1 - t) ** 0.75 * (0.9 + 0.35 * np.sin(np.minimum(t * 2.2, 1) * math.pi)) + 0.012, hide, n=60, ring=16, squash=0.92)
    c = curve(path, 40)
    way = unit(np.gradient(c, axis=0))
    under = unit(np.cross(way, [1.0, 0.25, 0.0]))
    t = np.linspace(0, 1, 41)
    r = 0.30 * (1 - t) ** 0.75 * (0.9 + 0.35 * np.sin(np.minimum(t * 2.2, 1) * math.pi)) + 0.012
    side = np.cross(way, under)
    m.sheet((c + under * (r * 0.84)[:, None])[7:], under[7:], np.maximum(r * 0.9, 0.02)[7:], belly, 0.03)
    dark, silver = m.strip(["17151b", "3a3742"], edge=0.15), m.strip(["8d8a96", "f3f0f4"])
    ring = c[24]
    m.bow(Place((0, -0.92, 0.36), turn(y=180)), 1.05, "2a2832", "121016", 0.6, 0.2)
    m.solid(np.array(STAMPS["cross"][0]) * 0.26, 0.03, Place((0, -0.94, 0.46), turn(y=180)), silver, bevel=0.2)
    return [m]


# Butterfly Denim ----------------------------------------------------------------------------------------------
SHELL, DENIM, PETAL = "f597ad", "6f8fb4", "fbd3dc"


def neck_pink_phones():
    m = part("Neck_PinkPhones")
    pink, pale, blue, white = m.strip(["e87f9a", "ffb3c4", "e87f9a"], edge=0.15), m.strip(["f7c6d2", "ffe9ee"]), m.strip(["5a7fae", "9dbbe0"]), m.strip(["e8e4ec", "ffffff"])
    a = np.linspace(math.radians(-20), math.radians(200), 26)
    path = np.column_stack([np.cos(a) * 0.74, 0.13 + 0.06 * np.sin(a), np.sin(a) * 0.66 - 0.06])
    m.sheet(path, np.column_stack([np.cos(a), a * 0, np.sin(a)]), 0.17, pink, 0.08)
    m.sheet(path - np.column_stack([np.cos(a), a * 0, np.sin(a)]) * 0.03, -np.column_stack([np.cos(a), a * 0, np.sin(a)]), 0.13, white, 0.03)
    for s in (-1, 1):
        cup = Place((s * 0.60, 0.06, -0.58), turn(y=-s * 26, x=-10))
        m.button(cup.on((0, 0, 0.14)), 0.52, white, 0.14)
        m.button(cup, 0.50, pink, 0.13)
        m.button(cup.on((0, 0, -0.10)), 0.36, pale, 0.05)
        for wing in STAMPS["butterfly"]:
            m.solid(np.array(wing) * 0.24, 0.02, cup.on((0, 0, -0.145)), blue, bevel=0.15)
        m.slab(cup.on((s * 0.05, 0.27, 0.06), z=-s * 20), 0.14, 0.22, 0.10, blue, 0.3)
    return [m]


def outfit_rose_cardigan():
    m = part("Outfit_RoseCardigan", "UpperTorso")
    shell = body(wide=1.08, deep=0.64, hem=0.0, bottom=-1.0)
    p = shell.paint(["f9a5b8", "f492a9"]).wrinkles(0.045, 0.4, 0.14, 61, lambda y, s: np.clip(np.abs(s) * 1.6 - 0.4, 0, 1)).knit(0.05, 0.05)
    p.poly([(-0.42, 0.9), (0.42, 0.9), (0.46, -1.2), (-0.46, -1.2)], "fdf9fb")
    for s in (-1, 1):
        p.poly([(s * 0.40, 0.9), (s * 0.60, 0.9), (s * 0.64, -1.2), (s * 0.44, -1.2)], "ee8aa2")
        p.groove([(s * 0.40, 0.9), (s * 0.44, -1.2)], 0.05, 0.05).groove([(s * 0.60, 0.9), (s * 0.64, -1.2)], 0.025, 0.02)
        p.line([(s * 0.80, 0.9), (s * 0.84, -0.8)], 0.05, "f7b8c6").stitches([(s * 0.80, 0.9), (s * 0.84, -0.8)], "ffffff")
    b = shell.around / 2
    for s in (-1, 1):
        p.line([(b - s * 0.62, 0.60), (b + s * 0.55, -0.62)], 0.07, "ea8099").stitches([(b - s * 0.62, 0.60), (b + s * 0.55, -0.62)], "ffdfe6")
    p.area(b - 0.14, b + 0.14, -0.38, -0.62, "fbd3dc").stamp("butterfly", b, -0.50, 0.18, "7a8fd0")
    p.band(-0.78, -1.2, "ee8aa2").rib(-0.78, -1.2, 0.08, 0.025)
    p.poly([(-0.42, -0.70), (0.42, -0.70), (0.44, -1.2), (-0.44, -1.2)], "f3eef2")
    p.groove([(-0.42, -0.70), (0.42, -0.70)], 0.03, 0.03)
    p.line([(-0.36, 0.70), (-0.18, 0.50), (0, 0.44), (0.18, 0.50), (0.36, 0.70)], 0.05, "ece4ea", True)
    p.stamp("butterfly", 0, 0.14, 0.36, "7a7fd0").stamp("butterfly", 0, 0.14, 0.22, "b9a6ea")
    m.shell(shell, p, cap_top="fdf9fb", cap_bottom="e07f98")
    blue, silver, pink, white = m.strip(["4a6c9c", "8fb0d8"]), m.strip(["9a96a6", "f0edf4"]), m.strip(["e87f9a", "ffb3c4"]), m.strip(["ece6ec", "ffffff"])
    for s in (-1, 1):
        for k in range(5):
            m.button(shell.spot(s * 0.525, 0.48 - k * 0.30, 0.01), 0.085, blue if s > 0 else silver, 0.035)
        m.slab(shell.spot(s * 0.80, -0.20, 0.0), 0.34, 0.32, 0.04, pink, 0.2)
    ring = np.linspace(0, TAU, 25)
    m.tube(np.column_stack([np.sin(ring) * 0.54, ring * 0 + 0.80, -np.cos(ring) * 0.48]), 0.055, white, n=32, ring=7)
    a = part("Outfit_RoseCardigan", "UpperArm")
    shell = Shell([(0.66, 0.30, 0.33, 0, 0, 2.4), (0.60, 0.47, 0.49, 0, 0, 2.8), (0.40, 0.54, 0.55, 0, 0, 3.2), (0.28, 0.54, 0.55, 0, 0, 3.2), (0.23, 0.62, 0.63, 0, 0, 3), (-0.1, 0.64, 0.65, 0, 0, 3), (-0.64, 0.66, 0.67, 0, 0, 3)], 18, 28)
    p = shell.paint(["f9a5b8", "f696ad"]).wrinkles(0.055, 0.28, 0.12, 62, lambda y, s: (y < 0.2) * 1.0).knit(0.05, 0.05)
    p.band(0.8, 0.26, "fdf9fb").band(0.27, 0.14, "ee8aa2").groove([(-9, 0.27), (9, 0.27)], 0.04, 0.04)
    a.shell(shell, p, cap_bottom="f492a9")
    b = part("Outfit_RoseCardigan", "LowerArm")
    shell = lower_arm(0.58, 0.22, 0.48, -0.30)
    p = shell.paint(["f79bb1", "f28da5"]).wrinkles(0.07, 0.22, 0.13, 63).knit(0.05, 0.05)
    p.band(-0.29, -0.7, "ee8aa2").rib(-0.29, -0.7, 0.09, 0.03)
    for s in (-1, 1):
        p.stamp("butterfly", s * shell.around / 4, -0.42, 0.20, "7a8fd0")
    b.shell(shell, p, cap_top="f79bb1", cap_bottom="e07f98")
    return [m, a, b]


def legs_denim_pleats():
    m = part("Legs_DenimPleats", "LowerTorso")
    def trim(p, shell, hem):
        p.stitches([(-9 % shell.around - shell.around / 2, hem + 0.08), (shell.around / 2, hem + 0.08)], "dfe8f4")
        p.weave += 0.05 * np.sin((p.s + p.y) * 170) * 0.6
        rng = np.random.default_rng(5)
        fade = gaussian_filter(rng.normal(size=(p.h, p.w)), (18, 9), mode=("nearest", "wrap"))
        p.weave += 0.07 * fade / fade.std()
        p.area(-0.12, 0.12, 0.1, hem - 0.1, "7c9cc2").stitches([(-0.12, 0.08), (-0.12, hem)], "dfe8f4").stitches([(0.12, 0.08), (0.12, hem)], "dfe8f4")
    shell = skirt(m, ["7e9dc3", "6a8bb2", "5d7da6"], 22, 0.10, paint=trim, waist="5d7da6", inside="2f4260")
    silver, pink, blue, white = m.strip(["8f8b9c", "f4f1f8"]), m.strip(["e8748f", "ffa5b8"]), m.strip(["4a6c9c", "8fb0d8"]), m.flat("ffffff")
    belt = m.strip(["dfe4ee", "ffffff", "dfe4ee"], edge=0.15)
    s = np.linspace(-shell.around / 2, shell.around / 2, 40)
    m.sheet([shell.point(k, 0.12, 0.02) for k in s], [-shell.spot(k, 0.12).r[:, 2] for k in s], 0.15, belt, 0.04)
    m.slab(shell.spot(0, 0.12, 0.05), 0.28, 0.22, 0.05, silver, 0.25)
    m.slab(shell.spot(0, 0.12, 0.08), 0.16, 0.11, 0.04, belt, 0.2)
    for k in range(9):
        c = -shell.around / 2 + (k + 0.5) * shell.around / 9
        if abs(c) > 0.3:
            m.slab(shell.spot(c, 0.12, 0.045), 0.07, 0.21, 0.04, m.flat("5d7da6"), 0.1)
    for k in range(3):
        m.button(shell.spot(0, -0.06 - k * 0.18, 0.05), 0.075, silver, 0.03)
    def chain(a, b, deep, count):
        for k in range(count + 1):
            t = k / count
            m.egg((0.075, 0.045, 0.04), shell.spot(a + (b - a) * t, 0.02 - deep * math.sin(t * math.pi), 0.09, z=k * 55), silver, n=4)
    for w in (-1, 1):
        chain(w * 0.34, w * 1.30, 0.26, 13)
        chain(w * 0.34, w * 1.15, 0.13, 11)
        hanging(m, shell.spot(w * 0.44, 0.06, 0.08), 1.28, 0.12, ["e8748f", "ffa5b8", "f48aa2"], silver, 0.03)
        hanging(m, shell.spot(w * 1.16, 0.06, 0.08), 1.42, 0.12, ["e8748f", "ffa5b8", "f48aa2"], silver, 0.04)
        hanging(m, shell.spot(w * (shell.around / 2 - 0.55), 0.06, 0.08), 1.30, 0.12, ["e8748f", "ffa5b8", "f48aa2"], silver, 0.03)
        for wing in STAMPS["butterfly"]:
            m.solid(np.array(wing) * 0.24, 0.03, shell.spot(w * 0.44, -0.50, 0.16), blue, bevel=0.15)
    leg = part("Legs_DenimPleats", "UpperLeg")
    shorts(leg, "4c6a92")
    return [m, leg]


def feet_butterfly_kicks():
    leg = part("Feet_ButterflyKicks", "LowerLeg")
    shell = sock(0.66)
    p = shell.paint("fdfbfd").rib(0.7, -0.7, 0.085, 0.015)
    p.band(0.70, 0.52, "ffffff").groove([(-9, 0.52), (9, 0.52)], 0.02, 0.02).band(0.47, 0.40, "f9b8c6").band(0.35, 0.32, "f9b8c6")
    for s in (-1, 0, 1, 2):
        p.stamp("butterfly", s * shell.around / 4, -0.26, 0.20, "f48aa2")
    leg.shell(shell, p, cap_top="ffffff")
    m = part("Feet_ButterflyKicks", "Foot")
    def upper(p, t):
        p.band(0.7, -0.2, "fdf7fa")
        p.band(0.7, 0.47, DENIM)
        p.poly([(-0.60, -0.1), (0.60, -0.1), (0.34, 0.20), (-0.34, 0.20)], "f9b8c6")
        for s in (-1, 1):
            p.poly([(s * 0.18, 0.47), (s * 0.40, 0.47), (s * 0.66, 0.0), (s * 0.44, 0.10), (s * 0.24, 0.20)], SHELL)
            p.poly([(s * 0.62, 0.40), (s * 1.20, 0.30), (s * 1.02, 0.0), (s * 0.78, 0.0)], "c9d6ea")
            p.poly([(s * 1.20, 0.47), (s * 1.80, 0.47), (s * 1.80, 0.02), (s * 1.34, 0.02)], SHELL)
            p.groove([(s * 0.62, 0.40), (s * 0.80, 0.0)], 0.025, 0.02).groove([(s * 1.20, 0.47), (s * 1.34, 0.02)], 0.025, 0.02)
            p.stitches([(s * 1.26, 0.44), (s * 1.40, 0.04)], "ffffff")
            p.stamp("butterfly", s * 0.98, 0.20, 0.22, "7a8fd0")
        p.area(-0.16, 0.16, 0.7, 0.16, "ffffff")
    def under(p, t):
        p.band(0.3, -0.3, "fbeff4")
        for s in (-1, 1):
            p.poly([(s * 0.30, 0.3), (s * 0.75, 0.3), (s * 0.62, 0.02), (s * 0.40, 0.02)], "f9b8c6")
            p.dot(s * 1.40, 0.04, 0.12, DENIM, 0.9).dot(s * 1.40, 0.04, 0.07, "dce8f7", 0.9)
            p.poly([(s * 0.92, 0.14), (s * 1.22, 0.10), (s * 1.18, -0.02), (s * 0.90, 0.02)], "f597ad")
        p.band(-0.10, -0.3, DENIM).groove([(-9, -0.10), (9, -0.10)], 0.03, 0.025)
    sneaker(m, upper, under, tall=0.34, long=0.80, low=0.15, high=0.56, eyelet=SHELL, tongue=PETAL, tops=[0.22, 0.29, 0.36, 0.43], inside="fdfbfd")
    return [leg, m]


# After School -------------------------------------------------------------------------------------------------
OAT, NAVY = "ecd6b0", "232c4c"


def tie_stripes(p, points):
    """A tie painted along the middle of the front."""
    p.poly(points, NAVY)
    mask_top, low = max(y for _, y in points), min(y for _, y in points)
    for k in range(9):
        y = mask_top - 0.08 - k * 0.16
        if y - 0.1 < low + 0.12:
            break
        w = float(np.interp(y, [low + 0.12, mask_top], [0.115, 0.055]))
        p.line([(-w, y - 0.05), (w, y + 0.05)], 0.022, "dfe3f0")
        p.line([(-w, y - 0.09), (w, y + 0.01)], 0.012, "7f8cc0")


def outfit_oat_cardigan():
    m = part("Outfit_OatCardigan", "UpperTorso")
    shell = body(wide=1.12, deep=0.68, hem=0.20, bottom=-1.30)
    p = shell.paint(["f1dfbf", "e8d0a8"]).wrinkles(0.05, 0.4, 0.16, 71, lambda y, s: np.clip(np.abs(s) * 1.6 - 0.5, 0, 1)).knit(0.07, 0.05)
    p.poly([(-0.50, 0.9), (0.50, 0.9), (0.30, -0.45), (0.36, -1.5), (-0.36, -1.5), (-0.30, -0.45)], "fbfafc")
    for k in range(5):
        p.dot(0.0, 0.3 - k * 0.3, 0.02, "d5d2dc")
    for s in (-1, 1):
        edge = [(s * 0.55, 0.9), (s * 0.36, -0.42), (s * 0.42, -1.5)]
        p.line(edge, 0.17, "e3c99e").groove([(s * 0.47, 0.9), (s * 0.28, -0.42), (s * 0.34, -1.5)], 0.05, 0.05).groove([(s * 0.635, 0.9), (s * 0.445, -0.42), (s * 0.505, -1.5)], 0.025, 0.02)
        p.area(s * 0.62, s * 0.98, -0.52, -0.60, "e3c99e").groove([(s * 0.62, -0.60), (s * 0.98, -0.60)], 0.025, 0.02).groove([(s * 0.62, -0.60), (s * 0.62, -1.0), (s * 0.98, -1.0), (s * 0.98, -0.60)], 0.02, 0.02)
    p.band(-1.12, -1.5, "e3c99e").rib(-1.12, -1.5, 0.08, 0.025)
    p.poly([(-0.33, -1.1), (0.33, -1.1), (0.35, -1.5), (-0.35, -1.5)], "f1eff4")
    p.groove([(-9, -1.12), (9, -1.12)], 0.03, 0.03)
    tie_stripes(p, [(-0.05, 0.62), (0.05, 0.62), (0.125, -0.62), (0.0, -0.78), (-0.125, -0.62)])
    p.raise_(lambda q: q.poly([(-0.05, 0.62), (0.05, 0.62), (0.125, -0.62), (0.0, -0.78), (-0.125, -0.62)], "ffffff"), 0.03)
    m.shell(shell, p, cap_top="fbfafc", cap_bottom="d5ba8c")
    white, navy, wood = m.strip(["e6e3ea", "ffffff"]), m.strip([NAVY, "3b4774"]), m.strip(["9a744a", "d2ab78"])
    m.solid([(-0.10, 0.09), (0.10, 0.09), (0.065, -0.10), (-0.065, -0.10)], 0.09, shell.spot(0, 0.62, 0.0), navy, bevel=0.2)
    for s in (-1, 1):  # the collar
        path = [(s * 0.10, 0.70, -0.60), (s * 0.40, 0.88, -0.42), (s * 0.55, 0.93, 0.0), (s * 0.36, 0.95, 0.36), (0, 0.96, 0.44)]
        m.tube(path, 0.075, white, n=16, ring=7)
        m.solid(np.array([(0, 0.12), (0.30 * s, 0.17), (0.20 * s, -0.20), (0.03 * s, -0.02)]), 0.035, Place((s * 0.08, 0.66, -0.62), turn(x=16, y=-s * 14)), white, bevel=0.1)
    for k in range(4):
        m.button(shell.spot(0.40 + max(0, 0.02 * k), -0.36 - k * 0.24, 0.02), 0.085, wood, 0.035)
    a = part("Outfit_OatCardigan", "UpperArm")
    shell = upper_arm(0.57, 0.08)
    a.shell(shell, shell.paint(["f1dfbf", "ecd6b2"]).wrinkles(0.05, 0.3, 0.12, 72).knit(0.07, 0.05), cap_bottom="e3c99e")
    b = part("Outfit_OatCardigan", "LowerArm")
    shell = lower_arm(0.57, 0.17, 0.55, -0.20, 4.6, -0.62)
    p = shell.paint(["ecd6b2", "e6cda4"]).wrinkles(0.065, 0.22, 0.12, 73).knit(0.07, 0.05)
    p.band(-0.19, -0.8, "e3c99e").rib(-0.19, -0.8, 0.09, 0.03).groove([(-9, -0.19), (9, -0.19)], 0.03, 0.03)
    b.shell(shell, p, cap_top="ecd6b2", cap_bottom="cfb384")
    return [m, a, b]


def legs_plaid_pleats():
    m = part("Legs_PlaidPleats", "LowerTorso")
    def plaid(p, shell, hem):
        n = 11
        wide = shell.around / n
        for k in range(n):
            c = -shell.around / 2 + k * wide
            for off, w, color in ((0.10, 0.10, "3a4a80"), (0.10, 0.03, "dfe4f4"), (0.26, 0.02, "8f9cc8"), (0.42, 0.06, "161c34")):
                p.line([(c + off, 0.3), (c + off, hem - 0.1)], w, color)
        for k in range(4):
            y = 0.02 - k * 0.30
            p.line([(-9, y), (9, y)], 0.10, "3a4a80").line([(-9, y), (9, y)], 0.03, "dfe4f4").line([(-9, y - 0.13), (9, y - 0.13)], 0.02, "8f9cc8")
            for i in range(n):
                p.dot(-shell.around / 2 + i * wide + 0.10, y, 0.03, "ffffff")
    skirt(m, ["2c3660", "26305a", "222b50"], 22, 0.10, paint=plaid, waist="1c2340", inside="10152a")
    leg = part("Legs_PlaidPleats", "UpperLeg")
    shorts(leg, "1c2340")
    return [m, leg]


def feet_slouch_socks():
    leg = slouch("Feet_SlouchSocks", 0.36, 0.66, 0.19)
    m = part("Feet_SlouchSocks", "Foot")
    def upper(p, t):
        p.band(0.7, -0.2, "fbfafb")
        p.poly([(-0.60, -0.1), (0.60, -0.1), (0.36, 0.19), (-0.36, 0.19)], "eeedf1").groove([(-0.60, 0.0), (-0.36, 0.20), (0.36, 0.20), (0.60, 0.0)], 0.025, 0.02)
        for s in (-1, 1):
            for k in range(3):
                p.poly([(s * (0.64 + k * 0.17), 0.36), (s * (0.71 + k * 0.17), 0.36), (s * (0.90 + k * 0.17), 0.06), (s * (0.83 + k * 0.17), 0.06)], "5f6d92")
            p.poly([(s * 1.36, 0.42), (s * 1.80, 0.42), (s * 1.80, 0.26), (s * 1.44, 0.26)], "c7cde0")
            p.groove([(s * 0.22, 0.5), (s * 0.58, 0.05)], 0.025, 0.02).groove([(s * 1.30, 0.46), (s * 1.44, 0.02)], 0.025, 0.02)
            for k in range(4):
                p.dot(s * (0.30 + k * 0.05), 0.12 + (k % 2) * 0.05, 0.012, "c9c7d2")
        p.area(-0.16, 0.16, 0.7, 0.18, "f4f3f6")
    def under(p, t):
        p.band(0.3, -0.3, "f7f5f8")
        for s in (-1, 1):
            p.poly([(s * 0.55, 0.12), (s * 0.95, 0.06), (s * 0.90, -0.06), (s * 0.60, -0.04)], "d9dce8")
            p.poly([(s * 1.15, 0.16), (s * 1.75, 0.16), (s * 1.70, 0.02), (s * 1.22, 0.0)], "c7cde0")
        p.groove([(-9, -0.09), (9, -0.09)], 0.03, 0.03)
        for k in range(24):
            c = -t.around / 2 + k * t.around / 24
            p.groove([(c, -0.09), (c, -0.2)], 0.03, 0.03)
    sneaker(m, upper, under, tall=0.29, long=0.80, low=0.10, high=0.52, eyelet="c7cde0", tongue="eeedf1", inside="ffffff")
    return [leg, m]


def back_navy_pack():
    m = part("Back_NavyPack")
    straps(m, "1b2138", 0.19)
    shell = pack(0.94, 1.52, 0.46, -0.10, 0.50, 3.2)
    p = shell.paint(["2f3754", "1c2238", "171c30"]).wrinkles(0.05, 0.4, 0.14, 74).grain(0.05)
    p.groove([(-1.3, 0.20), (-0.6, 0.28), (0, 0.30), (0.6, 0.28), (1.3, 0.20)], 0.035, 0.03, True)
    p.groove([(-9, -0.46), (9, -0.46)], 0.03, 0.03).stitches([(-1.4, -0.50), (1.4, -0.50)], "4a5478")
    m.shell(shell, p, cap_top="2f3754", cap_bottom="121627")
    navy, dark, gold, pink, pale = m.strip(["232a44", "384266"], edge=0.12), m.strip(["171c30", "2b3350"], edge=0.12), m.strip(["9c7a42", "ecd09a"]), m.strip(["e2559c", "ff8cc4"], streaks=0.25), m.strip(["f7a8d0", "ffd9ec"])
    m.slab(shell.spot(0, 0.40, 0.0), 1.24, 0.44, 0.13, navy, 0.4, domed=0.03)
    m.slab(shell.spot(0, -0.16, 0.0), 1.20, 0.56, 0.13, dark, 0.35, domed=0.03)
    m.tube([shell.point(-0.52, 0.08, 0.16), shell.point(0, 0.115, 0.17), shell.point(0.52, 0.08, 0.16)], 0.016, gold, n=10, ring=5)
    for s in (-1, 1):
        m.tube([(s * 0.10, 0.60, 0.72), (s * 0.12, 0.76, 0.66), (s * 0.30, 0.76, 0.62), (s * 0.32, 0.58, 0.70)], 0.04, dark, n=12)
        m.slab(shell.spot(s * 0.21, 0.52, 0.12), 0.16, 0.20, 0.04, gold, 0.25)
    # Charms.
    ring = np.linspace(0, TAU, 21)
    hang = shell.spot(-0.44, -0.14, 0.16)
    m.slab(hang.on((0, 0.12, 0.0)), 0.10, 0.16, 0.05, gold, 0.3)
    m.tube(hang.points(np.column_stack([np.cos(ring) * 0.12, np.sin(ring) * 0.17 - 0.14, ring * 0 - 0.03])), 0.04, pink, n=26, ring=8)
    m.egg((0.10, 0.07, 0.09), hang.on((0, -0.31, -0.03)), m.flat("ffffff"), n=5)
    side = Place((-0.98, 0.10, 0.62), turn(y=130))
    for k in range(5):
        m.egg((0.05, 0.065, 0.04), side.on((0, 0.10 - k * 0.055, 0), z=k * 50), gold, n=4)
    m.egg((0.36,) * 3, side.on((0, -0.34, 0)), pink, n=10)
    for s in (-1, 1):
        m.egg((0.08, 0.22, 0.05), side.on((s * 0.06, -0.10, -0.02), z=-s * 14), pale, n=6)
    return [m]


def hand_street_ball():
    m = part("Hand_StreetBall")
    pink, blue, white = m.strip(["d83b86", "ff62a8", "ff7cba"]), m.strip(["1668c0", "2f8cec", "4aa2ff"]), m.strip(["dcd9e4", "ffffff"])
    r = 0.60
    ball = Place((0, -0.42, 0.18), turn(x=18, z=14, y=20))
    # Eight fields between two poles, each a little puffed up.
    n, k = 12, 8
    for side in range(k):
        v, uv, f = [], [], []
        for i in range(n + 1):
            e = math.pi * (0.02 + 0.96 * i / n) - math.pi / 2
            for j in range(7):
                t = j / 6
                bulge = 0.022 * (1 - (2 * t - 1) ** 6) * math.sin(math.pi * i / n) ** 0.3
                a = (side + 0.04 + 0.92 * t) * TAU / k + 0.42 * math.sin(e * 1.0) * (1 if side % 2 == 0 else 1)
                q = np.array([math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a)]) * (r + bulge)
                v.append(q); uv.append((i / n, t))
        for i in range(n):
            for j in range(6):
                p0 = i * 7 + j
                f += [(p0, p0 + 7, p0 + 8), (p0, p0 + 8, p0 + 1)]
        v, f = np.array(v), np.array(f)
        f = outward(v, f, np.zeros_like(v))
        m.add(ball.points(v), f, uv, pink if side % 2 == 0 else blue, normals(v, f) @ ball.r.T)
    m.egg((r * 2,) * 3, ball, white, n=16)
    for s in (-1, 1):
        m.egg((0.18, 0.05, 0.18), ball.on((0, s * r, 0)), white, n=6)
    star = np.array(STAMPS["star"][0])
    m.solid(star * 0.30, 0.03, ball.on((0, 0, 0), y=22.5 * 4 + 0).on((0, 0, -r - 0.02)), white, bevel=0.2)
    return [m]


# Snow Oni -----------------------------------------------------------------------------------------------------
JET, IVORY = "1b1a20", "f4f2f0"


def head_oni_set():
    m = part("Head_OniSet")
    black, shine, steel, red = m.strip(["121116", "35333d", "17161b"], edge=0.15), m.strip(["2a2831", "67636f", "17161b"], streaks=0.06), m.strip(["55525e", "a7a3b2"]), m.flat("e2556a")
    a = np.linspace(-0.05, math.pi + 0.05, 22)
    m.sheet(np.column_stack([np.cos(a) * 0.88, np.sin(a) * 0.86 + 0.02, a * 0 + 0.06]), np.column_stack([np.cos(a), np.sin(a), a * 0]), 0.12, black, 0.05)
    for s, size in ((-1, 1.0), (1, 0.62)):
        cup = Place((s * 0.82, 0.0, -0.02), turn(y=-s * 90))
        m.button(cup, 0.46 * (0.7 + 0.3 * size), steel, 0.10)
        m.solid(np.array([(-0.22, 0.24), (0.16, 0.28), (0.28, 0.02), (0.12, -0.26), (-0.20, -0.22), (-0.28, 0.02)]) * (0.8 + 0.25 * size), 0.17, cup.on((0, 0, -0.07)), black, bevel=0.2)
        m.solid(np.array([(-0.12, 0.13), (0.09, 0.15), (0.15, 0.0), (0.06, -0.14), (-0.11, -0.12), (-0.15, 0.0)]) * size, 0.05, cup.on((0, 0, -0.24)), steel, bevel=0.2)
        m.slab(cup.on((0.0, -0.02, -0.27)), 0.03, 0.18, 0.03, red, 0.4)
        big = [(s * 0.95, 0.16, -0.10), (s * 1.16, 0.34, -0.24), (s * 1.24, 0.62, -0.26), (s * 1.12, 0.90, -0.16), (s * 0.98, 1.14, -0.06)]
        path = np.array([0.95 * s, 0.16, -0.10]) + (np.array(big) - np.array([0.95 * s, 0.16, -0.10])) * size
        m.tube(path, lambda t: 0.15 * size * (1 - t) ** 0.8 + 0.010 * np.abs(np.sin(t * 24)) * (1 - t) + 0.004, shine, n=30, ring=9)
        if s < 0:
            m.tube([(s * 1.05, 0.22, -0.16), (s * 1.26, 0.20, -0.40), (s * 1.24, 0.34, -0.62)], lambda t: 0.09 * (1 - t) + 0.004, shine, n=14, ring=8)
            m.sheet([(s * 0.96, -0.16, -0.05), (s * 0.92, -0.42, -0.26), (s * 0.74, -0.46, -0.46)], [(s, 0, 0), (s, 0, -0.4), (s * 0.7, 0, -1)], 0.09, black, 0.05)
    for s in (-1, 1):  # red tassels at the ears
        m.cord([(s * 0.80, -0.22, -0.16), (s * 0.82, -0.40, -0.18)], 0.014, red, 4, 5)
        m.tassel(Place((s * 0.82, -0.42, -0.18)), 0.62, steel, m.strip(["c93a50", "ff8a98"]))
    return [m]


def face_ink_mask():
    m = part("Face_InkMask")
    shell = Shell([(-0.05, 0.635, 0.63, 0, 0, 2.1), (-0.17, 0.645, 0.665, 0, 0, 2.1), (-0.34, 0.60, 0.65, 0, 0, 2.2), (-0.54, 0.50, 0.55, 0, 0.0, 2.3)], 14, 40)
    p = shell.paint(["35333d", "211f27", "1b1a20"], density=150).grain(0.05)
    p.groove([(0, 0.2), (0, -0.7)], 0.03, 0.015).groove([(-0.62, 0.0), (-0.3, -0.12), (0, -0.16), (0.3, -0.12), (0.62, 0.0)], 0.03, 0.02, True).groove([(-0.60, -0.20), (0, -0.36), (0.60, -0.20)], 0.03, 0.02, True)
    p.line([(-0.9, 0.0), (-0.3, 0.03), (0, 0.05), (0.3, 0.03), (0.9, 0.0)], 0.03, "4a4752", True)
    for s in (-1, 1):
        p.stamp("cross", s * 0.44, -0.20, 0.16, "8d8a96")
    m.shell(shell, p, inside="121116", span=(-1.05, 1.05))
    cord = m.strip(["121116", "35333d"])
    for s in (-1, 1):
        for y in (-0.02, -0.38):
            m.cord([shell.point(s * 1.03, y, 0.0), (s * 0.66, y * 0.6 + 0.03, 0.08), (s * 0.62, 0.02, 0.20)], 0.018, cord, 8, 5)
    return [m]


def outfit_oni_cloak():
    m = part("Outfit_OniCloak", "UpperTorso")
    shell = body(wide=1.06, deep=0.62, waist=0.10, hem=0.02, bottom=-1.18)
    p = shell.paint(["fbf9f7", "efebe8", "e2ddda"]).wrinkles(0.05, 0.4, 0.14, 81, lambda y, s: (y > -0.2) * 1.0).grain(0.03)
    crossed(p, 0, 0.42, 0.06, 0.13, JET, 3, "8d8a96")
    p.groove([(0, 0.6), (0, 0.0)], 0.03, 0.03)
    for s in (-1, 1):
        p.line([(s * 0.85, 0.7), (s * 0.70, 0.2), (s * 0.40, -0.16)], 0.03, "c9c3c0", True)
    # Black armour under the chest.
    p.poly([(-9, -0.22), (-0.5, -0.16), (0, -0.02), (0.5, -0.16), (9, -0.22), (9, -1.4), (-9, -1.4)], "24222a")
    p.raise_(lambda q: q.poly([(-9, -0.22), (-0.5, -0.16), (0, -0.02), (0.5, -0.16), (9, -0.22), (9, -1.4), (-9, -1.4)], "ffffff"), 0.04)
    for y in (-0.40, -0.62, -0.84):
        p.groove([(-9, y), (-0.5, y + 0.03), (0, y + 0.10), (0.5, y + 0.03), (9, y)], 0.035, 0.035).line([(-0.9, y - 0.03), (-0.5, y - 0.005), (0, y + 0.065), (0.5, y - 0.005), (0.9, y - 0.03)], 0.015, "6a6674")
    b = shell.around / 2
    for s in (-1, 1):
        p.line([(b - s * 0.75, 0.10), (b + s * 0.75, -0.80)], 0.15, IVORY)
    p.line([(b - 0.9, -0.62), (b + 0.9, -0.62)], 0.15, IVORY)
    m.shell(shell, p, cap_top="24222a", cap_bottom=JET)
    black, plate, steel, white, cloth = m.strip(["121116", "3a3742", "17161b"], edge=0.15), m.strip(["35323d", "17161b"], streaks=0.06), m.strip(["55525e", "a7a3b2"]), m.strip(["e4dfdc", "ffffff", "e4dfdc"], edge=0.12), m.strip(["1b1a20", "35323d", "1b1a20"], streaks=0.08, edge=0.2)
    # A clawed crest on the chest.
    crest = shell.spot(0, -0.28, 0.03)
    m.solid([(0, 0.20), (-0.16, 0.10), (-0.30, 0.14), (-0.22, -0.04), (-0.12, -0.20), (0, -0.30), (0.12, -0.20), (0.22, -0.04), (0.30, 0.14), (0.16, 0.10)], 0.12, crest, plate, bevel=0.25, domed=0.03)
    for s in (-1, 1):
        for k in range(3):
            m.tube([crest.points([(s * (0.10 + k * 0.10), 0.08, -0.08)])[0], crest.points([(s * (0.14 + k * 0.13), 0.24 - k * 0.03, -0.14)])[0], crest.points([(s * (0.10 + k * 0.14), 0.38 - k * 0.07, -0.08)])[0]], lambda t: 0.045 * (1 - t) + 0.004, plate, n=8, ring=6)
        m.slab(shell.spot(s * 0.55, -0.44, 0.03, z=s * 14), 0.34, 0.20, 0.07, plate, 0.2, 0.2)
        m.slab(shell.spot(s * 0.50, -0.72, 0.03, z=s * 8), 0.32, 0.18, 0.07, plate, 0.2, 0.2)
        m.button(shell.spot(s * 0.66, -0.42, 0.09), 0.06, steel, 0.03)
    m.solid(np.array(STAMPS["star"][0]) * 0.16, 0.03, crest.on((0, -0.04, -0.15)), m.flat("e2556a"), bevel=0.2)
    # The scarf.
    ring = np.linspace(0, TAU, 25)
    for k, (r, y, thick) in enumerate(((0.66, 0.70, 0.15), (0.60, 0.86, 0.14), (0.52, 1.00, 0.10))):
        m.tube(np.column_stack([np.sin(ring) * r * 1.05, y + 0.05 * np.sin(ring * 2 + k * 2) - 0.05 * np.cos(ring), -np.cos(ring) * r * 0.92 + 0.02]), lambda t, q=thick: q * (1 + 0.14 * np.sin(t * TAU * 3 + k)), cloth, n=40, ring=9, squash=0.9)
    m.sheet([(0.30, 0.62, -0.74), (0.34, 0.34, -0.80), (0.30, 0.06, -0.78)], [(0, 0, -1)] * 3, [0.26, 0.30, 0.34], cloth, 0.04)
    for s in (-1, 1):
        m.cord([shell.point(s * 0.05, 0.10, 0.03), shell.point(s * 0.16, -0.02, 0.07), shell.point(s * 0.18, -0.16, 0.12)], 0.018, black, 8, 5)
    a = part("Outfit_OniCloak", "UpperArm")
    shell = upper_arm(0.56, 0.12)
    p = shell.paint(["f6f3f1", "ece7e4"]).wrinkles(0.055, 0.3, 0.12, 82).grain(0.03)
    p.band(0.50, 0.44, JET)
    for s in (-1, 1):
        q = s * shell.around / 4
        p.stamp("cross", q, 0.06, 0.42, JET).line([(q - 0.12, 0.24), (q - 0.16, 0.12), (q, 0.04), (q + 0.16, 0.12), (q + 0.12, 0.24)], 0.035, JET, True)
    a.shell(shell, p, cap_bottom="ddd7d3")
    b = part("Outfit_OniCloak", "LowerArm")
    shell = Shell([(0.58, 0.66, 0.67, 0, 0, 3), (0.34, 0.68, 0.70, 0, 0, 2.9), (0.14, 0.64, 0.65, 0, 0, 3), (0.08, 0.55, 0.55, 0, 0, 3.4), (-0.3, 0.54, 0.54, 0, 0, 3.6), (-0.56, 0.53, 0.53, 0, 0, 3.8)], 18, 30)
    p = shell.paint(["ece7e4", "ddd7d3"]).wrinkles(0.05, 0.22, 0.12, 83, lambda y, s: (y > 0.12) * 1.0).grain(0.03)
    p.band(0.11, -0.7, "24222a")
    for y in (-0.06, -0.24, -0.42):
        p.groove([(-9, y), (9, y)], 0.03, 0.03)
    b.shell(shell, p, cap_top="ece7e4", cap_bottom=JET)
    plate, steel = b.strip(["45414e", "1b1a20"], streaks=0.06), b.strip(["55525e", "a7a3b2"])
    for s in (-1, 1):
        for k in range(3):
            spot = shell.spot(s * shell.around / 4, 0.02 - k * 0.18, 0.0, x=-8)
            b.solid(np.array([(-0.26, 0.08), (0.26, 0.08), (0.22, -0.09), (0, -0.15), (-0.22, -0.09)]) * (1 - k * 0.08), 0.08, spot, plate, bevel=0.2)
        b.button(shell.spot(s * shell.around / 4, 0.02, 0.085), 0.06, steel, 0.02)
    c = glove("Outfit_OniCloak", ["2a2831", "17161b"], "4a4752")
    k_ = c.strip(["45414e", "1b1a20"])
    for s in (-1, 1):
        for x in (-0.33, -0.11, 0.11, 0.33):
            c.slab(Place((s * 0.51, 0.04, x), turn(y=-s * 90)), 0.17, 0.13, 0.05, k_, 0.3, 0.2)
    return [m, a, b, c]


def back_oni_cape():
    m = part("Back_OniCape")
    back = turn(y=180)
    # A long black panel behind the legs, the white cape over it, and a short black one on the shoulders.
    shell = Shell([(-0.85, 1.10, 0.62, 0, 0, 2.9), (-1.6, 1.28, 0.86, 0, 0, 2.7), (-3.55, 1.55, 1.25, 0, 0, 2.4)], 16, 44, Place((0, 0, -0.42), back))
    p = shell.paint(["2f3240", "1b1c24", "14151b"], density=90).wrinkles(0.04, 0.18, 1.2, 84).pleats(13, 0.14, -0.9, 0.5).grain(0.03)
    p.line([(-9, -3.42), (9, -3.42)], 0.03, "6a6674")
    m.shell(shell, p, inside="ece7e4", span=(-shell.around * 0.27, shell.around * 0.27), hem=lambda s: 0.08 * math.cos(s * 4))
    shell = Shell([(0.62, 1.00, 0.52, 0, 0, 2.8), (0.40, 1.42, 0.80, 0, 0, 2.7), (-0.5, 1.98, 0.96, 0, 0, 2.6), (-1.6, 2.20, 1.22, 0, 0, 2.5), (-2.7, 2.34, 1.46, 0, 0, 2.4)], 22, 48, Place((0, 0, -0.42), back))
    p = shell.paint(["fbf9f7", "f2eeeb", "e0dad6"], density=85).wrinkles(0.05, 0.2, 1.0, 85).pleats(9, 0.16, 0.2, 0.5).grain(0.025)
    p.line([(-9, -2.58), (9, -2.58)], 0.025, "b9b2ae")
    # The wearer's left arm is under the cape. Its picture runs the other way around, as it looks backwards.
    side = shell.around / 4
    for c in (side,):
        p.stamp("cross", c, -0.30, 0.60, JET).line([(c - 0.18, -0.02), (c - 0.26, -0.18), (c, -0.34), (c + 0.26, -0.18), (c + 0.18, -0.02)], 0.05, JET, True).dot(c, -0.12, 0.07, JET)
        p.line([(c - 0.4, 0.44), (c + 0.4, 0.44)], 0.05, JET)
    span = (-0.30, shell.around * 0.40)
    if shell.point(side, 0)[0] > 0:
        span = (-span[1], -span[0])
        p.image = p.image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    mid = (span[0] + span[1]) / 2
    m.shell(shell, p, inside="d5cec9", span=span, hem=lambda s: -0.55 * math.exp(-((s - mid * 0.55) / 0.7) ** 2) + 0.62 * ((s - mid) / (span[1] - mid)) ** 2)
    short = Shell([(0.86, 0.62, 0.42, 0, 0, 2.4), (0.72, 1.10, 0.66, 0, 0, 2.6), (0.30, 1.50, 0.92, 0, 0, 2.6), (-0.16, 1.62, 1.06, 0, 0, 2.5)], 12, 44, Place((0, 0, -0.42), back))
    p = short.paint(["35323d", "1b1a20"], density=100).wrinkles(0.04, 0.2, 0.4, 86).pleats(12, 0.10, 0.5, 0.5).grain(0.03)
    p.line([(-9, -0.08), (9, -0.08)], 0.02, "6a6674")
    m.shell(short, p, inside="121116", span=(-short.around * 0.30, short.around * 0.30), hem=lambda s: 0.06 * math.cos(s * 6))
    black, steel, dark = m.strip(["1b1a20", "35323d", "1b1a20"], edge=0.2, streaks=0.08), m.strip(["55525e", "a7a3b2"]), m.strip(["121116", "3a3742"])
    # The hood that hangs behind.
    m.tube([(0.62, 0.90, -0.42), (0.66, 0.80, 0.0), (0.38, 0.62, 0.32), (0, 0.52, 0.42), (-0.38, 0.62, 0.32), (-0.66, 0.80, 0.0), (-0.62, 0.90, -0.42)], lambda t: 0.13 + 0.10 * np.sin(t * math.pi), black, n=30, ring=9)
    lefts = Place((-1.30, 0.42, -1.12), turn(y=20))
    m.button(lefts, 0.20, steel, 0.05)
    m.cord(lefts.points([(0, -0.06, -0.03), (0.02, -0.24, -0.05), (0, -0.40, -0.04)]), 0.018, dark, 6, 5)
    m.tassel(lefts.on((0, -0.42, -0.04)), 0.85, steel, dark)
    return [m]


def legs_oni_wraps():
    m = part("Legs_OniWraps", "LowerTorso")
    shell = Shell([(0.26, 1.02, 0.58, 0, 0, 3.4), (0.0, 1.06, 0.62, 0, 0, 3.4), (-0.7, 1.16, 0.76, 0, 0, 3), (-1.42, 1.22, 0.88, 0, 0, 2.9)], 16, 52)
    p = shell.paint(["2c2a33", "1f1d25", "19181e"]).wrinkles(0.03, 0.2, 0.7, 87).grain(0.04)
    for c in (0.42, -0.42 + shell.around / 2):  # a sign of our own: a horned ring
        a = np.linspace(-2.4, 2.4, 20) + math.pi * 1.5
        p.line([(c + math.cos(k) * 0.24, -0.78 + math.sin(k) * 0.24) for k in a], 0.055, "77737f")
        for s in (-1, 1):
            p.line([(c + s * 0.17, -0.58), (c + s * 0.32, -0.44), (c + s * 0.26, -0.28)], 0.055, "77737f", True)
            p.line([(c + s * 0.10, -0.96), (c, -0.70), ], 0.045, "77737f")
        p.dot(c, -0.80, 0.055, "77737f")
        p.line([(c, -1.02), (c, -1.24)], 0.05, "77737f")
    p.band(-1.34, -1.37, "77737f")
    p.groove([(0.0, 0.0), (-0.05, -1.5)], 0.05, 0.05)
    m.shell(shell, p, cap_top=JET, inside="121116")
    white, plate, steel, ink = m.strip(["e4dfdc", "ffffff", "ece7e4"], edge=0.12), m.strip(["45414e", "1b1a20"], streaks=0.06), m.strip(["55525e", "a7a3b2"]), m.flat(JET)
    s = np.linspace(-shell.around / 2, shell.around / 2, 44)
    m.sheet([shell.point(k, 0.16 + 0.03 * math.sin(k * 2), 0.03) for k in s], [-shell.spot(k, 0.16).r[:, 2] for k in s], 0.16, white, 0.04)
    knot = shell.spot(0.10, 0.12, 0.05)
    m.egg((0.26, 0.20, 0.14), knot, white, n=8)
    for k, (x, long, w) in enumerate(((-0.20, 0.95, 0.22), (0.12, 1.30, 0.24), (0.40, 0.80, 0.20))):
        m.ribbon(knot.points([(0, 0, -0.02), (-x * 0.6, -long * 0.35, -0.16), (-x * 0.8, -long * 0.7, -0.20), (-x * 1.2, -long, -0.24)]), w, white, face=knot.r @ np.array([0, 0, -1]), roll=18, n=14)
    tag = knot.on((0.36, -0.55, -0.10))
    m.slab(tag, 0.13, 0.50, 0.03, white, 0.1)
    for k in range(4):
        m.slab(tag.on((0, 0.15 - k * 0.10, -0.028)), 0.07 - (k % 2) * 0.03, 0.03, 0.01, ink, 0.1)
    for w in (-1, 1):
        for k in range(2):
            m.solid(np.array([(-0.24, 0.16), (0.24, 0.16), (0.20, -0.12), (0, -0.22), (-0.20, -0.12)]), 0.09, shell.spot(w * (0.86 + 0.06 * k), -0.02 - k * 0.26, 0.02, z=w * 6), plate, bevel=0.2)
        m.button(shell.spot(w * 0.86, 0.02, 0.10), 0.07, steel, 0.03)
    leg = part("Legs_OniWraps", "UpperLeg")
    shell = Shell([(0.60, 0.52, 0.52, 0, 0, 5), (0, 0.535, 0.535, 0, 0, 5), (-0.62, 0.53, 0.53, 0, 0, 4.8)], 6, 26)
    p = shell.paint(["24222a", "1b1a20"]).wrinkles(0.02, 0.3, 0.2, 88).grain(0.04)
    leg.shell(shell, p, cap_bottom=JET)
    return [m, leg]


def feet_oni_greaves():
    leg = part("Feet_OniGreaves", "LowerLeg")
    shell = Shell([(0.62, 0.54, 0.54, 0, 0, 4.4), (0.3, 0.56, 0.57, 0, 0, 3.8), (-0.2, 0.55, 0.57, 0, 0.01, 3.4), (-0.62, 0.50, 0.50, 0, 0, 3.4)], 14, 30)
    p = shell.paint(["2a2831", "1b1a20"]).wrinkles(0.02, 0.3, 0.12, 89).grain(0.04)
    for y in (0.06, -0.34):
        p.band(y, y - 0.10, "121116").groove([(-9, y), (9, y)], 0.02, 0.02).groove([(-9, y - 0.10), (9, y - 0.10)], 0.02, 0.02)
    leg.shell(shell, p, cap_top=JET)
    plate, dark, steel = leg.strip(["55515e", "24222a"], streaks=0.07), leg.strip(["35323d", "17161b"], streaks=0.06), leg.strip(["55525e", "a7a3b2"])
    knee = shell.spot(0, 0.48, 0.0)
    leg.solid(np.array([(-0.28, 0.14), (-0.16, 0.24), (0.16, 0.24), (0.28, 0.14), (0.20, -0.14), (0, -0.24), (-0.20, -0.14)]), 0.16, knee, plate, bevel=0.28, domed=0.03)
    leg.button(knee.on((0, 0.0, -0.17)), 0.12, steel, 0.03)
    leg.solid(np.array([(-0.24, 0.20), (0.24, 0.20), (0.28, 0.02), (0.18, -0.34), (0, -0.44), (-0.18, -0.34), (-0.28, 0.02)]), 0.11, shell.spot(0, 0.02, 0.0), dark, bevel=0.22, domed=0.04)
    leg.solid(np.array([(-0.05, 0.16), (0.05, 0.16), (0.03, -0.30), (-0.03, -0.30)]), 0.03, shell.spot(0, 0.02, 0.13), steel, bevel=0.2)
    for s in (-1, 1):
        side = s * shell.around / 4
        leg.solid(np.array([(-0.20, 0.18), (0.20, 0.18), (0.16, -0.24), (0, -0.32), (-0.16, -0.24)]), 0.08, shell.spot(side, 0.26, 0.0), dark, bevel=0.22)
        for y in (0.01, -0.39):
            leg.slab(shell.spot(side * 0.80, y, 0.01), 0.14, 0.14, 0.04, steel, 0.25)
    m = part("Feet_OniGreaves", "Foot")
    base = sole(-0.16, 0.16, 0.74, 0.51)
    m.shell(base, base.paint("17161b", density=80).groove([(-9, -0.08), (9, -0.08)], 0.03, 0.03), cap_top=JET, cap_bottom="0f0e12")
    top = shoe(-0.02, 0.50, 0.72, 0.50, ankle=0.53)
    p = top.paint(["2c2a33", "17161b"]).wrinkles(0.02, 0.4, 0.1, 90)
    m.shell(top, p, cap_top=JET)
    plate, dark, steel = m.strip(["55515e", "24222a"], streaks=0.07), m.strip(["121116", "35323d", "121116"], edge=0.15), m.strip(["55525e", "a7a3b2"])
    for k, (y, w) in enumerate(((0.10, 0.62), (0.19, 0.56), (0.28, 0.48))):
        m.solid(np.array([(-w / 2, 0.05), (w / 2, 0.05), (w / 2 - 0.05, -0.07), (0, -0.13), (-w / 2 + 0.05, -0.07)]), 0.07, top.spot(0, y, 0.0), plate, bevel=0.22)
    for y in (0.36, 0.20):
        m.strap(top, [(-1.05, y - 0.14), (-0.45, y), (0, y + 0.05), (0.45, y), (1.05, y - 0.14)], 0.09, dark, 0.025, 0.045)
        for s in (-1, 1):
            m.slab(top.spot(s * 0.46, y, 0.06), 0.12, 0.12, 0.035, steel, 0.25)
    return [leg, m]


ALL = [head_sugar_ears, outfit_sugar_puff, legs_sugar_pleats, feet_sugar_stripes, back_bunny_pack, hand_sugar_satchel,
    head_paw_clip, outfit_paw_hoodie, legs_ink_pleats, feet_paw_runners, back_cat_bag,
    head_blossom_pin, outfit_blossom, legs_blossom_pleats, feet_blossom_boots, back_blossom_train,
    head_neon_cat, outfit_neon_bomber, legs_neon_shorts, feet_neon_boots, back_neon_guitar, hand_neon_phone,
    head_ram_horns, outfit_gothic_lace, legs_gothic_ruffle, feet_gothic_janes, back_lamb_tail,
    neck_pink_phones, outfit_rose_cardigan, legs_denim_pleats, feet_butterfly_kicks,
    outfit_oat_cardigan, legs_plaid_pleats, feet_slouch_socks, back_navy_pack, hand_street_ball,
    head_oni_set, face_ink_mask, outfit_oni_cloak, back_oni_cape, legs_oni_wraps, feet_oni_greaves]
