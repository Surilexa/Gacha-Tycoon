"""The hairstyles, made of sheets and flat locks (see mane.py)."""
import math
import numpy as np
from kit import *
from mane import *

BACK, FRONT = 0.66, -0.66  # how far behind and in front of the body long hair hangs


def spot(a, y, r=0.72):
    return np.array([math.sin(math.radians(a)) * r, y, -math.cos(math.radians(a)) * r])


def dome(a, start=(0.0, 0.12), room=1.0, stops=(0.0, 0.35, 0.62, 0.84, 0.97)):
    """The way from the parting over the round part of the head, down to the height of the ears."""
    way = np.array([math.sin(math.radians(a)) * X, -math.cos(math.radians(a)) * Z])
    points = []
    for k in stops:
        q = np.array(start) * (1 - k) + way * k
        out = min(math.hypot(q[0] / X, q[1] / Z), 1)
        points.append((q[0] * room, LOW + TALL * (1 - out ** ROUND) ** (1 / ROUND), q[1] * room))
    return points


def behind(long=-2.8, wide=0.80, first=64, flare=0.15, count=9, start=(0.0, 0.12), wave=0.0, waves=1.5, deep=0.10, uneven=None, back=BACK, room=1.0):
    """The ways of long hair from the crown over the back of the head and down behind the shoulders, from one temple to the other."""
    ways = []
    for a in np.linspace(first, 360 - first, count):
        share = (a - 180) / (180 - first)  # -1 at the wearer's right, 1 at the left
        x = -share * wide
        z = back + deep * (1 - share ** 2)
        down = long + (uneven(share) if uneven else 0)
        side = abs(share) ** 3  # hair from the temples stays beside the head until it is below the chin
        low = spot(a, -0.36, 0.72)
        near = np.array([x * 0.94, -0.40, z * 0.9 + 0.05])
        mid = max(-0.92, -0.40 + (down + 0.40) * 0.5)
        ways.append(dome(a, start, room) + [spot(a, -0.06, 0.73 * room), tuple(low * side * 0.75 + near * (1 - side * 0.75)), (x, mid, z + 0.02)] +
                    [(x * (1 + flare * s) + wave * math.sin(s * waves * TAU), mid + (down - mid) * s, z + 0.05 * math.sin(s * math.pi)) for s in (0.33, 0.66, 1.0)])
    return ways


def before(side, long=-1.8, near=0.50, far=0.80, first=40, last=74, count=4, start=(0.0, 0.09), out=0.0, wave=0.0, waves=1.5, room=1.0):
    """The ways of hair from the parting down in front of a shoulder."""
    ways, mid = [], max(-0.86, -0.42 + (long + 0.42) * 0.5)
    for k in range(count):
        s = k / (count - 1)
        a, x = first + (last - first) * s, near + (far - near) * s
        ear = spot(a, -0.08, 0.735 * room)
        ways.append([(side * p[0], p[1], p[2]) for p in dome(a, start, room)] + [(side * ear[0], -0.08, ear[2]), (side * (x * 0.6 + ear[0] * 0.4), -0.42, FRONT * 0.62 + ear[2] * 0.38), (side * x, mid, FRONT)] +
                    [(side * (x + out * t) + wave * math.sin(t * waves * TAU), mid + (long - mid) * t, FRONT - 0.03) for t in (0.33, 0.66, 1.0)])
    return ways


def layers(h, sheet, wide=0.34, long=17, short=16, thin=16, lay=0.90, **how):
    """Long hair with shorter layers over it, all from the same roots, so that it never ends in one line like a bowl."""
    h.lay(sheet, lay, rows=20)
    n = how.pop("n", 18) or 24
    h.comb(sheet, long, wide, rise=(0.02, 0.04), uneven=0.08, taper=1.8, full=0.6, n=n, **how)
    h.comb(sheet, short, wide * 0.8, s=(0, 0.74), rise=(0.04, 0.07), uneven=0.34, taper=1.5, full=0.5, n=n - 3, **how)
    h.comb(sheet, thin, wide * 0.45, rise=(0.06, 0.09), uneven=0.45, taper=1.6, n=n - 2, **{**how, "flick": (0.0, 0.10)})


FULL = spread((0, 0.16), (10, 0.27), (24, 0.25), (34, 0.08), (48, -0.16), (62, -0.30))
BLUNT = spread((0, 0.245), (38, 0.245), (46, 0.02), (62, -0.30))
CLOSE = spread((0, 0.115), (30, 0.095), (50, 0.02), (62, 0.0))


def skull(h):
    """Short hair right on the head, below every parting, so that no skin shows there."""
    if h.capped:
        return
    h.capped = True
    cap = head(spread((0, 0.44), (45, 0.36), (75, 0.05), (110, -0.30), (180, -0.56)), size=lambda a, y: 0.838 + 0.055 * ease(y, 0.05, 0.40))
    with h.toned(0.12, 0.25):
        h.lay(cap, 1.0, band=h.bands[1], lift=0.0, inside=False)


def fringe(h, hem=FULL, first=-62, last=62, part=(0.0, 0.11), drift=None, count=11, width=0.27, thin=9, uneven=0.06, tuck=CLOSE, bands=None, lay=0.86, taper=1.4, flick=0.0, rise=0.03, inner=None, bend=0.0, size=None, full=0.45, aside=(-0.06, 0.06)):
    """The hair over the forehead."""
    skull(h)
    share = (last - first) / 124
    top = head(hem, part=part if callable(part) else (lambda a: part), drift=drift, tuck=tuck, first=first, last=last, bend=bend, size=size)
    look = (lambda u: bands(first + (last - first) * u)) if callable(bands) else bands
    h.lay(top, lay, band=inner)
    h.comb(top, max(2, round(count * share)), width, rise=(rise, rise + 0.02), uneven=uneven, taper=taper, bands=look, flick=flick, full=full)
    if thin:
        h.comb(top, max(1, round(thin * share)), width * 0.52, rise=(rise + 0.02, rise + 0.05), uneven=uneven * 2.6, taper=taper, aside=aside, bands=look, flick=flick, full=full)
    return top


def swept(h, at=0.0, open_=26, right=None, left=None, high=0.46, **how):
    """Hair parted on top at this place, falling to both sides of the forehead. open_ is how far the ends move aside."""
    a0 = math.degrees(math.atan2(at, 0.7))
    # The roots under the parting, so that it is hair and not a gap.
    under = head(lambda a: 0.50 - 0.35 * ease(np.abs(np.asarray(a) - a0), 18, 62), part=lambda a: (at * 0.6, 0.11), tuck=lambda a: np.full(len(a), 0.10), first=-60, last=60)
    with h.toned(0.22, 0.40):
        h.lay(under, 1.0, band=(how.get("bands") if isinstance(how.get("bands"), list) else h.bands)[1], lift=-0.03)
    for side, more in ((1, right), (-1, left)):
        hem = more or spread((0, high), (12, 0.34), (26, 0.18), (40, -0.08), (52, -0.28), (62, -0.38))
        fringe(h, hem=lambda a, hem=hem, side=side: hem(np.abs(np.asarray(a) - a0 * 0)), first=min(a0, side * 60), last=max(a0, side * 60), part=lambda a, side=side: (at + side * 0.015, -0.34 + 0.22 * min(abs(a - a0) / 50, 1)),
               drift=lambda a, side=side: side * open_ * np.clip(1 - np.abs(np.asarray(a) - a0) / 75, 0, 1), **{"thin": 10, "uneven": 0.10, **how})


def sides(h, long=-1.8, bands=None, count=4, thin=3, width=0.20, wave=0.0, waves=1.5, shift=0.1, lay=0.82, only=(1, -1), phase=0.0, uneven=0.12, flick=0.0, **how):
    """Hair in front of both shoulders."""
    for side in only:
        sheet = across(before(side, long, **how), 24)
        if wave:
            sheet = sheet.wavy(wave, waves, 0.42, shift, phase=phase + (0.5 if side < 0 else 0))
        h.lay(sheet, lay, columns=6, rows=20 if wave else 16)
        h.comb(sheet, count, width, rise=(0.02, 0.045), uneven=uneven, taper=1.6, full=0.6, n=22 if wave else 16, bands=bands, flick=flick)
        h.comb(sheet, thin, width * 0.5, rise=(0.05, 0.07), uneven=0.4, taper=1.5, n=20 if wave else 15, bands=bands, flick=(flick, flick + 0.05))


def mop(h, hem, start=(0.0, 0.08), layers=((22, 0.34, 1.0, 0.05), (20, 0.24, 0.82, 0.12), (18, 0.14, 1.0, 0.25)), flick=(0.0, 0.05), curl=0.0, tuck=None, size=None, drift=None, bands=None, lay=0.86, taper=1.5, rise=0.025, first=-180, last=180, full=0.45, part=None, half=0, aside=(-0.05, 0.05), n=13, x=1.0, z=1.0, up=0.0, inner=None, wave=None, bend=0.0):
    """Short hair that falls from the crown on all sides. layers are (how many, how wide, how far down, how uneven), the lowest first."""
    if half:  # only one side of the head
        first, last = (first, 180) if half > 0 else (180, last)
    top = head(hem, part=part or (lambda a: start), tuck=tuck, size=size, drift=drift, first=first, last=last, x=x, z=z, rise=up, bend=bend)
    if wave:
        top = top.wavy(*wave)
    look = (lambda u: bands(((first + (last - first) * u) + 180) % 360 - 180)) if callable(bands) else bands
    h.lay(top, lay, band=inner, rows=14)
    for k, (count, wide, down, uneven) in enumerate(layers):
        h.comb(top, count, wide, s=(0, down), rise=(rise + k * 0.022, rise + 0.025 + k * 0.026), uneven=uneven, flick=flick, curl=curl, taper=taper, bands=look, full=full, aside=aside, n=n)
    return top


def tail(h, points, wide, deep=None, count=9, bands=None, wave=0.0, waves=2.0, lay=0.88, thin=6, uneven=0.10, face=(0, 0, 1), flick=(0.0, 0.06), roll=40.0, swing=True, width=1.25, taper=1.5, start=0.2, curl=0.0):
    """One tail that hangs together, from its tie along the points."""
    sheet = rope(points, wide, deep, face=face, roll=roll)
    if wave:
        sheet = sheet.wavy(wave, waves, start, 0.0)
        sheet = Sheet(sheet.p, True, core=sheet.p.mean(0))
    most, more = max(wide) * TAU / count, int(waves * 4) if wave else 0
    def fill():
        h.lay(sheet, lay, columns=12, rows=22 + more, deep=0.02)
        h.comb(sheet, count, most * width, rise=(0.02, 0.045), uneven=uneven, taper=taper, full=0.6, n=18 + more, bands=bands, flick=flick, root=0.8, curl=curl)
        if thin:
            h.comb(sheet, thin, most * width * 0.55, rise=(0.045, 0.075), uneven=0.4, taper=taper, n=16 + more, bands=bands, flick=flick, root=0.7, curl=curl)
    if swing:
        with h.tail(sheet.p.mean(0)[::6]):
            fill()
    else:
        fill()
    return sheet


def strays(h, sheet, count=8, width=0.07, s=(0.25, 1.05), flick=(0.10, 0.22), curl=(0.0, 0.12), bands=None, u=(0.0, 1.0)):
    """Single thin locks that stand off a little."""
    for _ in range(count):
        first = h.rng.uniform(s[0], s[0] + 0.3)
        h.tile(sheet, h.rng.uniform(*u), (first, h.rng.uniform(0.75, 1.0) * s[1]), width, h.pick(bands), rise=0.06, flick=h.rng.uniform(*flick), curl=h.rng.uniform(*curl), aside=h.rng.uniform(-0.12, 0.12), n=11)


def antenna(h, size=1.0, side=1, at=(0.02, 0.76, 0.02)):
    """One loose lock that stands up from the crown."""
    p = np.array(at) + np.array([(0, 0, 0), (0.10 * side, 0.17, -0.01), (0.27 * side, 0.23, -0.05), (0.42 * side, 0.12, -0.08)]) * size
    sheet = rope(p, [0.05 * size, 0.075 * size, 0.06 * size, 0.004], [0.02, 0.03, 0.025, 0.003], count=10)
    h.lay(sheet, 1.0, band=h.pick(), columns=8, rows=12, lift=0.0, inside=False)



def pin(a, y, out=0.07, **turned):
    """A place on the hair at this angle and height, facing away from the head."""
    p = onto(spot(a, y, 0.72)) if y > LOW else spot(a, y, 0.73)
    way = unit(p - [0, LOW, 0]) if y > 0.3 else spot(a, 0, 1.0)
    return Place(p + way * out, turn(y=-a) @ turn(**turned))


def clip(h, place, color, long=0.32, wide=0.045):
    """A hairpin."""
    a, b = long / 2, wide / 2
    h.solid([(-a, -b), (a, -b), (a + b, 0), (a, b), (-a, b), (-a - b, 0)], 0.035, place, h.flat(color) if isinstance(color, str) else color, bevel=0.2)


def star(h, place, size, band, long=1.35):
    h.solid(np.array([(math.sin(i * TAU / 8) * (0.11 if i % 2 == 0 else 0.035), math.cos(i * TAU / 8) * (0.11 * long if i % 4 == 0 else 0.11 if i % 2 == 0 else 0.035)) for i in range(8)]) * size, 0.045, place, band, bevel=0.3)


NAPE = [(75, -0.16), (100, -0.32), (140, -0.50), (180, -0.54)]
FACE = [(0, 0.47), (24, 0.45), (42, 0.36), (56, 0.14)]


def hairline(front=FACE):
    """The line where hair starts, all around the head."""
    right = [spot(a, y, 0.66) for a, y in front + NAPE]
    return np.array(right + [p * [-1, 1, 1] for p in right[-2:0:-1]])


def half(side, front=FACE, at=0.0):
    """The line around one half of the head: the parting from the forehead to the neck, and the hairline back to the front."""
    middle = [(at, 0.74, -0.42), (at, 0.82, 0.0), (at, 0.70, 0.46), (at, 0.30, 0.73), (at, -0.18, 0.73)]
    line = [spot(a, y, 0.66) for a, y in (front + NAPE)[::-1]]
    line[-1] = np.array([at, 0.50, -0.66]); line[0] = np.array([at, -0.54, 0.66])
    return np.array(middle + line) * [side, 1, 1]


def pulled(h, line, tie, count=40, width=0.19, bands=None, inner=None, thin=16, close=0.90, room=0.985, rise=0.02):
    """Hair combed back to where it is tied."""
    sheet = gather(line, tie, close=close, room=room)
    h.lay(sheet, 1.0, band=inner, rows=12, columns=34, lift=-0.012, deep=0.02)
    h.comb(sheet, count, width, rise=(rise, rise + 0.02), uneven=0.0, taper=6, end=0.8, root=0.9, full=0.3, n=11, bands=bands, free=0.5, dip=0.005, until=lambda u: 1.0)
    h.comb(sheet, thin, width * 0.5, rise=(rise + 0.02, rise + 0.035), uneven=0.0, taper=6, end=0.8, root=0.2, full=0.4, n=11, bands=bands, free=0.5, dip=0.015, until=lambda u: 1.0)
    return sheet


def over_shoulder(tie, side, long, thick=0.28, x=0.86):
    """The way of a tail from the side of the head over the shoulder and down in front of the body, so that it never hangs inside an arm."""
    front = -0.54 - thick
    return [tie * [0.96, 1, 1], tie + (side * 0.22, 0.12, -0.02), (side * 1.18, tie[1] - 0.18, tie[2] - 0.24), (side * 1.12, -0.42, front * 0.62), (side * (x + 0.08), -0.98, front), (side * x, (long - 0.98) / 2, front - 0.02), (side * (x - 0.06), long, front)]


def tie_band(h, place, size, band, thick=0.05, tilt=None):
    """A band around a tail. place looks along the tail."""
    a = np.linspace(0, TAU, 21)
    ring = place.points(np.stack([np.cos(a) * size, np.sin(a) * size, a * 0], 1))
    h.tube(ring, thick, band, n=20, ring=8)


def braid(h, points, wide, bands=None, links=8, deep=0.62):
    """Three strands over and under. Every strand is made of flat, round-edged pieces that lie like tiles."""
    c = curve(points, links * 12)
    way = unit(np.gradient(c, axis=0))
    out = c - np.array([0, 0.05, 0.05]) * [0, 1, 1]
    out = unit(out - way * np.sum(out * way, 1, keepdims=True))
    for _ in range(4):
        out = unit(np.vstack([out[:1], out[:-2] + 2 * out[1:-1] + out[2:], out[-1:]]))
    side = np.cross(way, out)
    t = np.linspace(0, links * math.pi, len(c))
    slim = np.interp(np.linspace(0, 1, len(c)), [0, 0.12, 0.7, 1], [0.8, 1.0, 0.92, 0.62])[:, None]
    for k in range(3):
        p = t * 2 / 3 + k * TAU / 3
        path = c + (side * (np.sin(p) * wide * 0.30)[:, None] + out * (np.sin(2 * p) * wide * 0.15)[:, None]) * slim
        sheet = rope(path[::2], [wide * 0.27, wide * 0.29, wide * 0.27, wide * 0.18], [wide * 0.27 * deep, wide * 0.29 * deep, wide * 0.27 * deep, wide * 0.18 * deep], count=14, face=(0, 0, 1))
        h.lay(sheet, 1.0, band=h.pick(bands), columns=8, rows=links * 5, lift=0.0, inside=False)


def brush(h, points, wide, bands=None, count=7):
    """The loose end of a braid."""
    tail(h, points, [wide * 0.55, wide, wide * 0.75, wide * 0.12], count=count, thin=4, swing=False, bands=bands, uneven=0.2, lay=0.8)


# -- the hairstyles ---------------------------------------------------------------------------------------------------------------
def violet_cascade():
    h = Mane("VioletCascade", ["2c1650", "5a2f9c", "7b48c4", "a378e4"], seed=1, reach=3.7)
    long = across(behind()).wavy(0.05, 1.6, 0.45, 0.6)
    layers(h, long)
    sides(h, -2.0, wave=0.03, waves=1.4)
    fringe(h)
    strays(h, long, 10)
    return h


def cocoa_waves():
    h = Mane("CocoaWaves", ["3a1f18", "5c3527", "7b4b36", "a26b4c"], seed=2, reach=3.2)
    long = across(behind(-2.1, 0.92, flare=0.18, room=1.03)).wavy(0.13, 2.0, 0.36, 0.9)
    layers(h, long, n=None)
    sides(h, -1.65, wave=0.10, waves=1.7, width=0.23)
    fringe(h)
    antenna(h, 0.9)
    return h


BOB = spread((0, -0.30), (52, -0.30), (64, -0.60), (100, -0.64), (130, -0.74), (180, -0.76))


def bob(h, hem=BOB, wide=0.10, curl_in=0.10, first=50, flick=(-0.02, 0.05), layers=((17, 0.36, 1.0, 0.05), (15, 0.24, 0.92, 0.12), (12, 0.13, 1.0, 0.2)), taper=2.0, full=0.6, lay=0.90, start=(0.0, 0.08), **how):
    """Hair to the chin, rounded towards the neck, with an open face."""
    return mop(h, hem, start=start, size=lambda a, y: 1 + wide * ease(-y, -0.15, 0.40), tuck=spread((0, 0), (55, curl_in * 0.4), (90, curl_in), (180, curl_in * 0.7)), first=first, last=360 - first, layers=layers, flick=flick, taper=taper, full=full, lay=lay, **how)


def cotton_bob():
    h = Mane("CottonBob", ["d860ac", "f58fcd", "ffb0de", "8fd6e8", "4cc8d8"], seed=3)
    bob(h)
    fringe(h, spread((0, 0.16), (10, 0.27), (24, 0.25), (34, 0.02), (48, -0.28), (62, -0.48)))
    return h


def neon_bob():
    h = Mane("NeonBob", ["17131f", "2b2536", "463d56", "8f86a6", "d9d2e8"], seed=4)
    hot, blue = h.shades(["8c1257", "e0218a", "ff5cb0"], 3), h.shades(["3a1c8c", "6a3fe0", "9f7bff"], 3)

    def bands(a):
        a = (a + 180) % 360 - 180
        return hot if 40 < a < 58 or -118 < a < -100 else blue if -58 < a < -46 or 128 < a < 144 else None
    bob(h, wide=0.07, curl_in=0.0, layers=((17, 0.34, 1.0, 0.08), (16, 0.22, 0.90, 0.2), (14, 0.12, 1.0, 0.25)), flick=(0.03, 0.14), curl=(0.0, 0.06), bands=bands, taper=1.6)
    fringe(h, spread((0, 0.12), (10, 0.27), (24, 0.24), (34, 0.02), (48, -0.26), (62, -0.45)), bands=bands)
    for k, color in enumerate(("ff63b4", "8f7bff")):
        clip(h, pin(-44, 0.40 - k * 0.09, 0.09, z=24), color, 0.27)
    return h


def lavender_bob():
    h = Mane("LavenderBob", ["66619c", "8a85c6", "aaa4e0", "c3b6ec"], seed=5, gloss=0.3)
    bob(h, wide=0.12, curl_in=0.12)
    swept(h, at=0.16, open_=20, right=spread((0, 0.42), (12, 0.34), (26, 0.12), (40, -0.14), (52, -0.34), (62, -0.46)), left=spread((0, 0.40), (14, 0.28), (30, 0.10), (44, -0.16), (62, -0.46)))
    for k in range(3):
        clip(h, pin(-47, 0.44 - k * 0.09, 0.10, z=18 - k * 8), "f48ab4" if k == 1 else "f6f3ff", 0.30)
    h.flower(pin(-40, 0.56, 0.12, x=-20), 0.24, h.strip(["f48ab4", "ffd2e4"]), h.strip(["e6e2ee", "ffffff"]))
    return h


def golden_waves():
    h = Mane("GoldenWaves", ["a5742f", "cf9c48", "ecc470", "fbe3a0"], seed=6, reach=3.3)
    long = across(behind(-2.2, 0.94, flare=0.20, room=1.04)).wavy(0.15, 1.8, 0.34, 1.1)
    layers(h, long, n=None)
    sides(h, -1.95, wave=0.13, waves=1.6, width=0.26, near=0.48, far=0.86)
    swept(h, at=0.12, open_=24)
    strays(h, long, 8)
    return h


def split_dye():
    h = Mane("SplitDye", ["3a2380", "5a3ab4", "7a58d4", "9b7cec"], seed=7, gloss=0.3)
    rose = h.shades(["b2486f", "e0769a", "f79dba", "ffc0d3"])
    dark = h.under(["b2486f", "e0769a", "f79dba"], 0.72)
    hem = BOB
    for side, bands, inner in ((1, None, None), (-1, rose, dark)):
        bob(h, first=50, bands=bands, inner=inner, layers=((9, 0.36, 1.0, 0.05), (8, 0.24, 0.92, 0.12), (7, 0.13, 1.0, 0.2)), half=side)
        fringe(h, spread((0, 0.20), (10, 0.27), (24, 0.25), (34, 0.02), (48, -0.28), (62, -0.48)), first=min(0, 62 * side), last=max(0, 62 * side), bands=bands, inner=inner)
    for z in (38, -38):
        clip(h, pin(38, 0.36, 0.11, z=z), h.strip(["b57a1f", "ffd977"]), 0.30)
    return h


def mocha_waves():
    h = Mane("MochaWaves", ["4a2c22", "754a39", "996650", "c08d74"], seed=8, reach=3.2)
    long = across(behind(-1.95, 0.95, flare=0.22, room=1.05)).wavy(0.14, 2.1, 0.36, 1.0)
    layers(h, long, n=None)
    sides(h, -1.45, wave=0.11, waves=1.7, width=0.25, near=0.50, far=0.88)
    fringe(h, spread((0, 0.22), (10, 0.27), (24, 0.24), (34, 0.02), (48, -0.24), (62, -0.38)), drift=lambda a: np.asarray(a) * 0.18)
    return h


def raven_crop():
    h = Mane("RavenCrop", ["18121a", "2c212c", "44323f", "6b4454"], seed=9, gloss=0.3)
    mop(h, spread((0, -0.1), (52, -0.12), (64, -0.46), (100, -0.48), (180, -0.68)), first=48, last=312, layers=((18, 0.30, 1.0, 0.08), (16, 0.2, 0.86, 0.2), (12, 0.12, 1.0, 0.3)), size=lambda a, y: 1 - 0.02 * ease(-y, 0, 0.4), tuck=spread((0, 0), (180, 0.10)), flick=(0.0, 0.05))
    swept(h, at=-0.18, open_=30, left=spread((0, 0.44), (14, 0.30), (30, 0.06), (46, -0.24), (62, -0.42)), right=spread((0, 0.42), (14, 0.33), (28, 0.20), (44, -0.04), (62, -0.30)))
    return h


def heart_twins():
    h = Mane("HeartTwins", ["121015", "221e27", "38323f", "4d4656"], seed=10, reach=3.0, gloss=0.34)
    hot = h.shades(["c02a72", "ff5fa8", "ff93c6"], 3)
    heart = h.strip(["d63a86", "ff6fb2", "ff9fce"], gloss=0.2)
    shape = np.array([(0, -0.42), (0.26, -0.16), (0.42, 0.06), (0.42, 0.26), (0.30, 0.40), (0.14, 0.40), (0, 0.26), (-0.14, 0.40), (-0.30, 0.40), (-0.42, 0.26), (-0.42, 0.06), (-0.26, -0.16)])
    skull(h)
    for side in (-1, 1):
        tie = np.array([side * 0.74, 0.46, 0.16])
        pulled(h, half(side), tie, 18, 0.24, thin=10)
        way = over_shoulder(tie, side, -1.95, 0.22)
        tail(h, way, [0.09, 0.19, 0.27, 0.29, 0.24, 0.06], [0.09, 0.17, 0.22, 0.24, 0.20, 0.05], count=9, bands=lambda u: hot if 0.30 < u < 0.46 else None)
        h.solid(shape * 0.46, 0.13, Place(tie + (side * 0.10, 0.06, -0.12), turn(y=-side * 38, z=side * 10)), heart, bevel=0.35, domed=0.04)
        h.solid(shape * 0.28, 0.10, Place(tie + (side * 0.24, -0.16, -0.14), turn(y=-side * 38, z=-side * 14)), heart, bevel=0.35, domed=0.03)
    fringe(h, BLUNT, taper=5, thin=6, uneven=0.02, full=0.7, aside=0.0)
    for z in (34, -34):
        clip(h, pin(-30, 0.44, 0.10, z=z, x=-12), "ff9fce", 0.26, 0.035)
    return h


def doll_curls():
    h = Mane("DollCurls", ["a97a72", "d3a297", "f0c7ba", "fbe2d8"], seed=11, reach=3.0, gloss=0.3)
    skull(h)
    for side in (-1, 1):
        tie = np.array([side * 0.74, 0.42, 0.18])
        pulled(h, half(side), tie, 18, 0.24, thin=10)
        way = over_shoulder(tie, side, -1.75, 0.31, 0.88)
        with h.tail(way):
            h.curl_tube(way, 0.34, 6.5)
        for small, wide in (([(0.02, 0, 0), (0.10, -0.06, 0.24), (0.10, -0.45, 0.50), (0.02, -1.00, 0.60), (-0.04, -1.55, 0.60)], 0.17), ([(-0.02, -0.02, -0.06), (0.02, -0.16, -0.24), (-0.04, -0.50, -0.50), (-0.16, -0.86, -0.84), (-0.20, -1.25, -0.90)], 0.13)):
            small = [tie + np.array(p) * [side, 1, 1] for p in small]
            with h.tail(small):
                h.curl_tube(small, wide, 5.0, ring=14, rows=8)
        h.bow(Place(tie + (side * 0.10, 0.08, -0.16), turn(y=-side * 42)), 0.62, "c98f86", "8f5a54")
    fringe(h, spread((0, 0.245), (36, 0.25), (46, 0.04), (62, -0.34)), taper=4, thin=7, uneven=0.03, full=0.65)
    return h


HALF = [(75, 0.12), (105, 0.26), (145, 0.24), (180, 0.22)]


def halfup(front=((0, 0.42), (20, 0.42), (40, 0.38), (58, 0.24))):
    """The line of hair whose upper half is combed back over the rest."""
    return hairline_of(list(front) + HALF)


def hairline_of(spots):
    way = [spot(a, y, 0.66) for a, y in spots]
    return np.array(way + [p * [-1, 1, 1] for p in way[-2:0:-1]])


def lion_mane():
    h = Mane("LionMane", ["94877c", "c2b7ac", "e8dfd4", "fffaf2"], seed=12, reach=2.6, contrast=0.8, deep=0.7)
    long = across(behind(-1.75, 0.92, first=66, flare=0.10, room=1.05))
    h.lay(long, 0.86, rows=18)
    h.comb(long, 17, 0.32, rise=(0.02, 0.05), uneven=0.14, taper=1.5, full=0.5, n=16, flick=(0.02, 0.18))
    h.comb(long, 16, 0.25, s=(0, 0.72), rise=(0.05, 0.08), uneven=0.4, taper=1.4, full=0.45, n=14, flick=(0.06, 0.24))
    h.comb(long, 12, 0.13, rise=(0.07, 0.10), uneven=0.5, n=13, flick=(0.04, 0.24))
    tie = np.array([0.0, 0.46, 0.76])
    with h.toned(0.32, 0.20):
        pulled(h, halfup(), tie, 34, 0.23, room=1.06, rise=0.03)
    tail(h, [tie * [1, 1, 0.96], tie + (0, 0.0, 0.14), tie + (0, -0.35, 0.20), tie + (0, -0.95, 0.24)], [0.10, 0.24, 0.34, 0.12], [0.08, 0.13, 0.12, 0.04], count=9, uneven=0.3, flick=(0.04, 0.2), taper=1.3)
    cord = h.strip(["3a2a20", "6b4d38"])
    for side in (-1, 1):
        way = [onto(spot(side * 50, 0.40, 0.62)), spot(side * 58, 0.12, 0.76), (side * 0.70, -0.30, -0.56), (side * 0.71, -0.72, -0.72), (side * 0.70, -1.16, -0.74)]
        end = [(side * 0.70, -1.16, -0.74), (side * 0.70, -1.38, -0.75), (side * 0.70, -1.68, -0.74)]
        with h.tail(way[2:] + end[1:]):
            braid(h, way, 0.34, None, 6)
            tie_band(h, Place((side * 0.70, -1.17, -0.74), turn(x=90)), 0.09, cord, 0.045)
            brush(h, end, 0.16)
    return h


def wind_ponytail():
    h = Mane("WindPonytail", ["8a6248", "bd8f6e", "e0b792", "f6dcbc"], seed=13, reach=2.8)
    tie = np.array([0.0, 0.62, 0.56])
    pulled(h, hairline(), tie, 34, 0.22)
    way = [tie * [1, 1, 0.94], tie + (0.02, 0.16, 0.18), tie + (0.10, 0.02, 0.48), tie + (0.22, -0.60, 0.62), tie + (0.30, -1.30, 0.54), tie + (0.56, -2.05, 0.52), tie + (0.78, -2.60, 0.56)]
    tail(h, way, [0.09, 0.22, 0.32, 0.36, 0.34, 0.26, 0.10], [0.09, 0.18, 0.22, 0.22, 0.20, 0.16, 0.08], count=11, wave=0.08, waves=1.8, uneven=0.18, flick=(0.0, 0.10))
    tie_band(h, Place(tie + (0, 0.05, 0.07), turn(x=38)), 0.115, h.strip(["6d3f2a", "a8654a"]), 0.045)
    fringe(h, spread((0, 0.14), (10, 0.27), (22, 0.25), (34, 0.06), (46, -0.20)), first=-46, last=46, part=(0.0, -0.16), drift=lambda a: np.asarray(a) * 0.15 + 5, flick=(0.0, 0.05))
    sides(h, -1.05, wave=0.05, waves=1.0, first=44, last=62, count=2, thin=2, width=0.14, near=0.58, far=0.74)
    return h


def bun(h, at, size, turn_=150, bands=None, lean=0, flat=0.86):
    """A knot of hair: locks that wind around a ball from below to the top."""
    a = np.linspace(0, TAU, 60, endpoint=False)[:, None]
    s = np.linspace(0.10, 0.97, ALONG)[None]
    way = a + math.radians(turn_) * s ** 1.3
    r = np.sin(s * math.pi) ** 0.8 * size
    ball = np.stack([np.cos(way) * r, np.broadcast_to(-np.cos(s * math.pi) * size * flat, way.shape), np.sin(way) * r], -1)
    place = Place(np.asarray(at, float), turn(x=lean))
    sheet = Sheet(place.points(ball.reshape(-1, 3)).reshape(ball.shape), True, core=at)
    with h.toned(0.10, 0.75):
        h.lay(sheet, 1.0, columns=14, rows=10, inside=False)
        h.comb(sheet, 9, size * 1.05, rise=(0.03, 0.05), uneven=0.02, taper=3, end=0.25, root=0.5, full=0.5, n=12, free=0.5, bands=bands)
        h.comb(sheet, 5, size * 0.5, rise=(0.05, 0.07), uneven=0.10, taper=2, root=0.3, full=0.5, n=11, free=0.5, bands=bands)


def honey_tail():
    h = Mane("HoneyTail", ["a97b3c", "d6a659", "f0cc86", "ffe9b4"], seed=16, reach=2.8)
    tie = np.array([0.66, 0.48, 0.30])
    pulled(h, hairline(), tie, 40, 0.19)
    tail(h, over_shoulder(tie, 1, -1.75, 0.26, 0.90), [0.10, 0.23, 0.33, 0.35, 0.33, 0.26, 0.06], [0.10, 0.20, 0.26, 0.27, 0.25, 0.20, 0.05], count=11, wave=0.08, waves=1.9, uneven=0.2, flick=(0.0, 0.1))
    scrunch = h.strip(["c85f86", "f08fb2", "ffb9d0"])
    way = Place(tie + (0.05, 0.03, 0.02), turn(y=66, x=-20))
    a = np.linspace(0, TAU, 55)
    h.tube(way.points(np.stack([np.cos(a) * 0.15, np.sin(a) * 0.15, a * 0], 1)), lambda t: 0.075 + 0.02 * np.sin(t * TAU * 9), scrunch, n=54, ring=9)
    fringe(h, spread((0, 0.16), (10, 0.27), (24, 0.24), (36, 0.02), (50, -0.24), (62, -0.42)), drift=lambda a: np.asarray(a) * 0 - 5)
    sides(h, -1.2, wave=0.05, waves=1.1, first=48, last=64, count=2, thin=2, width=0.14, near=0.60, far=0.74, only=(-1,))
    for z in (30, -26):
        clip(h, pin(44, 0.34, 0.11, z=z), "e8769c", 0.30)
    return h


def snow_veil():
    h = Mane("SnowVeil", ["b4b0c4", "d8d5e2", "f1eff7", "ffffff"], seed=17, reach=3.6, contrast=0.8)
    long = across(behind(-2.5, 0.72, flare=0.05))
    layers(h, long)
    sides(h, -1.9)
    fringe(h, spread((0, 0.06), (8, 0.20), (14, 0.28), (26, 0.25), (36, 0.0), (50, -0.26), (62, -0.42)))
    cord = h.strip(["8f1d2c", "c93347"])
    tie_band(h, Place((0, -1.35, 0.76), turn(x=90)), 0.62, cord, 0.0)
    return h


def rose_lamb():
    h = Mane("RoseLamb", ["d65f8b", "f38fb1", "ffb7cd", "ffe3ec"], seed=14, reach=3.3)
    long = across(behind(-2.2, 0.90, flare=0.2, room=1.03)).wavy(0.13, 2.0, 0.36, 0.9)
    layers(h, long, n=None)
    sides(h, -1.6, wave=0.09, waves=1.6, width=0.22)
    fringe(h)
    for side in (-1, 1):
        bun(h, (side * 0.47, 0.90, 0.06), 0.27)
    return h


def lilac_twins():
    h = Mane("LilacTwins", ["a5827f", "d1afa8", "ecd3cb", "cdb0e0", "b18ce0"], seed=18, reach=3.4)
    satin, trim, petals, heart, pearl = h.strip(["9a7dd6", "d3bfff"]), h.strip(["fff4e6", "ffffff"]), h.strip(["f7b6d0", "ffe6ef"]), h.strip(["e8b445", "ffe08a"]), h.strip(["efe9f7", "ffffff"])
    skull(h)
    for side in (-1, 1):
        tie = np.array([side * 0.70, 0.52, 0.10])
        pulled(h, half(side), tie, 20, 0.22, thin=12)
        way = over_shoulder(tie, side, -2.05, 0.26, 0.92)
        tail(h, way, [0.10, 0.23, 0.34, 0.36, 0.35, 0.30, 0.17], [0.10, 0.20, 0.27, 0.27, 0.26, 0.24, 0.14], count=12, wave=0.15, waves=2.6, uneven=0.12, flick=(0.0, 0.14))
        knot = Place(tie + (side * 0.10, 0.08, -0.16), turn(y=-side * 40))
        for k in range(2):
            h.ribbon(knot.points([(0, 0, 0), (side * (0.10 + k * 0.12), -0.30, -0.04), (side * (0.02 + k * 0.10), -0.62, 0.0), (side * (0.12 + k * 0.10), -0.90, 0.02)]), 0.15, trim if k else satin, face=knot.r @ np.array([0, 0, -1]), roll=16)
        h.bow(knot.on((0, 0.02, -0.03)), 1.0, "d3bfff", "9a7dd6")
        h.flower(knot.on((0, 0.04, -0.15)), 0.40, petals, heart)
        h.beads(knot.on((-side * 0.14, -0.16, -0.12)), 6, 0.06, 0.075, pearl)
    fringe(h, spread((0, 0.14), (10, 0.27), (24, 0.25), (36, 0.02), (50, -0.22), (62, -0.36)))
    sides(h, -1.25, wave=0.07, waves=1.3, first=48, last=66, count=2, thin=2, width=0.15, near=0.56, far=0.70)
    return h


def plum_blossom():
    h = Mane("PlumBlossom", ["4a1840", "7c2d68", "b14a90", "ec79ba"], seed=15, reach=3.4)
    petals, gold, thread, satin = h.strip(["f3a6c4", "ffe3ee"]), h.strip(["b57a1f", "ffe08a"]), h.strip(["b3216a", "f05aa0"]), h.strip(["8f1257", "e53f97"])
    skull(h)
    for side in (-1, 1):
        tie = np.array([side * 0.70, -0.06, 0.16])
        pulled(h, half(side), tie, 20, 0.22, thin=12)
        braid(h, [onto(spot(side * 12, 0.60, 0.7)) * 1.05, onto(spot(side * 46, 0.52, 0.7)) * 1.07, spot(side * 72, 0.34, 0.77), spot(side * 90, 0.08, 0.80)], 0.27, None, 6)
        way = [tie, tie + (side * 0.16, -0.10, -0.12), tie + (side * 0.16, -0.50, -0.55), tie + (side * 0.12, -1.00, -0.92), tie + (side * 0.10, -1.60, -0.95), tie + (side * 0.08, -2.25, -0.93)]
        tail(h, way, [0.10, 0.18, 0.25, 0.28, 0.24, 0.13], [0.10, 0.15, 0.17, 0.17, 0.15, 0.10], count=10, wave=0.11, waves=2.6, uneven=0.16, flick=(0.0, 0.12))
        knot = Place(tie + (side * 0.14, 0.02, -0.12), turn(y=-side * 62))
        for k in (-1, 1):
            h.ribbon(knot.points([(0, -0.02, 0), (k * 0.10, -0.26, -0.05), (k * 0.14, -0.54, -0.04)]), 0.14, satin, face=knot.r @ np.array([0, 0, -1]), roll=20)
        h.flower(knot.on((0, 0.06, -0.10)), 0.56, petals, gold)
        h.flower(knot.on((-side * 0.13, -0.20, -0.12), z=30), 0.32, petals, gold)
        h.tassel(knot.on((0, -0.40, -0.14)), 0.7, gold, thread)
    fringe(h, spread((0, 0.10), (9, 0.25), (24, 0.25), (36, 0.02), (50, -0.28), (62, -0.50)))
    return h


def scarlet_ribbon():
    h = Mane("ScarletRibbon", ["aba3b8", "d3cddd", "efeaf4", "ffffff"], seed=19, reach=3.6, contrast=0.8)
    long = across(behind(-2.5, 0.84, flare=0.15)).wavy(0.05, 1.5, 0.45, 0.5)
    layers(h, long)
    sides(h, -1.9, wave=0.04, waves=1.3)
    swept(h, at=0.10, open_=22, left=spread((0, 0.42), (12, 0.30), (26, 0.12), (40, -0.12), (62, -0.40)))
    with h.toned(0.25, 0.45):
        braid(h, [spot(66, 0.42, 0.74), spot(104, 0.36, 0.82), spot(145, 0.30, 0.84), spot(180, 0.28, 0.84), spot(215, 0.30, 0.84), spot(256, 0.36, 0.82), spot(294, 0.42, 0.74)], 0.26, None, 12)
    petals, heart, red = h.strip(["a30f22", "e8344a", "ff7b86"]), h.strip(["e8b445", "ffe08a"]), h.strip(["6f0815", "c91c33"])
    knot = pin(-78, 0.40, 0.12)
    for k in range(2):
        h.ribbon([knot.at + (0, -0.04, 0.05), knot.at + (-0.16 - k * 0.05, -0.45, 0.10 + k * 0.14), knot.at + (-0.10 - k * 0.12, -0.95, 0.36 + k * 0.2), knot.at + (-0.26 - k * 0.2, -1.55 + k * 0.2, 0.62 + k * 0.1)], 0.18, red, face=(-0.8, 0, 0.7), roll=30, n=16)
    h.bow(knot.on((0, -0.02, 0.0)), 1.0, "c91c33", "6f0815")
    h.flower(knot.on((0, 0.10, -0.12)), 0.44, petals, heart, 7, False)
    h.flower(knot.on((0.20, -0.02, -0.11)), 0.28, petals, heart, 7, False)
    return h


def ashen_shag():
    h = Mane("AshenShag", ["2a2730", "7b7685", "d4d0dc", "ffffff"], seed=20, contrast=0.9)
    mop(h, spread((0, -0.2), (54, -0.25), (66, -0.62), (100, -0.66), (180, -0.95)), first=50, last=310, layers=((19, 0.30, 1.0, 0.10), (18, 0.22, 0.78, 0.25), (16, 0.14, 1.0, 0.4)), flick=(0.06, 0.24), curl=(0.0, 0.10), size=lambda a, y: 1.03, up=0.03)
    fringe(h, spread((0, 0.05), (8, 0.18), (14, 0.28), (26, 0.24), (36, 0.0), (50, -0.26), (62, -0.42)), flick=(0.0, 0.07), uneven=0.12)
    antenna(h, 0.9, -1)
    return h


def valkyrie_braids():
    h = Mane("ValkyrieBraids", ["b0815a", "d8ae86", "f7d9ae", "ffecc2"], seed=21, reach=3.5)
    long = across(behind(-2.4, 0.86, flare=0.16, room=1.02)).wavy(0.10, 1.8, 0.40, 0.9)
    layers(h, long, n=None)
    sides(h, -1.95, wave=0.08, waves=1.6)
    fringe(h)
    gold, gem, feather = h.strip(["b57a1f", "e8b445", "ffe08a"]), h.strip(["1668c9", "3fb0ff", "c6efff"]), h.strip(["ead2b4", "fffaf2", "ffffff"])
    with h.toned(0.25, 0.45):
        braid(h, [spot(80, 0.36, 0.78), onto(spot(60, 0.60, 0.6)) * 1.09, onto(np.array([0.36, 0.72, -0.50])) * 1.09, onto(np.array([0.0, 0.74, -0.54])) * 1.09, onto(np.array([-0.36, 0.72, -0.50])) * 1.09, onto(spot(-60, 0.60, 0.6)) * 1.09, spot(-80, 0.36, 0.78)], 0.25, None, 12)
    outline = np.array([(0, 0), (0.07, 0.10), (0.10, 0.30), (0.05, 0.52), (0, 0.60), (-0.03, 0.42), (-0.05, 0.15)])
    for s in (-1, 1):
        root = pin(s * 78, 0.36, 0.14)
        for k in range(5):
            h.solid(outline * [s, 1] * (1.0 - k * 0.10), 0.035, root.on((s * 0.02, 0.02, 0.05 - k * 0.018), z=-s * (4 + k * 17)), feather, bevel=0.3)
        h.gem(root.on((0, 0, -0.04)), 0.30, 0.18, 0.08, gem, gold)
        for k in range(2):
            h.egg((0.055,) * 3, root.on((0, -0.23 - k * 0.22, -0.02)), gold, n=4)
            h.gem(root.on((0, -0.33 - k * 0.22, -0.02)), 0.13, 0.09, 0.05, gem, gold)
    h.gem(Place(onto(np.array([0, 0.72, -0.56])) * 1.09 + [0, 0.02, -0.13], turn(x=38)), 0.24, 0.24, 0.07, gem, gold)
    return h


def spiked_fade():
    h = Mane("SpikedFade", ["453a30", "6c5d4b", "97836a", "c4b293"], seed=22, gloss=0.08)
    skin = head(spread((0, 0.40), (30, 0.38), (50, 0.18), (64, -0.02), (80, -0.16), (120, -0.34), (180, -0.44)), size=lambda a, y: 0.875 + 0.10 * ease(y, 0.0, 0.5))
    h.lay(skin, 1.0, band=h.under(["6c5d4b", "5c4f41", "a08a72", "d9b99a"], 0.95), rows=16, lift=0.0)
    top = head(spread((0, 0.40), (40, 0.38), (70, 0.30), (180, 0.16)), size=lambda a, y: 0.88 + 0.08 * ease(y, 0.15, 0.6), part=lambda a: (0.0, 0.15))
    h.lay(top, 0.98, lift=0.0, inside=False)
    count = 74
    for k in range(count):  # tufts that stand up and lean to the front and to one side
        a, s = (k * 137.5) % 360 - 180, 0.12 + 0.86 * math.sqrt((k + 0.5) / count)
        p, n, _ = (q[0] for q in top.at(np.array([(a + 180) / 360]), np.array([s])))
        way = unit(n * (0.62 - 0.12 * s) + np.array([0.30 * math.sin(k * 2.1) + p[0] * 0.55, 0.42, -0.42 + 0.45 * p[2]]))
        long = h.rng.uniform(0.22, 0.32) * (1.12 - 0.35 * s)
        bend = unit(way * 0.7 + np.array([0.5 * math.sin(k * 3.7), -0.35, -0.35]))
        points = [p - n * 0.03, p + way * long * 0.5, p + way * long * 0.85 + bend * long * 0.35]
        sheet = rope(points, [0.10, 0.115, 0.08, 0.004], [0.07, 0.075, 0.045, 0.003], count=12, face=tuple(n + [0.01, 0, 0.02]))
        h.lay(sheet, 1.0, band=h.pick(), columns=7, rows=6, lift=0.0, inside=False)
    return h


def rose_sweep():
    h = Mane("RoseSweep", ["b98ba0", "dfb6c4", "f7dbe3", "d5b4e2"], seed=23, gloss=0.3)
    mop(h, spread((0, -0.2), (52, -0.2), (64, -0.52), (100, -0.60), (180, -0.80)), first=48, last=312, layers=((18, 0.30, 1.0, 0.08), (16, 0.21, 0.84, 0.2), (12, 0.12, 1.0, 0.3)), flick=(0.04, 0.16), curl=(0.0, 0.05), tuck=spread((0, 0), (180, 0.08)))
    swept(h, at=-0.22, open_=26, right=spread((0, 0.42), (14, 0.32), (28, 0.16), (42, -0.16), (52, -0.55), (62, -0.80)), left=spread((0, 0.42), (14, 0.30), (30, 0.10), (62, -0.40)))
    return h


def frost_wolf():
    h = Mane("FrostWolf", ["5a78c6", "86a4ea", "b3c8fb", "e4eeff"], seed=24, reach=3.4)
    long = across(behind(-2.2, 0.88, flare=0.16, room=1.02)).wavy(0.08, 1.7, 0.40, 0.8)
    layers(h, long)
    sides(h, -1.7, wave=0.07, waves=1.5)
    fringe(h, spread((0, 0.06), (8, 0.20), (14, 0.28), (26, 0.25), (36, 0.0), (50, -0.26), (62, -0.42)))
    wolf_ears(h, h.strip(["7f9ce6", "b9ccfb", "e4eeff"]), h.strip(["f3f6ff", "ffffff"]))
    with h.toned(0.25, 0.45):
        braid(h, [spot(70, 0.40, 0.75), spot(108, 0.34, 0.83), spot(145, 0.28, 0.85), spot(180, 0.26, 0.85), spot(215, 0.28, 0.85), spot(252, 0.34, 0.83), spot(290, 0.40, 0.75)], 0.26, None, 12)
    petals, heart, gold, thread, satin = h.strip(["9fb6ff", "ffffff"]), h.strip(["e8b445", "ffe08a"]), h.strip(["b57a1f", "ffe08a"]), h.strip(["2747a0", "6f95f0"]), h.strip(["2747a0", "4a78e0"])
    knot = pin(66, 0.36, 0.13)
    h.bow(knot.on((0, -0.14, 0.03)), 0.7, "4a78e0", "2747a0")
    for k in range(2):
        h.ribbon(knot.points([(0, -0.18, 0.0), (0.06 + k * 0.10, -0.40, -0.03), (0.02 + k * 0.16, -0.68, -0.01)]), 0.13, satin, face=knot.r @ np.array([0, 0, -1]), roll=20)
    h.flower(knot.on((0, 0.04, -0.07)), 0.44, petals, heart)
    h.beads(knot.on((-0.05, -0.20, -0.09)), 4, 0.065, 0.065, gold)
    h.tassel(knot.on((-0.05, -0.46, -0.09)), 0.7, gold, thread)
    return h


def wolf_ears(h, fur, inner, at=0.44, tall=0.54, wide=0.46, lean=20):
    """Ears that stand on the hair, with tufts inside."""
    for s in (-1, 1):
        root = Place((s * at, 0.70, -0.06), turn(x=-6, z=-s * lean, y=-s * 16))
        side = np.array([(-0.5 * wide, -0.10), (-0.50 * wide, 0.28 * tall), (-0.26 * wide, 0.74 * tall), (0, tall), (0.22 * wide, 0.76 * tall), (0.46 * wide, 0.30 * tall), (0.5 * wide, -0.10)])
        h.solid(side, 0.17, root.on((0, 0, 0.09)), fur, bevel=0.10)
        h.solid(side * [0.70, 0.76] + [0, 0.05], 0.03, root.on((0, 0, -0.085)), inner, bevel=0.2)
        for k in range(5):  # fur inside, and hair around the foot
            x = (k - 2) * 0.07
            way = root.points([(x, -0.06, -0.09), (x * 1.1, 0.14, -0.15), (x * 0.7, 0.32 - abs(x), -0.11)])
            h.lay(rope(way, [0.045, 0.05, 0.003], [0.015, 0.02, 0.003], count=8), 1.0, band=fur, columns=6, rows=6, lift=0.0, inside=False)


def silver_sage():
    h = Mane("SilverSage", ["a3abb2", "ced5d9", "eff3f4", "ffffff"], seed=25, reach=3.6, contrast=0.8, deep=0.72)
    long = across(behind(-2.7, 0.80, flare=0.08))
    layers(h, long)
    sides(h, -2.1, first=46, last=64, count=3, thin=2, width=0.17, near=0.56, far=0.74)
    tie = np.array([0.0, 0.84, 0.16])
    with h.toned(0.32, 0.20):
        pulled(h, halfup(), tie, 34, 0.23, room=1.05, rise=0.03)
    bun(h, (0, 1.08, 0.18), 0.27, lean=10)
    tie_band(h, Place((0, 0.88, 0.17), turn(x=96)), 0.17, h.strip(["5b7a86", "9fc0c8"]), 0.05)
    swept(h, at=0.0, open_=30, right=spread((0, 0.44), (14, 0.36), (28, 0.18), (42, -0.10), (54, -0.36), (62, -0.50)))
    return h


def tide_locs():
    h = Mane("TideLocs", ["2d1611", "4f291f", "744134", "a2634c"], seed=26, gloss=0.10)
    tie = np.array([0.0, 0.72, 0.46])
    pulled(h, hairline(), tie, 26, 0.26, thin=0)
    bone, blue, leather = h.strip(["c9b592", "f0e4c8"]), h.strip(["23577a", "4f9ecb"]), h.strip(["3a2016", "7a4a30"])

    def loc(points, r=0.085):
        shift = h.rng.uniform(0, 6)
        h.tube(points, lambda t: r * (1 - 0.35 * t ** 3) * (1 + 0.14 * np.sin(t * 34 + shift) + 0.07 * np.sin(t * 71 + shift)) * np.clip((1 - t) * 9, 0.15, 1), h.pick(), n=22, ring=8)

    def cuff(points, at, r, band, long=0.10):
        c = curve(points, 100)
        k = int(at * 100)
        w = max(2, int(long * 25))
        h.tube([c[k - w], c[k], c[k + w]], r, band, n=3, ring=10)
    with h.tail([tie, tie + (0, 0.05, 0.40), tie + (0, -0.70, 0.55), tie + (0, -1.7, 0.48)]):
        for k in range(17):
            a, ring = k * 2.399, (k % 3) * 0.5
            x, y = math.sin(a) * (0.10 + 0.05 * ring), math.cos(a) * 0.08
            wide = math.sin(a) * (0.32 + 0.16 * ring)
            way = [tie + (x, y, 0), tie + (x * 1.8, 0.16 + y, 0.20), tie + (wide * 0.8, 0.02 + y, 0.38 + 0.05 * math.cos(a)), tie + (wide, -0.75, 0.42 + 0.10 * math.cos(a)), tie + (wide * 1.1, -1.45 - 0.35 * (k % 4) / 3, 0.40 + 0.08 * math.cos(a))]
            loc(way)
            if k % 3 == 0:
                for j, band in enumerate((bone, blue, bone)):
                    cuff(way, 0.66 + j * 0.06, 0.115, band)
            elif k % 5 == 0:
                cuff(way, 0.6, 0.112, leather, 0.16)
    tie_band(h, Place(tie + (0, 0.06, 0.10), turn(x=20)), 0.19, leather, 0.06)
    for k in range(8):
        a = k * TAU / 8
        h.egg((0.09, 0.09, 0.09), Place(tie + (0, 0.06, 0.10), turn(x=20)).on((math.cos(a) * 0.26, math.sin(a) * 0.26, 0)), blue if k % 2 else bone, n=5)
    for side in (-1, 1):
        for k, (a, long) in enumerate(((44, -1.05), (56, -1.30))):
            way = [onto(spot(side * a, 0.52, 0.6)), spot(side * (a + 2), 0.22, 0.76), spot(side * (a + 4), -0.20, 0.80), (side * (0.60 + k * 0.17), -0.66, -0.70), (side * (0.58 + k * 0.17), long, -0.74)]
            with h.tail(way[2:]):
                loc(way, 0.08)
                cuff(way, 0.68, 0.108, bone if k else leather)
                cuff(way, 0.76, 0.106, blue)
    return h


def storm_shag():
    h = Mane("StormShag", ["332c30", "5a5054", "8f8589", "d8cfd1"], seed=27, reach=2.6)
    long = across(behind(-1.45, 0.88, first=58, flare=0.16, room=1.06))
    layers(h, long, flick=(0.05, 0.26), curl=(0.0, 0.12))
    sides(h, -1.35, flick=0.05, width=0.18, uneven=0.25)
    mop(h, spread((0, -0.1), (60, -0.1), (90, -0.22), (180, -0.30)), first=52, last=308, layers=((16, 0.28, 1.0, 0.25), (14, 0.17, 0.9, 0.35)), lay=0.4, flick=(0.10, 0.30), curl=(0.02, 0.16), rise=0.06, up=0.05, size=lambda a, y: 1.07)
    swept(h, at=0.02, open_=26, flick=(0.02, 0.10), uneven=0.2)
    strays(h, long, 10)
    return h


BLACK = ["15141a", "26242e", "3f3c4a", "5d596c"]
SHORT = spread((0, -0.2), (54, -0.2), (66, -0.50), (100, -0.50), (180, -0.74))


def shaggy(h, hem=SHORT, flick=(0.05, 0.20), curl=(0.0, 0.10), up=0.02, wide=1.02, layers=((20, 0.27, 1.0, 0.10), (18, 0.21, 0.80, 0.25), (15, 0.13, 1.0, 0.35)), **how):
    """Short, loose hair with ends that point away from the head."""
    return mop(h, hem, first=48, last=312, layers=layers, flick=flick, curl=curl, up=up, size=lambda a, y: wide, taper=1.4, **how)


def raven_spikes():
    h = Mane("RavenSpikes", BLACK, seed=31, gloss=0.28)
    shaggy(h)
    fringe(h, spread((0, 0.04), (7, 0.16), (13, 0.28), (24, 0.22), (34, 0.0), (48, -0.18), (62, -0.34)), flick=(0.0, 0.07), uneven=0.14, count=10)
    return h


def copper_sweep():
    h = Mane("CopperSweep", ["8a3f10", "bf691f", "e89a45", "ffc98a"], seed=32, gloss=0.3)
    mop(h, spread((0, -0.2), (50, -0.2), (62, -0.62), (100, -0.68), (180, -0.80)), first=46, last=314, layers=((19, 0.30, 1.0, 0.06), (16, 0.21, 0.86, 0.2), (12, 0.12, 1.0, 0.3)), flick=(-0.02, 0.05), size=lambda a, y: 1 + 0.05 * ease(-y, -0.2, 0.3), tuck=spread((0, 0), (90, 0.08), (180, 0.10)))
    swept(h, at=-0.26, open_=34, high=0.52, right=spread((0, 0.50), (16, 0.44), (30, 0.30), (44, 0.0), (54, -0.32), (62, -0.50)), left=spread((0, 0.48), (14, 0.36), (30, 0.12), (62, -0.42)), rise=0.05, flick=(0.0, 0.06))
    return h


def moon_braids():
    h = Mane("MoonBraids", ["b3aed0", "d7d3ea", "f5f3fd", "d3c6f6"], seed=34, reach=3.6, contrast=0.8)
    long = across(behind(-2.4, 0.86, flare=0.14)).wavy(0.05, 1.6, 0.45, 0.6)
    layers(h, long)
    fringe(h, spread((0, 0.02), (9, 0.20), (15, 0.28), (26, 0.22), (40, -0.06), (62, -0.30)))
    with h.toned(0.25, 0.45):
        braid(h, [spot(62, 0.44, 0.74), spot(102, 0.38, 0.83), spot(142, 0.32, 0.85), spot(180, 0.30, 0.85), spot(218, 0.32, 0.85), spot(258, 0.38, 0.83), spot(298, 0.44, 0.74)], 0.26, None, 12)
    stone, gold = h.strip(["5f8fe0", "bfe0ff"]), h.strip(["b9964a", "ffe9b0"])
    h.gem(Place((0, 0.30, 0.99), turn(y=180)), 0.24, 0.20, 0.09, stone, gold)
    for s in (-1, 1):
        way = [onto(spot(s * 52, 0.50, 0.6)), spot(s * 58, 0.20, 0.77), spot(s * 58, -0.18, 0.82), (s * 0.70, -0.62, -0.70), (s * 0.70, -1.05, -0.76), (s * 0.70, -1.45, -0.76)]
        end = [(s * 0.70, -1.45, -0.76), (s * 0.70, -1.66, -0.78), (s * 0.70, -1.98, -0.77)]
        with h.tail(way[2:] + end[1:]):
            braid(h, way, 0.29, None, 9)
            tie_band(h, Place((s * 0.70, -1.46, -0.76), turn(x=90)), 0.085, gold, 0.04)
            h.gem(Place((s * 0.70, -1.46, -0.90)), 0.14, 0.12, 0.05, stone, gold)
            brush(h, end, 0.15)
        star(h, pin(s * 50, 0.40, 0.14), 0.9, gold)
    return h


def hime_veil():
    h = Mane("HimeVeil", ["131218", "24222b", "3b3845", "5b5768"], seed=35, reach=3.7, gloss=0.36)
    long = across(behind(-2.7, 0.84, flare=0.10))
    h.lay(long, 0.97, rows=20)
    h.comb(long, 19, 0.32, rise=(0.02, 0.04), uneven=0.03, taper=6, full=0.8, end=0.35, n=17)
    h.comb(long, 15, 0.18, rise=(0.05, 0.08), uneven=0.08, taper=4, full=0.7, n=16)
    sides(h, -0.72, first=40, last=66, near=0.56, far=0.74, count=5, width=0.18, uneven=0.03, lay=0.95, thin=0)
    fringe(h, BLUNT, taper=6, thin=6, uneven=0.015, full=0.75, aside=0.0)
    return h


def ronin_tail():
    h = Mane("RoninTail", ["2b1913", "4c2f25", "734a3a", "a37258"], seed=36, reach=2.0)
    tie = np.array([0.0, 0.76, 0.42])
    pulled(h, hairline(), tie, 40, 0.19, room=1.02)
    tail(h, [tie * [1, 1, 0.94], tie + (0.02, 0.20, 0.10), tie + (0.06, 0.22, 0.34), tie + (0.10, -0.06, 0.56), tie + (0.12, -0.45, 0.56)], [0.09, 0.19, 0.26, 0.23, 0.04], [0.09, 0.16, 0.20, 0.17, 0.04], count=10, uneven=0.3, flick=(0.06, 0.22), curl=0.04, taper=1.2)
    leather = h.strip(["3a160b", "7a3a20"])
    for k in (0, 1):
        tie_band(h, Place(tie + (0, 0.05 + k * 0.05, 0.03 + k * 0.03), turn(x=58)), 0.12, leather, 0.035)
    fringe(h, spread((30, 0.24), (40, 0.04), (52, -0.24), (62, -0.46)), first=26, last=60, count=18, thin=12, part=(0.05, -0.20), flick=(0.0, 0.10), uneven=0.2, lay=0.3)
    fringe(h, spread((30, 0.24), (40, 0.04), (52, -0.24), (62, -0.46)), first=-60, last=-26, count=18, thin=12, part=(-0.05, -0.20), flick=(0.0, 0.10), uneven=0.2, lay=0.3)
    fringe(h, spread((0, 0.10), (12, 0.30)), first=-14, last=6, count=14, thin=6, part=(0.0, -0.20), drift=lambda a: np.asarray(a) * 0 - 12, lay=0.2, flick=(0.02, 0.08))
    nape = head(spread((0, -0.80), (180, -0.82)), size=lambda a, y: 0.93, first=120, last=240)
    h.comb(nape, 9, 0.20, s=(0.55, 1.0), rise=(0.0, 0.03), uneven=0.2, flick=(0.02, 0.10), n=8)
    return h


def crystal_braids():
    h = Mane("CrystalBraids", ["a3add2", "cdd5ee", "f3f6ff", "bccbf6"], seed=37, reach=3.0, contrast=0.8)
    long = across(behind(-1.75, 0.92, flare=0.18, room=1.05)).wavy(0.12, 1.9, 0.36, 0.9)
    layers(h, long, n=None, flick=(0.0, 0.08))
    fringe(h, spread((0, 0.04), (9, 0.22), (15, 0.28), (26, 0.22), (40, -0.04), (62, -0.30)), drift=lambda a: np.asarray(a) * 0.3)
    stone, gold = h.strip(["3f9fe0", "c6efff"]), h.strip(["b57a1f", "ffe08a"])
    for s in (-1, 1):
        way = [onto(spot(s * 48, 0.50, 0.6)), spot(s * 54, 0.22, 0.77), spot(s * 56, -0.14, 0.82), (s * 0.68, -0.56, -0.70), (s * 0.68, -0.98, -0.76)]
        end = [(s * 0.68, -0.98, -0.76), (s * 0.68, -1.18, -0.78), (s * 0.68, -1.48, -0.77)]
        with h.tail(way[2:] + end[1:]):
            braid(h, way, 0.27, None, 7)
            tie_band(h, Place((s * 0.68, -0.98, -0.76), turn(x=90)), 0.08, gold, 0.035)
            h.gem(Place((s * 0.68, -0.98, -0.89)), 0.16, 0.11, 0.06, stone, gold)
            brush(h, end, 0.14)
        root = pin(s * 66, 0.34, 0.15)
        star(h, root.on((0, 0.04, -0.02)), 1.15, gold, 1.6)
        for k, y in enumerate((-0.16, -0.34, -0.50)):
            h.gem(root.on((0, y, -0.03)), 0.17 if k % 2 == 0 else 0.11, 0.11 if k % 2 == 0 else 0.07, 0.06, stone, gold)
    return h


def ember_cut():
    h = Mane("EmberCut", ["120f12", "221c1f", "3a2f33", "54464a"], seed=38, gloss=0.28)
    red = h.shades(["7a0f10", "c4231c", "f04a34", "ff8a5c"], 3)

    def bands(a):
        a = (a + 180) % 360 - 180
        return red if 14 < a < 26 or -36 < a < -27 or abs(a) in range(50, 60) else None
    low = across(behind(-0.98, 0.66, first=70, flare=0.05, back=0.70, room=0.94))
    h.lay(low, 0.9, band=h.under(["7a0f10", "c4231c", "f04a34"], 0.7), rows=16)
    h.comb(low, 15, 0.24, rise=(0.0, 0.02), uneven=0.16, bands=red, flick=(0.0, 0.12), taper=1.4)
    mop(h, spread((0, -0.2), (54, -0.2), (66, -0.40), (100, -0.40), (180, -0.50)), first=48, last=312, layers=((18, 0.28, 1.0, 0.10), (16, 0.21, 0.80, 0.25), (13, 0.13, 1.0, 0.35)), flick=(0.05, 0.20), curl=(0.0, 0.10), size=lambda a, y: 1.05, rise=0.04, lay=0.75)
    fringe(h, spread((0, -0.02), (7, 0.14), (13, 0.28), (24, 0.24), (34, 0.0), (48, -0.24), (62, -0.42)), bands=bands, flick=(0.0, 0.07), uneven=0.12)
    sides(h, -0.82, first=48, last=66, near=0.60, far=0.74, count=3, thin=3, width=0.17, bands=red, flick=0.06, uneven=0.2, start=(0, -0.05), room=1.02)
    return h


def cloud_fluff():
    h = Mane("CloudFluff", ["bcb7c6", "dedbe6", "f7f5fb", "ffffff"], seed=41, contrast=0.8)
    shaggy(h, spread((0, -0.2), (54, -0.2), (66, -0.56), (100, -0.60), (180, -0.84)), flick=(0.08, 0.28), curl=(0.02, 0.14), up=0.06, wide=1.07, layers=((20, 0.30, 1.0, 0.10), (19, 0.24, 0.74, 0.25), (17, 0.16, 0.95, 0.45)))
    fringe(h, spread((0, 0.08), (8, 0.20), (14, 0.28), (26, 0.22), (38, -0.02), (62, -0.38)), flick=(0.02, 0.10), uneven=0.14, size=lambda a, y: 1.04)
    antenna(h, 0.8, -1)
    return h


def mint_tail():
    h = Mane("MintTail", ["3a9c96", "72cfc4", "b5f2e6", "b9c8fa"], seed=42, gloss=0.32)
    bob(h, spread((0, -0.2), (52, -0.25), (64, -0.52), (100, -0.60), (180, -0.76)), flick=(0.0, 0.10))
    tie = np.array([0.72, 0.50, -0.02])
    tail(h, [tie * [0.95, 1, 1], tie + (0.22, 0.10, 0.02), tie + (0.44, -0.14, 0.04), tie + (0.50, -0.60, 0.02), tie + (0.40, -1.15, 0.0)], [0.10, 0.22, 0.32, 0.32, 0.05], [0.10, 0.20, 0.26, 0.26, 0.05], count=11, wave=0.05, waves=1.2, uneven=0.25, flick=(0.02, 0.12))
    fringe(h, spread((0, 0.14), (10, 0.27), (24, 0.24), (36, 0.0), (50, -0.26), (62, -0.42)))
    satin, trim = h.strip(["3b2f8a", "6a58cf"]), h.strip(["b57a1f", "ffd977"])
    knot = Place(tie + (0.08, 0.10, -0.20), turn(y=-34))
    for k in range(2):
        h.ribbon(knot.points([(0, 0, 0), (0.06 + k * 0.12, -0.34, -0.03), (0.02 + k * 0.10, -0.66, 0.0), (0.10 + k * 0.10, -0.95, 0.02)]), 0.15, satin, face=(0.4, 0, -1), roll=16)
    h.bow(knot, 1.1, "6a58cf", "3b2f8a")
    h.gem(knot.on((0, 0, -0.10)), 0.16, 0.16, 0.06, trim, trim)
    return h


def cream_pup():
    h = Mane("CreamPup", ["cbb083", "ead6ad", "fdf3dc", "ffffff"], seed=43, contrast=0.8)
    mint = h.shades(["3fa08e", "74d2be", "b8f3e4"], 2)

    def bands(a):
        a = (a + 180) % 360 - 180
        return mint if 40 < a < 50 or -26 < a < -18 or 150 < a < 162 or -100 < a < -92 else None
    shaggy(h, spread((0, -0.3), (52, -0.4), (64, -0.70), (100, -0.68), (180, -0.98)), flick=(0.03, 0.16), wide=1.03, bands=bands)
    fringe(h, bands=bands, flick=(0.0, 0.05))
    sides(h, -0.95, first=46, last=64, near=0.60, far=0.74, count=3, thin=2, width=0.17, bands=None, flick=0.05, uneven=0.2, room=1.02)
    wolf_ears(h, h.strip(["d9c193", "f6e8ca"]), h.strip(["74d2be", "c8f7ec"]), 0.47, 0.50, 0.50, 24)
    for z in (0, 1):
        clip(h, pin(-60, 0.20 - z * 0.10, 0.12, z=14), "2a2832", 0.28)
    return h


def imp_twins():
    h = Mane("ImpTwins", ["6e52b4", "9c80de", "c9b5fb", "ecdfff"], seed=44, reach=3.6)
    orange, dark = h.shades(["c4552a", "f58a50", "ffb98a"], 2), h.shades(["1f1838", "3b2f66", "5e4d96"], 2)
    band, horn = h.strip(["1f6e66", "3fb3a4"]), h.strip(["1c1526", "3a2d4e", "574470"], gloss=0.2)
    skull(h)
    for s in (-1, 1):
        tie = np.array([s * 0.70, 0.54, 0.12])
        pulled(h, half(s), tie, 20, 0.22, thin=12)
        way = over_shoulder(tie, s, -2.35, 0.24)
        sheet = tail(h, way, [0.10, 0.22, 0.32, 0.32, 0.29, 0.20, 0.06], [0.10, 0.20, 0.27, 0.26, 0.23, 0.16, 0.05], count=12, bands=lambda u: orange if 0.40 < u < 0.52 else dark if 0.08 < u < 0.16 else None, uneven=0.14, roll=20)
        middle = np.array(way[5])
        with_tail = len(h.tails) - 1
        h.chain = with_tail
        tie_band(h, Place(middle, turn(x=90)), 0.19, band, 0.055)
        h.chain = -1
        tie_band(h, Place(tie + (s * 0.05, 0.03, 0), turn(y=90)), 0.13, band, 0.055)
        h.tube([(s * 0.32, 0.72, -0.28), (s * 0.40, 0.96, -0.32), (s * 0.54, 1.14, -0.32), (s * 0.66, 1.32, -0.28), (s * 0.64, 1.50, -0.22)], lambda t: 0.12 * (1 - t ** 1.6 * 0.94), horn, n=16, ring=10)
    fringe(h, bands=lambda a: orange if 6 < a < 16 else None, flick=(0.0, 0.05))
    sides(h, -0.95, first=48, last=64, near=0.58, far=0.70, count=2, thin=2, width=0.15, flick=0.04)
    return h


def lilac_curls():
    h = Mane("LilacCurls", ["8a72c2", "b29ae2", "dccbfd", "f8e6fa"], seed=45, reach=2.6, gloss=0.3)
    long = across(behind(-1.30, 0.98, flare=0.24, room=1.06)).wavy(0.11, 1.6, 0.36, 0.7)
    layers(h, long, n=None, flick=(0.0, 0.10))
    sides(h, -1.15, wave=0.10, waves=1.3, near=0.54, far=0.92, width=0.25, room=1.04)
    fringe(h)
    antenna(h, 0.7)
    gold, stone = h.strip(["b57a1f", "ffe08a"]), h.strip(["3f9fe0", "c6efff"])
    band = [onto(spot(a, 0.46, 0.7)) * [1.15, 1, 1.15] for a in np.linspace(-100, 100, 17)]
    h.tube(band, 0.024, gold, n=24, ring=6)
    h.tube([p + (0, 0.07 + 0.03 * math.sin(i), 0) for i, p in enumerate(band)], 0.016, gold, n=24, ring=5)
    h.gem(Place(band[8] + np.array([0, 0.02, -0.03])), 0.24, 0.15, 0.08, stone, gold)
    for s in (-1, 1):
        for k in range(3):
            h.solid(np.array([(0, 0), (0.05, 0.08), (0.03, 0.2), (0, 0.26), (-0.03, 0.2), (-0.05, 0.08)]), 0.03, pin(s * (86 + k * 9), 0.46, 0.12, z=-s * (30 + k * 18)), gold, bevel=0.3)
    return h


def rose_curls():
    h = Mane("RoseCurls", ["bd6282", "e48fab", "ffc0d1", "ffe8ee"], seed=46, reach=2.6, gloss=0.3)
    long = across(behind(-1.35, 0.94, flare=0.22, room=1.05)).wavy(0.11, 1.7, 0.36, 0.6)
    layers(h, long, n=None, flick=(0.0, 0.08))
    sides(h, -1.25, wave=0.10, waves=1.5, near=0.54, far=0.88, width=0.24)
    fringe(h, spread((0, 0.245), (34, 0.24), (44, 0.0), (62, -0.32)), taper=4, thin=7, uneven=0.03, full=0.65)
    for s in (-1, 1):
        h.bow(pin(s * 66, 0.16, 0.16), 0.62, "c9557a", "8a2f4e")
    return h


def tide_bob():
    h = Mane("TideBob", ["0e3a47", "1c6172", "2f8c9c", "63bcc6"], seed=47, gloss=0.32)
    coral = h.shades(["b5472e", "e8744e", "ffac8a"], 3)
    low = across(behind(-0.98, 0.70, first=62, flare=0.05, back=0.70, room=0.94))
    h.lay(low, 0.86, band=h.under(["b5472e", "e8744e"], 0.75), rows=16)
    h.comb(low, 14, 0.27, rise=(0.0, 0.03), uneven=0.10, bands=coral, flick=(0.0, 0.10), taper=1.5)
    h.comb(low, 9, 0.15, rise=(0.03, 0.05), uneven=0.16, bands=coral, flick=(0.02, 0.12))
    bob(h, spread((0, -0.30), (52, -0.30), (64, -0.62), (100, -0.60), (130, -0.64), (180, -0.60)), wide=0.12, curl_in=0.06)
    fringe(h, spread((0, 0.16), (10, 0.27), (24, 0.25), (36, 0.0), (50, -0.30), (62, -0.50)), bands=lambda a: coral if 2 < a < 12 else None)
    sides(h, -0.86, first=44, last=58, near=0.60, far=0.70, count=2, thin=1, width=0.15, bands=coral, room=1.0)
    return h


def ivory_fox():
    h = Mane("IvoryFox", ["bdb6b2", "dedad5", "f7f4f1", "ffffff"], seed=48, reach=4.4, contrast=0.85)
    long = across(behind(-3.3, 0.88, flare=0.22, room=1.02)).wavy(0.09, 2.2, 0.36, 0.8)
    layers(h, long, n=None)
    sides(h, -2.5, wave=0.09, waves=1.9, near=0.52, far=0.84, width=0.22)
    fringe(h, spread((0, 0.06), (8, 0.20), (14, 0.28), (26, 0.25), (36, 0.0), (50, -0.26), (62, -0.42)))
    wolf_ears(h, h.strip(["d9d4cf", "ffffff"]), h.strip(["f0b9b9", "ffe3e0"]), 0.45, 0.62, 0.44, 20)
    satin = h.strip(["1d1a1f", "3a3439"])
    for s in (-1, 1):
        h.bow(pin(s * 56, 0.46, 0.13, z=-s * 14), 0.5, "3a3439", "1d1a1f")
    strays(h, long, 8)
    return h


def cocoa_pup():
    h = Mane("CocoaPup", ["553629", "805845", "a97d65", "d0a68c"], seed=49)
    shaggy(h, spread((0, -0.3), (52, -0.35), (64, -0.64), (100, -0.66), (180, -0.90)), flick=(0.05, 0.22), curl=(0.02, 0.12), wide=1.08, up=0.03, layers=((19, 0.32, 1.0, 0.10), (18, 0.24, 0.80, 0.25), (15, 0.15, 1.0, 0.4)))
    fringe(h, spread((0, 0.14), (10, 0.27), (24, 0.24), (36, 0.0), (50, -0.26), (62, -0.42)), flick=(0.0, 0.06))
    dark = h.under(["4a2f23", "5b3a2c", "7a5242"], 1.0)
    for s in (-1, 1):  # ears that fold over and hang down beside the head
        way = np.array([(0.34, 0.78, -0.10), (0.60, 0.90, -0.16), (0.88, 0.70, -0.22), (0.99, 0.34, -0.24), (0.97, -0.06, -0.20)]) * [s, 1, 1]
        h.lay(rope(way, [0.16, 0.21, 0.26, 0.22, 0.04], [0.05, 0.065, 0.08, 0.07, 0.02], count=22, face=(s * 0.85, 0.25, -0.50)), 1.0, band=dark, columns=16, rows=14, lift=0.0, inside=False)
    return h


def nightshade():
    h = Mane("NightshadeFall", ["141016", "29202c", "4a2a40", "a23a62"], seed=50, reach=2.7, gloss=0.3)
    long = across(behind(-1.75, 0.86, flare=0.12, room=1.02)).wavy(0.05, 1.3, 0.45, 0.6)
    layers(h, long, flick=(0.0, 0.10))
    sides(h, -1.0, near=0.56, far=0.78, flick=0.05, uneven=0.25)
    swept(h, at=0.0, open_=26, right=spread((0, 0.46), (12, 0.30), (26, 0.14), (40, -0.12), (52, -0.34), (62, -0.46)))
    fringe(h, spread((0, -0.06), (6, 0.30)), first=-4, last=5, count=16, thin=0, part=(0.02, -0.30), lay=0.1, width=0.15, flick=(0.0, 0.05))
    return h


def ink_mess():
    h = Mane("InkMess", ["131219", "252330", "403d50", "646079"], seed=51, gloss=0.28)
    shaggy(h, flick=(0.05, 0.22), curl=(0.02, 0.12), wide=1.05, up=0.04)
    fringe(h, spread((0, -0.02), (7, 0.12), (13, 0.28), (24, 0.22), (34, -0.02), (48, -0.22), (62, -0.36)), flick=(0.0, 0.08), uneven=0.16, drift=lambda a: np.asarray(a) * 0 + 6)
    antenna(h, 0.7, 1)
    return h


def ink_curls():
    h = Mane("InkCurls", ["16131a", "2a2530", "463f4d", "6f6678"], seed=52, gloss=0.3)
    mop(h, spread((0, -0.3), (50, -0.35), (62, -0.70), (100, -0.68), (180, -0.86)), first=46, last=314, layers=((20, 0.28, 1.0, 0.08), (18, 0.22, 0.84, 0.25), (14, 0.14, 1.0, 0.35)), flick=(0.02, 0.14), curl=(0.0, 0.10), size=lambda a, y: 1.05 + 0.06 * ease(-y, -0.2, 0.4), wave=(0.10, 1.5, 0.30, 5.0), n=20)
    swept(h, at=0.12, open_=22, left=spread((0, 0.42), (12, 0.28), (26, 0.08), (40, -0.2), (62, -0.5)), right=spread((0, 0.42), (12, 0.34), (26, 0.12), (40, -0.2), (62, -0.5)))
    return h


def ink_crop():
    h = Mane("InkCrop", ["14141a", "26262f", "3e3e4c", "5e5e70"], seed=53, gloss=0.34)
    mop(h, spread((0, -0.1), (52, -0.1), (64, -0.42), (100, -0.40), (180, -0.62)), first=48, last=312, layers=((20, 0.27, 1.0, 0.06), (18, 0.2, 0.84, 0.2), (12, 0.12, 1.0, 0.3)), flick=(0.0, 0.06), tuck=spread((0, 0), (180, 0.10)))
    fringe(h, spread((0, 0.10), (9, 0.24), (15, 0.28), (24, 0.22), (34, 0.06), (48, -0.10), (62, -0.30)), drift=lambda a: np.asarray(a) * 0 + 8, uneven=0.10)
    return h


def frost_spikes():
    h = Mane("FrostSpikes", ["9db8de", "cddcf3", "f4f8ff", "ffffff"], seed=54, contrast=0.85)
    blue = h.shades(["1c4fa3", "3f83dd", "8fc0ff"], 3)

    def bands(a):
        a = (a + 180) % 360 - 180
        return blue if any(low < a < low + 9 for low in (14, 52, 96, 140, -30, -70, -116, -160)) else None
    shaggy(h, spread((0, -0.2), (54, -0.2), (66, -0.52), (100, -0.54), (180, -0.80)), flick=(0.10, 0.32), curl=(0.04, 0.16), up=0.07, wide=1.05, bands=bands)
    fringe(h, spread((0, 0.04), (7, 0.18), (13, 0.28), (24, 0.24), (34, 0.0), (48, -0.18), (62, -0.34)), flick=(0.02, 0.10), uneven=0.14, bands=bands)
    return h


def ink_spikes():
    h = Mane("InkSpikes", ["121117", "22202b", "3a3747", "5c586c"], seed=55, gloss=0.24)
    shaggy(h, spread((0, -0.25), (54, -0.25), (66, -0.60), (100, -0.62), (180, -0.92)), flick=(0.08, 0.28), curl=(0.02, 0.16), up=0.06, wide=1.08, layers=((20, 0.30, 1.0, 0.10), (18, 0.26, 0.72, 0.22), (15, 0.20, 0.62, 0.15)))
    fringe(h, spread((0, -0.04), (7, 0.12), (13, 0.28), (24, 0.22), (34, -0.04), (48, -0.24), (62, -0.42)), flick=(0.02, 0.12), uneven=0.16, count=10, width=0.3)
    return h


def ghost_fish():
    h = Mane("GhostFish", ["bab8d4", "dcdbec", "f7f6fd", "ffffff"], seed=57, contrast=0.8)
    lime, violet = h.shades(["5f9a2a", "9bd84a", "d4f79a"], 2), h.shades(["5a3fae", "8f70e6", "c7b0ff"], 2)

    def bands(a):
        a = (a + 180) % 360 - 180
        return lime if 20 < a < 32 or -130 < a < -120 else violet if -12 < a < -4 or 118 < a < 128 or -56 < a < -48 else None
    bob(h, flick=(0.0, 0.10), bands=bands)
    fringe(h, bands=bands)
    sides(h, -1.02, first=44, last=58, near=0.60, far=0.72, count=2, thin=1, width=0.16, bands=lime, only=(1,))
    sides(h, -1.02, first=44, last=58, near=0.60, far=0.72, count=2, thin=1, width=0.16, bands=violet, only=(-1,))
    wolf_ears(h, h.strip(["cfcde2", "ffffff"]), h.strip(["7a5bd6", "c7b0ff"]), 0.45, 0.56, 0.46, 20)
    for s in (-1, 1):
        bun(h, (s * 0.92, 0.06, 0.18), 0.20)
        for k in range(3):
            root = np.array([s * 0.98, 0.04, 0.20])
            h.lay(rope([root, root + (s * 0.14, 0.06 - k * 0.10, 0.02), root + (s * 0.30, 0.10 - k * 0.16, 0.0)], [0.05, 0.05, 0.003], [0.02, 0.02, 0.003], count=8), 1.0, band=h.pick(lime if k == 1 else None), columns=6, rows=7, lift=0.0, deep=0.003)
        for z in (38, -38):
            clip(h, pin(s * 44, 0.36, 0.12, z=z), "2a2832", 0.26)
    c = np.array([(0, 0.78, 0.0), (0.0, 0.94, 0.0), (0.03, 1.0, 0), (0.16, 1.10, 0), (0.17, 1.22, 0), (0.08, 1.27, 0), (0.0, 1.20, 0), (-0.08, 1.27, 0), (-0.17, 1.22, 0), (-0.16, 1.10, 0), (-0.02, 0.99, 0)])
    h.tube(c, 0.026, h.bands[2], n=40, ring=6)
    return h


def scarlet_bob():
    h = Mane("ScarletBob", ["6d0f1a", "a81d2b", "de4050", "ff8a8a"], seed=58, gloss=0.32)
    bob(h, wide=0.10, curl_in=0.04, layers=((18, 0.32, 1.0, 0.06), (16, 0.22, 0.88, 0.2), (13, 0.13, 1.0, 0.3)), flick=(0.0, 0.12))
    fringe(h, spread((0, 0.10), (9, 0.25), (24, 0.24), (36, 0.0), (50, -0.32), (62, -0.52)), drift=lambda a: np.asarray(a) * 0 + 5)
    antenna(h, 0.7)
    return h


def teddy_waves():
    h = Mane("TeddyWaves", ["6a4530", "966a4a", "c1946c", "f0c492"], seed=59, reach=3.1)
    long = across(behind(-1.95, 0.92, flare=0.20, room=1.04)).wavy(0.13, 2.0, 0.36, 1.0)
    layers(h, long, n=None)
    sides(h, -1.55, wave=0.11, waves=1.7, width=0.24, near=0.52, far=0.86)
    fringe(h)
    with h.toned(0.25, 0.45):
        braid(h, [spot(-58, 0.42, 0.74), spot(-98, 0.36, 0.83), spot(-138, 0.28, 0.86), spot(-172, 0.20, 0.87)], 0.24, None, 8)
    h.bow(Place((0, 0.14, 0.92), turn(y=180)), 0.9, "7a5432", "4f331d")
    return h


NAMES = [n for n, f in list(globals().items()) if callable(f) and getattr(f, "__module__", "") == __name__ and f.__code__.co_argcount == 0]
