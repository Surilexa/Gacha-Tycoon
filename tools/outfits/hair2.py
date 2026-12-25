"""More hairstyles, on the same head and with the same tools as hair.py."""
import math
import numpy as np
from kit import *
import hair
from hair import Hair, on, over, fit, hang, back, MIDDLE, smooth

BLACK = ["0d0c10", "1b191f", "3a363f", "201d25", "29262f", "4a4551", "353039"]


# -- parts that many of them share ------------------------------------------------------------------
def mop(h, low=-52, side=-24, rows=3, count=14, lift=0.24, flick=0.20, width=0.33, wisps=1, bands=None, wild=1.0, first=48, crown=(180, 84), thick=0.40):
    """Short to neck long hair in layers, the lowest first. Every layer covers the roots of the one below it."""
    for row in range(rows):
        up = row / max(1, rows - 1)
        for i in range(count):
            a = first + (i + (row % 2) * 0.5) * (360 - 2 * first) / (count - 0.5)
            away = abs(a - 180)
            end = float(np.interp(away, [0, 60, 100, 180 - first + 1], [low, low, side, side + 8])) + up * float(np.interp(away, [0, 100], [46, 24])) + h.rng.uniform(-9, 9) * wild
            way, j = (1 if (i + row) % 2 else -1), h.rng.uniform(-8, 8) * wild
            near, tall = lift * (0.42 + 0.58 * up), crown[1] - end
            pts = [on(crown[0] + (a - crown[0]) * 0.35, crown[1], 0.04 + up * 0.03)]
            pts += [on(a + j * t, crown[1] - tall * t, near * f) for t, f in ((0.30, 0.80), (0.55, 1.0), (0.78, 1.0))]
            pts += [on(a + j + way * 5, end, near + flick * 0.55), on(a + j + way * 10, end - 2 + flick * 8, near + flick * 1.35)]
            h.tuft(pts, width * h.rng.uniform(0.75, 1.15), wisps, 0.11, h.pick_bands(a, up, bands), n=16, ring=6, root=0.35, full=0.5, thick=thick, taper=1.25)


def _pick_bands(self, a, up, bands):
    return bands(a if a <= 180 else a - 360, up) if callable(bands) else bands


Hair.pick_bands = _pick_bands


def bob(h, low=-0.62, flare=0.80, count=14, width=0.36, curl=0.0, bands=None, first=62, wave=0.03, wisps=2, crown=0.5, inner=None, push=0.0, layers=1):
    """Hair that falls straight from the crown and ends around the chin or the shoulders."""
    for i in range(11):
        a = 78 + i * 20.4
        h.lock([on(a, 10, 0.02), on(a, -22, 0.06), on(a + 4, -45, 0.10), on(a + 7, -58, 0.05)], 0.34, h.pick(inner), n=8, ring=6, root=0.9)
    for layer in range(layers):
        for i in range(count):
            a = first + (i + layer * 0.5) * (360 - 2 * first) / (count - 1 + layer * 0.5)
            end = low + layer * 0.26 + (i % 3) * 0.04
            pts = over((180 - (180 - a) * crown, 86), (a, 8, 0.10 + layer * 0.03), 5, 0.03) + hang(a, -0.05, end, 4, flare=flare + layer * 0.04, wave=wave, phase=i, curl=curl * (1 if i % 2 else -1), start=0.78 + layer * 0.03, push=push)
            h.tuft(pts, width, wisps, 0.09, h.pick_bands(a if a <= 180 else a - 360, 0.5, bands), n=17 if curl else 14, ring=6, full=0.55, thick=0.36, taper=2)


def off(points, by):
    """Moves hanging hair away from the back, so that layers do not cut through each other."""
    return [np.array(p, float) + np.array([0, 0, by * smooth((0.10 - p[1]) / 0.5)]) * (1 if p[2] > -0.2 else -0.5) for p in points]


def fall(h, long=-2.0, flare=1.15, wave=0.15, turns=1.6, curl=0.20, count=11, width=0.38, bands=None, under=None, first=96, top=6, uneven=0.12, wisps=2, sheet=True):
    """Long hair behind: broad locks close to the back, and wavy ones over them."""
    if sheet:
        for i in range(6):
            a = 112 + i * 27
            h.lock([on(a, 20, -0.04)] + hang(a, -0.1, long + 0.12, 4, flare=flare * 0.72, start=0.62), 0.62, h.bands[1] if under is None else under, n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(count + 1):  # calm ones that leave no gaps
        a = first + (i - 0.5) * (360 - 2 * first) / (count - 1)
        h.lock(over((180, 86), (a, top, 0.05), 4, 0.02) + off(hang(a, -0.15, long + 0.10 + uneven * (i % 2), 5, flare=flare * 0.84, wave=wave * 0.3, turns=turns, phase=i, start=0.72), 0.07), width * 1.15, h.pick(h.pick_bands(a if a <= 180 else a - 360, 0, bands)), n=15, ring=6, full=0.5, thick=0.28, taper=2)
    for i in range(count):
        a = first + i * (360 - 2 * first) / (count - 1)
        h.tuft(over((180, 87), (a, top, 0.10), 4, 0.03) + off(hang(a, -0.15, long - uneven * (i % 3), 8, flare=flare, start=0.82, wave=wave, turns=turns, phase=(i // 2) * 1.7, curl=curl * (1 if i % 2 else -1)), 0.17 + 0.05 * (i % 2)), width, wisps, 0.13, h.pick_bands(a if a <= 180 else a - 360, 0.5, bands), n=22, ring=6, full=0.5, taper=2)


def shoulders(h, long=-1.8, wave=0.09, count=2, width=0.27, bands=None, x=0.62, curl=0.12, start=8):
    """Locks from the parting that fall in front of both shoulders."""
    for s in (-1, 1):
        for k in range(count):
            w = 1 if k % 2 == 0 else -1
            at, z = x + k * 0.17, -0.76 - (k % 2) * 0.08
            down = np.linspace(-0.72, long + k * 0.12, 5)
            pts = over((s * (start + k * 5), 87), (s * (54 + k * 14), 12 - k * 4, 0.11), 4, 0.04) + [(s * 0.80, -0.30, -0.42 + k * 0.05)]
            pts += [fit((s * (at + wave * w * (1 if i % 2 == 0 else -1) + 0.03 * i), y, z)) for i, y in enumerate(down)] + [(s * (at + 0.14 + curl), long + k * 0.12 - 0.08 + curl * 0.6, z - 0.05)]
            h.tuft(pts, width, 1, 0.09, h.pick_bands(s * 60, 0.5, bands), n=24, ring=6, full=0.5)


def frame(h, y=-0.62, width=0.24, bands=None, start=14, wide=0.72, wisps=1):
    """One lock in front of each ear."""
    for s in (-1, 1):
        h.tuft(over((s * start, 86), (s * 60, 12, 0.12), 4, 0.04) + [(s * 0.76, -0.16, -0.44), (s * wide, y * 0.72, -0.50), (s * (wide - 0.12), y, -0.58)], width, wisps, 0.06, h.pick_bands(s * 60, 0.5, bands), n=16, ring=6, full=0.5)


def blunt(h, low=9, reach=40, count=13, width=0.2, bands=None, bend=0.45):
    """A fringe cut in a straight line."""
    for k in range(count):
        a = -reach + k * 2 * reach / (count - 1)
        h.lock(over((a * bend, 86), (a, low, 0.05), 5, 0.06, 0.05) + [on(a, low - 6 - (k % 2) * 2, 0.05)], width, h.pick(h.pick_bands(a, 1, bands)), n=10, ring=6, tip=0.55, taper=4, root=0.5, full=0.4)


def points(h, spots, width=0.27, bands=None, arch=0.09, lift=0.05):
    """A fringe in pointed locks, each (from angle, to angle, down to)."""
    for k, (a, b, low) in enumerate(spots):
        if abs(b) < 34:  # the eyes stay free
            low = 8 + (low + 16) * 0.42
        h.fringe([(a, b, low)], width, h.pick_bands(b, 1, bands), arch=arch, lift=lift + (k % 2) * 0.035)


def parted(h, count=4, width=0.3, low=4, bands=None, at=0, lift=0.20, wide=74):
    """Two halves that sweep away from a parting."""
    for s in (-1, 1):
        for k in range(count):
            share = k / max(1, count - 1)
            end = 26 + share * (wide - 26)
            b = h.pick(h.pick_bands(s * end, 1, bands))
            h.lock([on(at + s * 1, 84 - k * 3, 0.05), on(at + s * (10 + share * 14), 66 - share * 4, lift), on(at + s * (end * 0.72), 40 - share * 6, lift * 0.95), on(at * 0.5 + s * end, 14 - share * 8, lift * 0.7), on(s * (end + 6), low - share * 14, lift * 0.7 + 0.03), on(s * (end + 13), low - 8 - share * 14, lift + 0.08)], width, b, n=16, ring=6, full=0.45, thick=0.36, taper=1.5)


def antenna(h, start=(0.02, 0.74, 0.02), size=1.0, side=1, band=None):
    """A single lock that stands up from the crown."""
    s, begin = np.array(start) + (0, 0.06, 0), len(h.v)
    h.lock([s, s + np.array([0.02 * side, 0.22, -0.02]) * size, s + np.array([0.16 * side, 0.42, -0.05]) * size, s + np.array([0.38 * side, 0.50, -0.06]) * size, s + np.array([0.56 * side, 0.42, -0.06]) * size], 0.12 * size, band or h.pick(), n=14, ring=6, thick=0.8, root=0.8, core=s + (0.2 * side, 0.05, 0))
    h.firm.append((begin, len(h.v)))


def ears(h, fur, inner, at=0.46, tall=0.58, wide=0.48, lean=20):
    hair.ears(h, fur, inner, at, tall, wide, lean)


def floppy(h, fur, tip, at=0.60):
    """Dog ears that hang down."""
    begin = len(h.v)
    shape = np.array([(-0.17, 0.02), (-0.05, 0.13), (0.12, 0.12), (0.24, -0.02), (0.27, -0.22), (0.20, -0.44), (0.07, -0.56), (-0.07, -0.50), (-0.16, -0.30), (-0.19, -0.12), (-0.17, 0.02)])
    shape = curve(np.column_stack([shape, shape[:, 0] * 0]), 30)[:-1, :2]
    for s in (-1, 1):
        root = Place((s * 0.60, 0.92, -0.66), turn(y=-s * 34, z=s * 16))
        h.solid(shape * [s, 1] * 1.05, 0.16, root.on((0, 0, 0), x=-10), fur, bevel=0.45, domed=0.05)
        h.solid(shape * [s, 1] * 0.55 + [s * 0.02, -0.16], 0.05, root.on((0, 0, -0.10), x=-10), tip, bevel=0.45, domed=0.03)
        for k in range(5):  # hair falls over where it grows
            h.lock(root.points([(s * (-0.20 + k * 0.10), 0.18, 0.14), (s * (-0.18 + k * 0.10), 0.17, -0.06), (s * (-0.16 + k * 0.10), 0.02 - (k % 2) * 0.06, -0.15)]), 0.15, h.pick(), n=8, ring=5, core=root.at, thick=0.4)
    h.firm.append((begin, len(h.v)))


def crystal(h, place, tall, stone, gold):
    h.gem(place, tall, tall * 0.55, tall * 0.35, stone, gold)


# -- the pictures one by one ------------------------------------------------------------------------
def raven_spikes():
    h = Hair("RavenSpikes", BLACK, seed=31, gloss=0.30, streaks=0.12)
    h.scalp(back(-50, -6, 34), h.bands[1])
    mop(h, -50, -20, rows=4, count=14, lift=0.22, flick=0.16, width=0.33, wisps=1, wild=1.2)
    points(h, [(34, -50, 6), (30, -38, -4), (26, -26, 4), (22, -13, -6), (18, 0, 0), (24, 14, -8), (30, 28, -2), (36, 42, -10)], 0.27, arch=0.16, lift=0.09)
    points(h, [(30, -34, 18), (26, -12, 14), (22, 10, 12), (32, 32, 14)], 0.24, arch=0.20, lift=0.13)
    for s in (-1, 1):
        h.tuft([on(s * 40, 70, 0.08), on(s * 66, 34, 0.24), on(s * 74, 4, 0.22), on(s * 78, -18, 0.20), on(s * 84, -30, 0.36)], 0.28, 2, 0.09, n=14, ring=6)
        for k in range(3):  # points that lift off at the sides
            h.lock([on(s * (70 + k * 24), 34 - k * 4, 0.18), on(s * (76 + k * 24), 10 - k * 6, 0.28), on(s * (84 + k * 24), 2 - k * 7, 0.44), on(s * (92 + k * 24), 5 - k * 6, 0.60)], 0.17, h.pick(), n=11, ring=6, taper=1.3)
    for k in range(5):  # and at the crown
        a = 120 + k * 32
        h.lock([on(170, 80, 0.04), on(a, 76, 0.18), on(a, 58, 0.32), on(a + 6, 48, 0.46), on(a + 12, 46, 0.56)], 0.2, h.pick(), n=12, ring=6, taper=1.3)
    h.strays(12, 0.09)
    return h


def copper_sweep():
    h = Hair("CopperSweep", ["7a360d", "a9541a", "e08a35", "c06a22", "cf7a2c", "f0a350", "d98436"], seed=32, gloss=0.34)
    h.scalp(back(-46, -14, 46), h.bands[1])
    for row in range(3):  # combed back and down in long smooth locks
        for i in range(13):
            a = 62 + i * 19.7
            top, end = 80, -48 + row * 22 + h.rng.uniform(-9, 9)
            c = 180 + (a - 180) * 0.90
            out = 0.09 + row * 0.055
            h.lock([on(150 + (a - 150) * 0.4, top, 0.05), on(a - 6, 50, out), on(a - 2, 18, out + 0.02), on((a + c) / 2, (18 + end) / 2, out), on(c, end, out - 0.02), on(c + 4, end - 8, out + 0.04)], 0.38, h.pick(), n=12, ring=7, root=0.4, full=0.45, thick=0.36, taper=1.5)
    for i in range(11):  # the wave: up from the forehead, over the head to the wearer's right
        a = -48 + i * 9.5
        z = i / 10
        h.tuft([on(a, 40 + 6 * math.sin(z * 3), 0.05), on(a + 6, 58, 0.34 + 0.08 * math.sin(z * 3)), on(a + 34, 76 - z * 8, 0.42 - z * 0.06), on(a + 72, 56 - z * 12, 0.34), on(a + 92, 30 - z * 14, 0.28), on(a + 100, 14 - z * 12, 0.34)], 0.42, 1, 0.10, n=18, ring=7, full=0.42, thick=0.40, taper=1.5)
    for i in range(8):  # behind the wave
        a = 200 + i * 13
        h.tuft([on(a + 30, 74, 0.10), on(150, 82, 0.36), on(124 + i * 7, 60, 0.36), on(120 + i * 9, 30, 0.26), on(122 + i * 9, 6 - (i % 2) * 8, 0.24)], 0.40, 1, 0.10, n=15, ring=6, full=0.45, taper=1.5)
    h.lock([on(-60, 46, 0.12), on(-74, 58, 0.34), (-0.98, 0.76, 0.0), (-1.20, 0.84, 0.0), (-1.30, 1.04, 0.0), (-1.20, 1.18, 0.0)], 0.27, h.pick(), n=17, ring=7, taper=1.2)
    h.lock([on(-70, 30, 0.12), on(-86, 40, 0.30), (-1.10, 0.52, 0.06), (-1.26, 0.60, 0.06), (-1.34, 0.76, 0.06)], 0.2, h.pick(), n=14, ring=6, taper=1.2)
    for s in (-1, 1):
        for k in range(3):  # sideburns in points
            h.lock([on(s * (52 + k * 13), 40 - k * 4, 0.05), on(s * (58 + k * 13), 14, 0.14), on(s * (60 + k * 13), -14, 0.12), on(s * (60 + k * 13), -36 + k * 6, 0.08)], 0.23, h.pick(), n=11, ring=6, full=0.4)
    h.strays(10, 0.08)
    return h


def wild_tail():
    h = Hair("WildTail", ["12100f", "231f1c", "4a433b", "2b2622", "37312b", "645a4e", "3f3831"], seed=33, gloss=0.26, streaks=0.18)
    leather, metal = h.strip(["2a1c14", "5a3d2a", "2a1c14"], edge=0.2), h.strip(["7d7f88", "e8ebf2"])
    h.scalp(back(-46), h.bands[1])
    tie = np.array([0.34, 0.80, 0.18])
    for i in range(16):  # pulled up loosely
        a = 62 + i * 16.3
        low = -42 + abs(i - 7) * 2.4
        h.tuft([on(a, low, 0.03), on(a + (60 - a) * 0.12, low + 34, 0.10), on(a + (60 - a) * 0.45, 48, 0.14), on(a + (62 - a) * 0.75, 64, 0.14), tie], 0.29, 1, 0.07, n=14, ring=6, root=0.12, full=0.4, tip=0.45, thick=0.34)
    h.tube([tie + (-0.06, -0.10, 0.0), tie + (0.02, 0.03, 0.0), tie + (0.08, 0.16, 0.0)], 0.15, leather, n=6, ring=12)
    way = [tie, tie + (0.16, 0.34, 0.06), (0.92, 0.92, 0.30), (1.16, 0.32, 0.52), (1.10, -0.44, 0.84), (1.04, -1.14, 0.98), (1.10, -1.84, 1.00), (0.98, -2.44, 1.02)]
    h.ponytail(way, 0.25, 12, wave=0.10, waves=2.2, curl=0.12, loose=2.2)
    with h.tail(way):
        for k in range(8):  # strands that break out of it
            i = 1 + k % 5
            p = np.array(way[i])
            s = 1 if k % 2 else -1
            h.lock([p, p + (s * 0.22, -0.10, 0.05), p + (s * 0.40, -0.44, 0.02), p + (s * 0.42, -0.78, 0.0), p + (s * 0.62, -0.98, 0.0)], 0.13, h.pick(), n=15, ring=5, core=p + (0, -0.4, 0), taper=1.3)
        h.plait([np.array(p) + (-0.05, 0.0, -0.26) for p in way[1:7]], 0.17, None, 13)
        p = np.array(way[6]) + (-0.05, 0.0, -0.26)
        h.tube([p + (0, 0.04, 0), p + (0, -0.06, 0)], 0.062, metal, n=3, ring=9)
    for k in range(9):  # the tuft over the tie
        a = k * 40
        d = np.array([math.sin(math.radians(a)), 0, -math.cos(math.radians(a))])
        h.lock([tie + (0.03, 0.10, 0), tie + d * 0.10 + (0.04, 0.32, 0), tie + d * 0.26 + (0.06, 0.52 + (k % 3) * 0.07, 0), tie + d * 0.44 + (0.08, 0.54 + (k % 3) * 0.10, 0)], 0.15, h.pick(), n=11, ring=5, core=tie, taper=1.2)
    points(h, [(-10, -46, 0), (-4, -34, 14), (0, -22, 0), (6, -9, 13), (10, 4, -4), (14, 17, 11), (18, 30, -4), (22, 43, 8)], 0.23, arch=0.12, lift=0.08)
    for s in (-1, 1):
        h.tuft(over((s * 22, 82), (s * 62, 12, 0.16), 4, 0.06) + [(s * 0.86, -0.16, -0.44), (s * 0.74, -0.54, -0.66), (s * 0.88, -0.92, -0.78), (s * 0.70, -1.34, -0.80), (s * 0.84, -1.72, -0.82), (s * 0.96, -1.80, -0.86)], 0.22, 3, 0.12, n=24, ring=6, taper=1.6)
        for k in range(3):
            h.lock([on(s * (50 + k * 26), 60, 0.10), on(s * (66 + k * 24), 36, 0.26), on(s * (76 + k * 24), 14, 0.42), on(s * (84 + k * 24), 6, 0.60)], 0.13, h.pick(), n=12, ring=5, taper=1.2)
    h.strays(30, 0.16)
    return h


def moon_braids():
    h = Hair("MoonBraids", ["b9b2d6", "dcd6ee", "ffffff", "f3effb", "f7f4fd", "e4dcf8", "c9bdf0"], seed=34, gloss=0.26, streaks=0.10)
    gold, stone = h.strip(["9aa3bd", "f2f5ff"]), h.strip(["7c8cd8", "e4eaff"])
    h.scalp(back(-52))
    fall(h, -2.55, 1.24, 0.13, 1.7, 0.24, count=13, width=0.36)
    # Two braids meet behind, over the long hair.
    h.plait([on(50, 48, 0.12), on(92, 34, 0.17), on(136, 24, 0.20), on(180, 20, 0.21), on(224, 24, 0.20), on(268, 34, 0.17), on(310, 48, 0.12)], 0.30, None, 13)
    h.gem(Place(on(180, 18, 0.34), turn(y=180)), 0.26, 0.22, 0.09, stone, gold)
    parted(h, 4, 0.28, 2, lift=0.18)
    for s in (-1, 1):
        way = [on(s * 58, 24, 0.14), (s * 0.84, -0.10, -0.46), fit((s * 0.74, -0.62, -0.76)), (s * 0.72, -1.02, -0.84), (s * 0.74, -1.42, -0.86)]
        h.plait(way, 0.29, None, 9)
        h.tube([(s * 0.74, -1.40, -0.87), (s * 0.74, -1.52, -0.87)], 0.115, gold, n=3, ring=10)
        h.gem(Place((s * 0.74, -1.46, -1.00)), 0.14, 0.12, 0.05, stone, gold)
        for k in range(4):
            x = (k - 1.5) * 0.09
            h.lock([(s * 0.74, -1.48, -0.86), (s * 0.74 + x, -1.70, -0.90), (s * 0.74 + x * 1.7, -1.92, -0.88), (s * 0.74 + x * 2.6, -2.04, -0.92)], 0.15, h.pick(), n=9, ring=6)
        for k in range(2):  # small star clips
            spot = Place(on(s * (56 + k * 10), 40 - k * 14, 0.24))
            look = unit(spot.at - MIDDLE)
            across = unit(np.cross([0, 1, 0], -look))
            spot.r = np.stack([across, np.cross(-look, across), -look], 1)
            star = np.array([(math.sin(i * TAU / 8) * (0.11 if i % 2 == 0 else 0.035), math.cos(i * TAU / 8) * (0.15 if i % 4 == 0 else 0.11 if i % 2 == 0 else 0.035)) for i in range(8)])
            h.solid(star, 0.045, spot, gold, bevel=0.3)
        h.tuft([on(s * 86, 30, 0.10), (s * 0.98, -0.06, 0.06), (s * 1.10, -0.50, 0.30), (s * 1.26, -1.00, 0.62), (s * 1.18, -1.50, 0.80), (s * 1.42, -1.92, 0.86), (s * 1.62, -2.02, 0.9)], 0.26, 2, 0.12, n=22, ring=6)
    h.strays(22)
    return h


def hime_veil():
    h = Hair("HimeVeil", ["0f0f13", "1d1c22", "45434d", "25232b", "302e37", "5e5b68", "8d8996"], seed=35, gloss=0.44, streaks=0.16)
    h.scalp(back(-52), h.bands[1])
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, -0.04)] + hang(a, -0.1, -2.55, 4, flare=0.94, start=0.62), 0.66, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(16):  # straight down, and turned in at the ends
        a = 92 + i * 11.7
        g = math.radians(a)
        out = np.array([math.sin(g), 0, -math.cos(g)])
        pts = over((180 + (a - 180) * 0.25, 88), (a, 8, 0.11), 5, 0.03) + off(hang(a, -0.2, -2.42, 6, flare=1.26, start=0.82), 0.08 + 0.05 * (i % 2))
        end = pts[-1]
        h.tuft(pts + [end + out * 0.04 + (0, -0.16, 0), end - out * 0.06 + (0, -0.28, 0), end - out * 0.20 + (0, -0.30, 0)], 0.36, 2, 0.06, n=22, ring=6, full=0.6, taper=3.2, tip=0.15)
    blunt(h, 6, 42, 14, 0.19)
    for s in (-1, 1):  # side locks cut at the chin, and long ones behind them
        for k in range(4):
            a = 46 + k * 11
            h.lock(over((s * (10 + k * 4), 86), (s * a, 14, 0.12), 4, 0.04) + [on(s * (a + 3), -14, 0.18), (s * (0.62 + k * 0.08), -0.50, -0.56 + k * 0.10), (s * (0.62 + k * 0.08), -0.74, -0.58 + k * 0.10)], 0.19, h.pick(), n=15, ring=6, full=0.6, tip=0.7, taper=6, thick=0.4)
        for k in range(2):
            x = 0.60 + k * 0.17
            h.tuft([on(s * 66, 20, 0.08), (s * 0.86, -0.20, -0.32), fit((s * (x + 0.04), -0.74, -0.74)), (s * x, -1.30, -0.82), (s * (x + 0.03), -1.90, -0.84), (s * (x - 0.02), -2.20, -0.86)], 0.22, 1, 0.05, n=18, ring=6, taper=3, tip=0.2)
    h.strays(8, 0.06, 0.05)
    return h


def ronin_tail():
    h = Hair("RoninTail", ["1f120e", "341f18", "5d3b2e", "3d261d", "4a2e23", "6d4738", "57382b"], seed=36, gloss=0.28)
    leather = h.strip(["6d2d18", "b05a34", "6d2d18"], edge=0.2)
    h.scalp(back(-48, -10, 42), h.bands[1])
    tie = np.array([0, 0.76, 0.42])
    for i in range(24):  # combed back to the tie
        a = i * 15
        away = abs((a + 180) % 360 - 180)
        low = float(np.interp(away, [0, 46, 80, 130, 180], [42, 34, 4, -34, -44]))
        toward = lambda f: a + (180 - a) * f if a <= 180 else a - (a - 180) * f
        h.lock([on(a, low, 0.01), on(toward(0.08), low + 20, 0.10), on(toward(0.34), max(low + 40, 52), 0.13), tie], 0.27, h.pick(), n=12, ring=6, root=0.35, full=0.35, tip=0.5, thick=0.38)
    way = unit(np.array([0, 0.62, 0.70]))
    h.tube([tie - way * 0.08, tie + way * 0.05, tie + way * 0.20], 0.165, leather, n=6, ring=12)
    for k in (-0.02, 0.14):
        ring = np.linspace(0, TAU, 21)
        x = np.array([1.0, 0, 0]); y = np.cross(way, x)
        h.tube(tie + np.cos(ring)[:, None] * x * 0.165 + np.sin(ring)[:, None] * y * 0.165 + way * k, 0.03, h.strip(["3a160b", "7a3a20"]), n=22, ring=5)
    path = [tie + way * 0.18, tie + way * 0.44, (0.02, 1.02, 1.02), (0.05, 0.66, 1.22), (0.06, 0.30, 1.28)]
    h.ponytail(path, 0.23, 13, wave=0.03, loose=2.4, tip=0.2, curl=0.10)
    with h.tail(path):
        for k in range(10):
            a = k * TAU / 10
            r = np.array([math.cos(a) * 0.28, math.sin(a) * 0.16, math.sin(a) * 0.10])
            h.lock([tie + way * 0.24, tie + way * 0.48 + r * 0.9, np.array(path[2]) + r * 1.3, np.array(path[3]) + r * 1.7, np.array(path[3]) + r * 2.2 + (0, -0.22 - (k % 3) * 0.10, 0.06)], 0.16, h.pick(), n=14, ring=5, taper=1.3, core=path[2])
    for i in range(12):  # wisps at the nape
        a = 122 + i * 10.6
        h.lock([on(a, -20, -0.02), on(a, -42, 0.08), on(180 + (a - 180) * 0.92, -56, 0.12), on(180 + (a - 180) * 0.85, -66 - (i % 2) * 5, 0.20)], 0.15, h.pick(), n=8, ring=5, taper=1.4)
    for s in (-1, 1):  # two loose strands in front, one longer
        h.tuft([on(s * 18, 48, 0.05), on(s * 26, 52, 0.20), on(s * 40, 28, 0.24), on(s * 44, 2, 0.16), (s * 0.58, -0.22 - 0.16 * (s < 0), -0.58)], 0.15, 2, 0.09, n=16, ring=5, taper=1.4)
        h.lock([on(s * 74, 18, 0.05), on(s * 76, -8, 0.10), on(s * 76, -34, 0.08), on(s * 78, -46, 0.10)], 0.15, h.pick(), n=10, ring=5, taper=1.4)
    h.strays(12, 0.08)
    return h


def crystal_braids():
    h = Hair("CrystalBraids", ["a9b0d4", "ced4ec", "ffffff", "edf0fb", "f5f7fe", "d6def8", "b4c2f0"], seed=37, gloss=0.24, streaks=0.10)
    gold, stone = h.strip(["b98a45", "ffe9b0"]), h.strip(["1f78c8", "7fd2ff", "e2f7ff"])
    h.scalp(back(-52))
    fall(h, -1.35, 1.12, 0.12, 1.3, 0.22, count=12, width=0.38)
    for i in range(12):  # lifted layers on top of it
        a = 60 + i * 21.8
        h.tuft([on(180 + (a - 180) * 0.4, 84, 0.05), on(a, 54, 0.20), on(a + 3, 24, 0.27), on(a - 3, 0, 0.30), on(a + 7, -16 - (i % 3) * 5, 0.42), on(a + 14, -20 - (i % 3) * 5, 0.58)], 0.34, 1, 0.11, n=15, ring=6, taper=1.4)
    parted(h, 4, 0.29, 0, lift=0.22)
    points(h, [(0, -14, 12), (0, 14, 12)], 0.18, arch=0.12, lift=0.08)
    for s in (-1, 1):
        way = [on(s * 60, 16, 0.16), (s * 0.84, -0.16, -0.48), fit((s * 0.76, -0.62, -0.78)), (s * 0.74, -0.96, -0.86)]
        h.plait(way, 0.27, None, 7)
        for k in range(4):
            x = (k - 1.5) * 0.10
            h.lock([(s * 0.74, -0.92, -0.86), (s * 0.74 + x, -1.12, -0.90), (s * 0.74 + x * 1.8, -1.34, -0.88), (s * 0.74 + x * 2.9, -1.44, -0.92)], 0.16, h.pick(), n=10, ring=6)
        # A chain with crystals that hangs down one side of the face, shorter on the other.
        root = Place((s * 0.80, 0.34, -0.52), turn(y=-s * 40))
        star = np.array([(math.sin(i * TAU / 8) * (0.13 if i % 2 == 0 else 0.04), math.cos(i * TAU / 8) * (0.19 if i % 4 == 0 else 0.13 if i % 2 == 0 else 0.04)) for i in range(8)])
        h.solid(star, 0.05, root.on((0, 0.04, -0.02)), gold, bevel=0.3)
        for k in range(4 if s > 0 else 3):
            y = -0.16 - k * 0.24
            h.cord(root.points([(0, y + 0.13, -0.02), (0.01, y, -0.03), (0, y - 0.10, -0.03)]), 0.014, gold) if hasattr(h, "cord") else None
            h.gem(root.on((0, y, -0.04)), 0.17 if k % 2 == 0 else 0.11, 0.11 if k % 2 == 0 else 0.07, 0.06, stone, gold)
            h.egg((0.04,) * 3, root.on((0, y - 0.13, -0.03)), gold, n=4)
        h.gem(Place((s * 0.74, -0.94, -1.00)), 0.16, 0.11, 0.06, stone, gold)
    h.strays(22)
    return h


def ember_cut():
    h = Hair("EmberCut", ["0b090b", "161214", "2a2426", "1d181a", "241d1f"], seed=38, gloss=0.34, streaks=0.12)
    red = h.shades(["2a0708", "7d0f12", "c9221f", "ea4a35", "d1291f"], 3, 381)
    fade = h.shades(["0d0a0c", "1c1315", "4a1013", "a81a1a", "d32c22"], 4, 382)
    h.scalp(back(-52, -10, 34), h.bands[1])
    # Red underneath, and black that fades to red over it.
    mop(h, -60, -44, rows=2, count=13, lift=0.18, flick=0.34, width=0.30, wisps=2, bands=red, wild=1.2)
    for i in range(12):
        a = 100 + i * 14.6
        h.tuft([on(a, -20, 0.08), on(a, -42, 0.12), on(180 + (a - 180) * 0.94, -58, 0.18), on(180 + (a - 180) * 0.92, -69, 0.44 + (i % 3) * 0.10)], 0.22, 1, 0.07, red, n=10, ring=6, taper=1.5)
    mop(h, -40, -14, rows=3, count=14, lift=0.25, flick=0.16, width=0.33, wisps=1, bands=lambda a, up: fade if up < 0.9 else None, wild=1.0)
    points(h, [(-20, -46, -14), (-14, -34, 4), (-8, -21, -12), (-3, -8, 2), (3, 5, -26), (8, 16, 0), (14, 28, -14), (20, 42, 2)], 0.27, bands=lambda a, up: red if abs(a) > 40 else None, arch=0.14, lift=0.08)
    points(h, [(-18, -30, 0), (10, 24, 4)], 0.13, bands=red, arch=0.18, lift=0.14)
    ring = np.linspace(-0.3, TAU * 1.02, 24)  # the ring over the forehead
    h.lock([on(6, 82, 0.10)] + [np.array([0.02 + 0.27 * math.sin(t), 0.66 + 0.15 * math.cos(t) - 0.05, -0.66 - 0.11 * math.cos(t + 1.9)]) for t in ring], 0.075, red[1], n=40, ring=6, thick=0.8, root=0.6, tip=0.2, core=(0, 0.6, 0))
    for s in (-1, 1):
        h.tuft([on(s * 48, 60, 0.12), on(s * 64, 24, 0.24), on(s * 70, -8, 0.24), (s * 0.80, -0.50, -0.42), (s * 0.74, -0.74, -0.52), (s * 0.90, -0.88, -0.58)], 0.24, 2, 0.08, red, n=18, ring=6)
        for k in range(3):
            h.lock([on(s * (62 + k * 22), 46 - k * 8, 0.16), on(s * (72 + k * 22), 24 - k * 8, 0.32), (s * (1.10 - k * 0.04), 0.22 - k * 0.20, -0.22 + k * 0.26), (s * (1.32 - k * 0.04), 0.30 - k * 0.20, -0.24 + k * 0.26)], 0.17, h.pick(fade if k else red), n=12, ring=6, taper=1.2)
    h.strays(12, 0.10)
    return h


def split_dye():
    h = Hair("SplitDye", ["2c1a5e", "43298a", "6a47bd", "4f329b", "5c3caa", "8a68d6", "7a55c8"], seed=39, gloss=0.42)
    pink = h.shades(["c4527f", "ea7ba6", "ffb3cd", "f48fb3", "fb9fbf", "ffc6da"], 4, 391)
    gold = h.strip(["d99a2b", "ffe08a"])
    half = lambda a, up: pink if a < 0 else None
    h.scalp(back(-50))
    h.tint = half
    for i in range(10):  # pink skin of hair on that half
        a = -8 - i * 18
        h.lock([on(a * 0.3, 86, 0.0), on(a, 50, 0.03), on(a, 10, 0.04), on(a, -30 if i > 3 else 6, 0.05)], 0.36, pink[1], n=9, ring=6, root=0.6, tip=0.5, thick=0.2)
    bob(h, -0.60, 0.82, count=16, width=0.36, bands=half, wave=0.02, crown=0.35)
    points(h, [(-3, -42, 6), (-3, -31, 12), (-2, -20, 6), (-1, -9, 12), (1, 3, 5), (2, 14, 12), (3, 26, 6), (3, 40, 11)], 0.26, bands=half, arch=0.07)
    frame(h, -0.72, 0.28, half, 6)
    for i in range(12):  # ends that turn in under the chin line
        a = 66 + i * 20.7
        b = a if a <= 180 else a - 360
        h.lock([on(a, -8, 0.16), on(a, -36, 0.20), (math.sin(math.radians(a)) * 0.84, -0.60, -math.cos(math.radians(a)) * 0.84), (math.sin(math.radians(a)) * 0.66, -0.74, -math.cos(math.radians(a)) * 0.66)], 0.36, h.pick(half(b, 0)), n=10, root=0.15, ring=6, full=0.5, taper=2.4)
    for k in range(2):  # a crossed pin on the violet side
        spot = Place((0.62, 0.26, -0.62), turn(y=-42, z=30 - k * 62))
        h.solid([(-0.15, -0.022), (0.15, -0.022), (0.17, 0), (0.15, 0.022), (-0.15, 0.022), (-0.17, 0)], 0.035, spot, gold, bevel=0.2)
    h.strays(10, 0.08)
    return h


def mocha_waves():
    h = Hair("MochaWaves", ["4a2c22", "704637", "a8755f", "7f5242", "8f5f4d", "c08e76", "b07f69"], seed=40, gloss=0.30)
    h.scalp(back(-52))
    fall(h, -1.75, 1.34, 0.20, 1.5, 0.28, count=12, width=0.44, wisps=3)
    shoulders(h, -1.55, 0.14, 3, 0.29, curl=0.20)
    points(h, [(-16, -42, -4), (-10, -30, 9), (-5, -18, -2), (1, -6, 8), (6, 6, -3), (11, 18, 9), (16, 30, -2), (20, 43, 7)], 0.28, arch=0.10, lift=0.06)
    for s in (-1, 1):
        for k in range(3):  # thick waves that stand off at the sides
            y = 0.10 - k * 0.30
            h.tuft([on(s * (76 + k * 14), 38 - k * 10, 0.10), (s * 1.02, y, -0.04 + k * 0.18), (s * 1.20, y - 0.32, 0.16 + k * 0.18), (s * 1.14, y - 0.66, 0.34 + k * 0.16), (s * 1.40, y - 0.92, 0.46 + k * 0.14), (s * 1.58, y - 0.82, 0.5 + k * 0.14)], 0.27, 1, 0.12, n=20, ring=6)
    h.strays(24)
    return h


def cloud_fluff():
    h = Hair("CloudFluff", ["b3adb9", "dad6df", "ffffff", "f1eff5", "f8f7fb", "ffffff"], seed=41, gloss=0.14, streaks=0.10)
    h.scalp(back(-52))
    mop(h, -62, -46, rows=5, count=14, lift=0.36, flick=0.34, width=0.40, wisps=2, wild=1.6, thick=0.48)
    for i in range(14):  # thick points all around the crown
        a = i * 25.7
        h.tuft([on(a, 84, 0.06), on(a + 6, 64, 0.32), on(a + 10, 42, 0.42), on(a + 15, 22 - (i % 3) * 7, 0.50), on(a + 24, 14 - (i % 3) * 7, 0.72)], 0.34, 1, 0.12, n=13, ring=6, taper=1.3, thick=0.46)
    points(h, [(-34, -54, -10), (-26, -41, 6), (-16, -28, -8), (-8, -15, 5), (4, -1, -6), (14, 13, 6), (24, 27, -8), (30, 41, 5), (36, 54, -10)], 0.29, arch=0.18, lift=0.14)
    frame(h, -0.86, 0.32, None, 24, 0.80, 2)
    antenna(h, size=0.9)
    h.strays(18, 0.14)
    return h


def mint_tail():
    h = Hair("MintTail", ["2f8f8b", "57bdb3", "b6f3e6", "7fd8cb", "95e3d6", "cdf9ef", "a4d6f2"], seed=42, gloss=0.42)
    lilac = h.shades(["8b78d6", "b09cf0", "ddd0ff"], 2, 421)
    satin, trim = h.strip(["5a49b8", "8a78e8", "5a49b8"], gloss=0.2, edge=0.2), h.flat("f0cf7a")
    h.scalp(back(-48))
    bob(h, -0.48, 0.76, count=13, width=0.34, wave=0.02)
    tie = np.array([0.74, 0.56, 0.12])
    for i in range(8):
        a = 40 + i * 14
        h.lock([on(-10 + i * 24, 80, 0.06), on(20 + i * 16, 66, 0.14), on(50 + i * 9, 54, 0.16), tie], 0.27, h.pick(), n=11, ring=6, tip=0.5, thick=0.34)
    h.ponytail([tie, tie + (0.26, 0.16, 0.0), (1.22, 0.46, 0.06), (1.32, 0.02, 0.10), (1.30, -0.40, 0.06), (1.12, -0.78, -0.02)], 0.27, 12, wave=0.05, curl=0.16, loose=1.4)
    h.bow(Place((0.80, 0.62, -0.22), turn(y=-40)), 1.15, "6a58cf", "3b2f8a")
    for k in range(2):
        path = [(0.86, 0.50, -0.20), (1.02 + k * 0.10, 0.18, -0.24), (0.98 + k * 0.16, -0.14, -0.28), (1.10 + k * 0.16, -0.44, -0.26)]
        h.ribbon(path, 0.15, satin, face=(0.4, 0, -1), roll=16)
    h.gem(Place((0.80, 0.62, -0.32), turn(y=-40)), 0.16, 0.16, 0.06, trim, trim)
    points(h, [(16, -44, 2), (14, -32, 12), (12, -20, 2), (10, -8, 11), (9, 5, 1), (10, 17, 11), (12, 29, 2), (14, 42, 10)], 0.26, bands=lambda a, up: lilac if a == -20 else None, arch=0.10, lift=0.06)
    frame(h, -0.92, 0.24, None, 16)
    h.lock(over((14, 84), (-50, 10, 0.16), 5, 0.06) + [(-0.74, -0.20, -0.52), (-0.66, -0.60, -0.62), (-0.56, -0.86, -0.70)], 0.14, h.pick(lilac), n=18, ring=6)
    h.strays(12, 0.09)
    return h


def cream_pup():
    h = Hair("CreamPup", ["c9a878", "e6cfa3", "fffaf0", "f4e6c8", "f8edd6", "fffdf6"], seed=43, gloss=0.26, streaks=0.10)
    mint = h.shades(["3fae9a", "6fdcc4", "b9f5e6"], 2, 431)
    fur, inner = h.strip(["e6cfa3", "f8edd6", "fffaf0"], streaks=0.12), h.strip(["8fe3d0", "d6fbf1"])
    clip = h.strip(["1f1d25", "4a4652"])
    h.scalp(back(-52))
    ears(h, fur, inner, 0.48, 0.52, 0.52, 24)
    mop(h, -64, -46, rows=4, count=14, lift=0.24, flick=0.30, width=0.36, wisps=1, wild=1.2)
    for i in range(12):
        a = 100 + i * 14.6
        h.tuft([on(a, -16, 0.0)] + hang(a, -0.42, -1.05 - (i % 3) * 0.08, 4, flare=0.98, start=0.68), 0.32, 1, 0.09, mint if i in (2, 9) else None, n=14, ring=6, root=0.25, taper=1.5)
    points(h, [(-14, -44, -6), (-9, -32, 8), (-5, -20, -5), (0, -8, 7), (4, 4, -6), (8, 16, 7), (12, 28, -5), (16, 42, 6)], 0.28, bands=lambda a, up: mint if a == 28 else None, arch=0.10, lift=0.06)
    frame(h, -0.96, 0.30, lambda a, up: mint if a > 0 else None, 18, 0.76)
    for k in range(2):
        spot = Place((-0.62, 0.30 - k * 0.12, -0.60), turn(y=42, z=-18 + k * 8))
        h.solid([(-0.15, -0.022), (0.15, -0.022), (0.17, 0), (0.15, 0.022), (-0.15, 0.022), (-0.17, 0)], 0.035, spot, clip, bevel=0.2)
    h.strays(14, 0.10)
    return h


def imp_twins():
    h = Hair("ImpTwins", ["6c4fb0", "9478d8", "d5c4ff", "a98ee8", "bba3f0", "e0d3ff"], seed=44, gloss=0.38)
    coral = h.shades(["c9573f", "f0866a", "ffc0a8"], 2, 441)
    night = h.shades(["1b1430", "2f2450", "4a3a78"], 2, 442)
    horn, band = h.strip(["1d1828", "4b4260", "1d1828"], edge=0.2), h.strip(["2f8f86", "7fe0d2"], edge=0.2)
    h.scalp(back(-50))
    for i in range(16):
        s = 1 if i < 8 else -1
        k = i % 8
        h.lock([on(180 + s * 5, 84 - k * 17, 0.05), on(180 - s * 8, 82 - k * 16.5, 0.09), on(180 - s * 34, 74 - k * 15, 0.11), on(180 - s * 66, 60 - k * 9, 0.11), on(s * 94, 46 - k * 1.5, 0.10)], 0.38, h.pick(), n=11, ring=6, root=0.9, tip=0.4, thick=0.24)
    for s in (-1, 1):
        for k in range(3):
            h.lock([on(s * 5, 84 - k * 2, 0.04), on(s * (30 + k * 8), 72 - k * 11, 0.09), on(s * (62 + k * 6), 54 - k * 6, 0.11), on(s * 90, 46, 0.12)], 0.28, h.pick(), n=9, ring=6, tip=0.5, thick=0.3)
        tie = np.array([s * 0.86, 0.48, 0.10])
        way = [tie, tie + (s * 0.26, 0.10, 0.0), (s * 1.34, 0.22, 0.0), (s * 1.36, -0.40, -0.30), (s * 1.18, -0.96, -0.84), (s * 1.12, -1.50, -0.95), (s * 1.22, -2.00, -0.95), (s * 1.36, -2.36, -0.98)]
        h.ponytail(way, 0.30, 11, bands=None, wave=0.05, curl=0.10, loose=1.5)
        with h.tail(way):
            for k, (deep, x) in enumerate(((coral, 0.10), (night, -0.16), (coral, 0.24))):  # dyed locks on the outside
                h.lock([np.array(p) + (s * x, 0.02, -0.20 + k * 0.10) for p in way[1:]] + [(s * (1.52 + k * 0.05), -2.42, -1.04)], 0.18, h.pick(deep), n=24, ring=6, full=0.4, core=lambda p: (s * 1.2, p[1], p[2] + 0.3))
            h.tube([np.array(way[4]) + (0, 0.07, 0), np.array(way[4]) + (0, -0.07, 0)], 0.34, band, n=3, ring=12)
        begin = len(h.v)  # small horns
        h.tube([(s * 0.34, 0.76, -0.28), (s * 0.40, 0.98, -0.32), (s * 0.54, 1.14, -0.32), (s * 0.66, 1.32, -0.28), (s * 0.64, 1.50, -0.22)], lambda t: 0.12 * (1 - t ** 1.6 * 0.94), horn, n=16, ring=8)
        h.firm.append((begin, len(h.v)))
        h.tube([tie + (-s * 0.02, 0, 0), tie + (s * 0.10, 0.03, 0)], 0.19, band, n=3, ring=12)
    points(h, [(-10, -44, 0), (-7, -32, 12), (-4, -20, 0), (-1, -8, 11), (2, 4, -2), (5, 16, 11), (8, 28, 0), (11, 42, 10)], 0.27, bands=lambda a, up: coral if a == 28 else night if a == -32 else None, arch=0.09, lift=0.05)
    frame(h, -0.94, 0.24, None, 14)
    h.strays(12, 0.09)
    return h


def lilac_curls():
    h = Hair("LilacCurls", ["7d66b5", "a48dd6", "e2d3ff", "b79fe6", "c6b0ee", "eadfff", "f0d6f5"], seed=45, gloss=0.34)
    gold, stone = h.strip(["a87b45", "f6d79c"]), h.strip(["2f8fc9", "9fe4ff", "effcff"])
    h.scalp(back(-52))
    bob(h, -0.62, 0.96, count=15, width=0.40, curl=0.22, wave=0.06, layers=2)
    points(h, [(-18, -44, 2), (-12, -31, 11), (-6, -18, 1), (1, -5, 10), (7, 8, 0), (13, 21, 11), (18, 34, 1), (23, 46, 10)], 0.28, arch=0.11, lift=0.07)
    frame(h, -0.74, 0.30, None, 18, 0.80, 2)
    for s in (-1, 1):  # a thin circlet with a stone, and leaves at the sides
        band = [on(s * a, 30 - 0.05 * a, 0.24) for a in (0, 18, 36, 54, 72, 90, 106)]
        h.tube(band, 0.024, gold, n=16, ring=6)
        h.tube([p + (0, 0.07 + 0.03 * math.sin(i), 0) for i, p in enumerate(band)], 0.016, gold, n=16, ring=5)
        for k in range(4):
            spot = on(s * (58 + k * 13), 30 - k * 2, 0.28)
            way = unit([s * 0.5, 0.75, 0.55])
            h.lock([spot, spot + way * 0.14 + (s * 0.03, 0, 0), spot + way * 0.30], 0.11, gold, n=6, ring=6, thick=0.3, root=0.3, core=spot - (s * 0.3, 0, 0))
    h.gem(Place(on(0, 32, 0.28)), 0.24, 0.15, 0.08, stone, gold)
    antenna(h, size=0.6)
    h.strays(18, 0.12)
    return h


def rose_curls():
    h = Hair("RoseCurls", ["b05876", "d9809c", "ffc4d3", "ea94ae", "f2a5bb", "ffd3de"], seed=46, gloss=0.34)
    satin = "a83f62"
    h.scalp(back(-52))
    bob(h, -0.66, 0.92, count=14, width=0.40, curl=0.20, wave=0.05, layers=2)
    blunt(h, 8, 38, 11, 0.24)
    points(h, [(-10, -46, 0), (10, 46, 0)], 0.24)
    for s in (-1, 1):
        h.tuft(over((s * 14, 86), (s * 60, 12, 0.14), 4, 0.05) + [(s * 0.84, -0.16, -0.44), (s * 0.78, -0.48, -0.56), (s * 0.92, -0.76, -0.64), (s * 0.78, -0.98, -0.72), (s * 0.90, -1.10, -0.78), (s * 1.02, -1.02, -0.80)], 0.27, 1, 0.08, n=24, ring=6)
        h.bow(Place((s * 0.88, 0.16, -0.42), turn(y=-s * 46)), 0.62, "c9557a", satin)
    h.strays(16, 0.11)
    return h


def tide_bob():
    h = Hair("TideBob", ["0b2f3a", "134a58", "2f8291", "18596a", "1f6a7b", "4aa3b0"], seed=47, gloss=0.42)
    coral = h.shades(["b8402f", "ef6f55", "ffab92"], 2, 471)
    fin = h.strip(["0f3f4e", "2f8291", "7fd0d6"], edge=0.15)
    h.scalp(back(-50))
    bob(h, -0.56, 0.84, count=15, width=0.36, wave=0.02, inner=coral, crown=0.4)
    for i in range(11):  # the colour under it shows at the ends
        a = 80 + i * 20
        h.lock([on(a, -30, 0.10), on(a, -50, 0.16), on(a + 4, -62, 0.24), on(a + 9, -66, 0.40)], 0.24, h.pick(coral), n=8, ring=6, taper=1.6)
    points(h, [(12, -44, 0), (10, -32, 10), (8, -20, -1), (6, -7, 9), (6, 6, -2), (8, 18, 9), (11, 30, -1), (14, 43, 8)], 0.27, bands=lambda a, up: coral if a == 18 else None, arch=0.09, lift=0.05)
    frame(h, -0.80, 0.27, None, 14)
    for s in (-1, 1):
        h.lock([on(s * 62, 24, 0.16), (s * 0.82, -0.22, -0.50), (s * 0.72, -0.66, -0.58), (s * 0.62, -0.92, -0.68)], 0.13, h.pick(coral), n=15, ring=6)
    h.strays(10, 0.08)
    return h


def ivory_fox():
    h = Hair("IvoryFox", ["b8b2ad", "dbd6d0", "ffffff", "f2efeb", "f8f6f3", "ffffff", "cfc8c4"], seed=48, gloss=0.22, streaks=0.09)
    fur, inner = h.strip(["8d8580", "f2efeb", "ffffff"], streaks=0.1), h.strip(["f0b9bf", "ffe6e6"])
    satin = "2a262b"
    h.scalp(back(-52))
    ears(h, fur, inner, 0.46, 0.66, 0.46, 20)
    fall(h, -3.35, 1.36, 0.17, 2.0, 0.28, count=14, width=0.40, uneven=0.16)
    for s in (-1, 1):  # wide waves at both sides
        for k in range(2):
            h.tuft([on(s * (92 + k * 16), 30, 0.10), (s * 0.98, -0.20, 0.20), (s * 1.20, -0.80, 0.62), (s * (1.42 + k * 0.1), -1.40, 0.86), (s * 1.30, -2.00, 0.98), (s * (1.60 + k * 0.1), -2.60, 1.0), (s * 1.44, -3.10, 1.05), (s * 1.74, -3.36, 1.1)], 0.32, 2, 0.14, n=26, ring=6)
        h.bow(Place((s * 0.66, 0.44, -0.44), turn(y=-s * 40, z=-s * 14)), 0.5, "3a3439", satin)
    shoulders(h, -2.4, 0.10, 2, 0.26, curl=0.18)
    points(h, [(-14, -42, 0), (-10, -30, 12), (-5, -18, 0), (0, -6, 11), (5, 6, -1), (9, 18, 12), (13, 30, 0), (17, 43, 10)], 0.27, arch=0.09, lift=0.05)
    h.strays(24)
    return h


def cocoa_pup():
    h = Hair("CocoaPup", ["4a2f24", "6e4a39", "a87b62", "7f5845", "8f6751", "bd9178"], seed=49, gloss=0.22)
    dark, tip = h.strip(["2b1a13", "4a2f24", "3a231a"], streaks=0.12), h.strip(["5a3a2c", "7a5341"])
    h.scalp(back(-52))
    mop(h, -58, -40, rows=4, count=13, lift=0.34, flick=0.34, width=0.42, wisps=2, wild=1.3, thick=0.48)
    points(h, [(-26, -52, -8), (-18, -38, 6), (-10, -25, -4), (-3, -11, 7), (5, 3, -4), (12, 17, 7), (19, 31, -5), (26, 46, 6)], 0.30, arch=0.16, lift=0.12)
    floppy(h, dark, tip)
    frame(h, -0.72, 0.32, None, 24, 0.84, 2)
    for s in (-1, 1):
        for k in range(3):
            h.lock([on(s * (70 + k * 26), 16 - k * 6, 0.26), on(s * (80 + k * 26), -14 - k * 4, 0.40), on(s * (90 + k * 26), -24 - k * 4, 0.62), on(s * (100 + k * 26), -16 - k * 4, 0.80)], 0.24, h.pick(), n=13, ring=6, taper=1.4, thick=0.46)
    antenna(h, size=0.6, side=-1)
    h.strays(14, 0.13)
    return h


def nightshade():
    h = Hair("NightshadeFall", ["0c0a0e", "1a151d", "332a36", "231c26", "2f1f2e", "5a1f3c", "8c2a4e"], seed=50, gloss=0.36)
    h.scalp(back(-52, -6, 38), h.bands[1])
    fall(h, -1.30, 1.02, 0.07, 1.1, 0.12, count=12, width=0.36, uneven=0.10)
    for i in range(11):  # combed back over it, in layers
        a = 64 + i * 23.2
        h.tuft([on(180 + (a - 180) * 0.5, 84, 0.05), on(a, 54, 0.19), on(a + (180 - a) * 0.08, 24, 0.23), on(a + (180 - a) * 0.12, -4, 0.22), on(a + (180 - a) * 0.12, -30 - (i % 3) * 5, 0.30), on(a + 6, -38 - (i % 3) * 5, 0.42)], 0.36, 1, 0.10, n=15, ring=6, taper=1.5)
    for s, long in ((-1, -0.55), (1, -0.95)):  # swept to both sides, longer on one
        for k in range(4):
            h.lock([on(-8, 74 - k * 4, 0.05), on(-8 + s * (16 + k * 8), 66 - k * 6, 0.24), on(s * (42 + k * 10), 34 - k * 4, 0.24), on(s * (58 + k * 9), 4 - k * 5, 0.18), (s * (0.78 + k * 0.05), long * 0.62, -0.50 + k * 0.12), (s * (0.70 + k * 0.08), long - k * 0.05, -0.60 + k * 0.10)], 0.27, h.pick(), n=17, ring=6, full=0.45, taper=1.5)
    h.lock([on(-8, 72, 0.06), on(-2, 56, 0.24), on(8, 28, 0.22), on(12, 4, 0.12), on(16, -14, 0.12)], 0.15, h.pick(), n=13, ring=6)
    h.strays(14, 0.10)
    return h


def ink_mess():
    h = Hair("InkMess", ["0e0d13", "1d1b25", "403c4c", "24212d", "2e2a38", "524d60"], seed=51, gloss=0.30)
    h.scalp(back(-48, -4, 34), h.bands[1])
    mop(h, -46, -16, rows=3, count=13, lift=0.24, flick=0.20, width=0.36, wisps=1, wild=1.6)
    points(h, [(-20, -48, 2), (-14, -35, 12), (-8, -22, 0), (0, -10, 11), (6, 3, -4), (12, 15, 10), (18, 28, -2), (24, 42, 8)], 0.27, arch=0.15, lift=0.10)
    for k in range(9):
        a = k * 40 + 10
        h.lock([on(a, 80, 0.06), on(a + 8, 66, 0.28), on(a + 18, 48, 0.42), on(a + 32, 42, 0.56)], 0.22, h.pick(), n=11, ring=6, taper=1.2)
    antenna(h, size=0.7)
    antenna(h, (-0.06, 0.74, 0.04), 0.5, -1)
    h.strays(12, 0.11)
    return h


def ink_curls():
    h = Hair("InkCurls", ["100e12", "201c22", "463f48", "28232b", "332d36", "5a515d"], seed=52, gloss=0.32)
    h.scalp(back(-50, -6, 38), h.bands[1])
    for row in range(3):  # soft waves
        for i in range(13):
            a = 58 + (i + row % 2 * 0.5) * 19.4
            w = 1 if (i + row) % 2 else -1
            top, end = 30 + row * 27, -52 + row * 24
            g = (top - end) / 5
            h.tuft([on(a, top, 0.05), on(a + 7 * w, top - g, 0.20), on(a - 6 * w, top - g * 2.2, 0.25), on(a + 7 * w, top - g * 3.4, 0.25), on(a - 4 * w, end + 4, 0.26), on(a + 9 * w, end - 2, 0.38), on(a + 18 * w, end + 5, 0.40)], 0.34, 1, 0.08, n=18, ring=6, taper=1.6)
    parted(h, 4, 0.30, 6, at=-6, lift=0.26, wide=70)
    for s in (-1, 1):  # curls over the brow
        h.tuft([on(-6, 78, 0.06), on(-6 + s * 14, 64, 0.30), on(-4 + s * 26, 38, 0.30), on(-2 + s * 22, 16, 0.18), on(s * 32, 0, 0.18), on(s * 42, 4, 0.26)], 0.22, 1, 0.08, n=18, ring=6)
        h.lock([on(s * 66, 26, 0.16), on(s * 74, 0, 0.20), on(s * 68, -22, 0.16), on(s * 76, -36, 0.20), on(s * 86, -34, 0.28)], 0.2, h.pick(), n=15, ring=6)
    h.strays(14, 0.11)
    return h


def ink_crop():
    h = Hair("InkCrop", ["0d0d11", "1a1a20", "3a3a44", "212128", "2a2a33", "4c4c58"], seed=53, gloss=0.40)
    h.scalp(back(-44, -12, 40), h.bands[1])
    for row in range(3):  # close to the head behind
        for i in range(13):
            a = 72 + i * 18
            end, out = -46 + row * 24 + h.rng.uniform(-8, 8), 0.07 + row * 0.045
            h.lock([on(165 + (a - 165) * 0.35, 82, 0.04), on(a - 5, 48, out), on(a - 1, 16, out + 0.02), on(a, (16 + end) / 2, out + 0.01), on(180 + (a - 180) * 0.94, end, out - 0.02), on(180 + (a - 180) * 0.92, end - 8, out + 0.02)], 0.34, h.pick(), n=13, ring=6, root=0.4, full=0.5, thick=0.32, taper=1.3)
    for i in range(9):  # brushed up and to one side in front
        a = -44 + i * 10
        h.tuft([on(a, 46, 0.04), on(a + 4, 62, 0.28 + 0.05 * math.sin(i)), on(a + 20, 70, 0.34), on(a + 44, 52, 0.30), on(a + 58, 34, 0.30)], 0.32, 1, 0.09, n=14, ring=6, taper=1.4)
    points(h, [(-20, -40, 10), (-14, -26, 2), (-6, -12, 12), (6, 4, 3), (16, 20, 12), (24, 36, 4)], 0.22, arch=0.16, lift=0.10)
    for s in (-1, 1):
        h.lock([on(s * 58, 36, 0.06), on(s * 66, 8, 0.14), on(s * 68, -16, 0.12), on(s * 70, -34, 0.08)], 0.2, h.pick(), n=11, ring=6)
        h.lock([on(s * 80, 36, 0.10), on(s * 88, 12, 0.20), on(s * 96, 0, 0.34), on(s * 102, 4, 0.44)], 0.18, h.pick(), n=10, ring=6, taper=1.3)
    h.strays(8, 0.08)
    return h


def frost_spikes():
    h = Hair("FrostSpikes", ["8fb0dc", "c3d6f0", "ffffff", "eaf1fb", "f6f9fe", "ffffff"], seed=54, gloss=0.20, streaks=0.10)
    blue = h.shades(["143c9e", "2f6fe0", "86bcff"], 3, 541)
    h.scalp(back(-50, -6, 34), blue[1])
    mop(h, -54, -30, rows=2, count=14, lift=0.18, flick=0.30, width=0.28, wisps=1, bands=blue, wild=1.2)
    mop(h, -40, -14, rows=3, count=14, lift=0.27, flick=0.24, width=0.34, wisps=1, bands=lambda a, up: blue if up < 0.3 and int(a) % 3 == 0 else None, wild=1.4)
    for i in range(16):  # spikes that stand out from the crown
        a = i * 22.5
        r = i % 2
        h.lock([on(a, 78 - r * 16, 0.05), on(a + 6, 68 - r * 18, 0.36), on(a + 14, 58 - r * 20, 0.58), on(a + 24, 56 - r * 20, 0.76)], 0.26, h.pick(blue if i % 5 == 0 else None), n=10, ring=6, taper=1.15, thick=0.5)
    points(h, [(-18, -48, -4), (-13, -35, 9), (-8, -22, -6), (-2, -9, 8), (4, 4, -8), (10, 16, 8), (16, 29, -5), (22, 43, 7)], 0.26, bands=lambda a, up: blue if a in (-9, 29) else None, arch=0.14, lift=0.10)
    frame(h, -0.52, 0.26, None, 24)
    antenna(h, size=0.8)
    h.strays(10, 0.12)
    return h


def ink_spikes():
    h = Hair("InkSpikes", ["0c0b10", "191820", "37343f", "1f1d26", "282530", "484452"], seed=55, gloss=0.26)
    h.scalp(back(-50, -6, 34), h.bands[1])
    mop(h, -52, -26, rows=3, count=13, lift=0.30, flick=0.30, width=0.38, wisps=1, wild=1.8, thick=0.46)
    for i in range(15):  # big points, up and out
        a = i * 24
        r = i % 3
        h.lock([on(a, 80 - r * 18, 0.05), on(a + 5, 72 - r * 20, 0.44), on(a + 12, 66 - r * 22, 0.74 - r * 0.06), on(a + 20, 66 - r * 22, 0.98 - r * 0.10)], 0.33, h.pick(), n=10, ring=6, taper=1.1, thick=0.55)
    points(h, [(-24, -50, -10), (-17, -36, 4), (-10, -23, -14), (-2, -9, 2), (5, 5, -16), (12, 19, 3), (20, 33, -12), (26, 47, 3)], 0.29, arch=0.18, lift=0.13)
    points(h, [(-14, -28, 16), (4, 0, 14), (16, 26, 16)], 0.24, arch=0.24, lift=0.18)
    h.strays(8, 0.12)
    return h


def raven_crop():
    h = Hair("RavenCrop", ["120e14", "231b24", "4a3a48", "2b212c", "362a36", "6a2a3c"], seed=56, gloss=0.42)
    h.scalp(back(-46, -10, 44), h.bands[1])
    for row in range(3):
        for i in range(13):
            a = 60 + i * 20
            end, out = -50 + row * 26 + h.rng.uniform(-8, 8), 0.07 + row * 0.05
            c = 180 + (a - 180) * 0.88
            h.lock([on(180 + (a - 180) * 0.4, 80, 0.04), on(a + (180 - a) * 0.03, 48, out), on(a + (180 - a) * 0.06, 14, out + 0.02), on((a + c) / 2, (14 + end) / 2, out + 0.02), on(c, end, out), on(c, end - 8, out + 0.07)], 0.36, h.pick(), n=13, ring=6, root=0.4, full=0.5, thick=0.32, taper=1.3)
    for i in range(11):  # swept back from a widow's peak
        a = -50 + i * 10
        h.tuft([on(a, 42 - 6 * math.cos(math.radians(a * 2)), 0.03), on(a * 1.05, 60, 0.26), on(a * 1.4, 76, 0.28), on(a * 2.6, 66, 0.24), on(a * 2.9, 40, 0.20)], 0.31, 1, 0.08, n=14, ring=6, taper=1.5)
    h.tuft([on(-10, 46, 0.05), on(-8, 58, 0.26), on(6, 38, 0.26), on(16, 12, 0.16), on(14, -8, 0.12)], 0.16, 2, 0.10, n=15, ring=6, taper=1.4)
    for s in (-1, 1):
        h.lock([on(s * 60, 32, 0.06), on(s * 68, 4, 0.13), on(s * 68, -22, 0.10), on(s * 66, -42, 0.06)], 0.21, h.pick(), n=11, ring=6)
    h.strays(8, 0.08)
    return h


def ghost_fish():
    h = Hair("GhostFish", ["b9b6d2", "dcdaec", "ffffff", "f1f0fa", "f8f7fd", "ffffff"], seed=57, gloss=0.22, streaks=0.09)
    violet, lime = h.shades(["6a3fc0", "9b6cf0", "d0b4ff"], 2, 571), h.shades(["5fb52a", "9fe85a", "dcffb0"], 2, 572)
    fur, inner = h.strip(["c9c6de", "f8f7fd", "ffffff"], streaks=0.1), h.strip(["9b6cf0", "dcc6ff"])
    clip = h.strip(["1f1d25", "4a4652"])
    h.scalp(back(-52))
    ears(h, fur, inner, 0.46, 0.58, 0.48, 20)
    bob(h, -0.70, 0.84, count=15, width=0.36, bands=lambda a, up: violet if 30 < a % 60 < 36 else None, wave=0.03, layers=2)
    for i, a in enumerate((92, 128, 164, 200, 236, 268)):  # coloured strands between the white ones
        h.lock([on(a, 24, 0.20)] + hang(a, -0.1, -0.84, 4, flare=0.90, start=0.88), 0.17, h.pick(violet if i % 2 else lime), n=14, ring=6)
    points(h, [(-12, -44, -4), (-8, -32, 9), (-4, -20, -3), (0, -8, 8), (4, 4, -5), (7, 16, 8), (11, 28, -3), (15, 42, 7)], 0.27, bands=lambda a, up: lime if a == -20 else violet if a in (16,) else None, arch=0.09, lift=0.06)
    frame(h, -1.02, 0.28, lambda a, up: violet if a < 0 else lime, 16, 0.74)
    for s in (-1, 1):  # small buns with loose ends
        c = np.array([s * 0.92, 0.10, 0.16])
        for k in range(7):
            a = k * TAU / 7
            d = np.array([s * 0.10, math.cos(a) * 0.17, math.sin(a) * 0.17])
            h.lock([c - (s * 0.10, 0, 0), c + d, c + d * [1.9, 0.55, 0.55], c + (s * 0.20, 0, 0)], 0.17, h.pick(violet if k == 2 else None), n=9, ring=6, tip=0.6, core=c, thick=0.6)
        for k in range(3):
            h.lock([c + (s * 0.06, 0, 0), c + (s * 0.24, 0.16 - k * 0.18, 0.02), c + (s * 0.40, 0.18 - k * 0.24, 0.04), c + (s * 0.52, 0.08 - k * 0.26, 0.06)], 0.12, h.pick(lime if k == 1 else None), n=10, ring=5, taper=1.3)
        for z in (38, -38):
            h.solid([(-0.13, -0.02), (0.13, -0.02), (0.15, 0), (0.13, 0.02), (-0.13, 0.02), (-0.15, 0)], 0.035, Place((s * 0.66, 0.30, -0.58), turn(y=-s * 42, z=z)), clip, bevel=0.2)
    c = curve([(0.0, 0.84, 0.0), (0.0, 1.02, -0.02), (-0.20, 1.20, -0.04), (-0.12, 1.36, -0.04), (0.0, 1.22, -0.04), (0.12, 1.36, -0.04), (0.20, 1.20, -0.04), (0.02, 1.02, -0.05)], 40)  # a heart that stands up
    h.tube(c[::2], 0.026, h.bands[2], n=36, ring=6)
    h.strays(12, 0.10)
    return h


def scarlet_bob():
    h = Hair("ScarletBob", ["5a0a14", "8d1420", "d9384a", "a51a28", "b92434", "ee5a66"], seed=58, gloss=0.38)
    h.scalp(back(-52))
    mop(h, -58, -40, rows=4, count=14, lift=0.24, flick=0.18, width=0.36, wisps=1, wild=0.9)
    points(h, [(24, -46, -8), (21, -34, 6), (18, -22, -8), (15, -9, 4), (14, 4, -10), (18, 17, 5), (23, 30, -6), (28, 44, 4)], 0.27, arch=0.12, lift=0.08)
    frame(h, -0.70, 0.30, None, 22, 0.76, 2)
    for i in range(11):
        a = 84 + i * 19.2
        h.lock([on(a, -24, 0.02), on(a, -44, 0.12), on(a - 4, -57, 0.15), on(a - 8, -65, 0.08)], 0.30, h.pick(), n=9, ring=6, root=0.3, taper=1.8)
    antenna(h, size=0.6)
    h.strays(12, 0.10)
    return h


def teddy_waves():
    h = Hair("TeddyWaves", ["5a3a28", "80563c", "c79a72", "96684a", "a87755", "d6ac86", "b98a66"], seed=59, gloss=0.34)
    h.scalp(back(-52))
    fall(h, -1.95, 1.16, 0.17, 1.8, 0.26, count=12, width=0.40)
    shoulders(h, -1.80, 0.13, 3, 0.28, curl=0.18)
    points(h, [(4, -44, 4), (3, -33, 13), (3, -22, 5), (2, -10, 13), (3, 3, 4), (4, 15, 13), (5, 27, 5), (6, 41, 12)], 0.26, arch=0.08, lift=0.05)
    h.plait([on(-30, 62, 0.10), on(-64, 50, 0.14), on(-104, 34, 0.17), on(-142, 22, 0.19), on(-172, 14, 0.20)], 0.24, None, 9)
    h.bow(Place(on(-174, 12, 0.32), turn(y=180)), 0.9, "7a5432", "4f331d")
    h.strays(22)
    return h


NAMES = ("raven_spikes copper_sweep wild_tail moon_braids hime_veil ronin_tail crystal_braids ember_cut split_dye mocha_waves cloud_fluff mint_tail cream_pup imp_twins lilac_curls rose_curls "
         "tide_bob ivory_fox cocoa_pup nightshade ink_mess ink_curls ink_crop frost_spikes ink_spikes raven_crop ghost_fish scarlet_bob teddy_waves").split()
ALL = []
for _name in NAMES:
    globals()[_name] = hair._whole(globals()[_name], True)
    ALL.append(globals()[_name])
