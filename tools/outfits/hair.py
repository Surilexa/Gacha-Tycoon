"""The hairstyles. They fit a head 1.2 studs across with its middle at the origin. An angle around the head is in degrees, 0 in
front and positive towards the wearer's right. A height on the head is in degrees too: 90 is the crown, 0 level with the eyes."""
import math
import numpy as np
from kit import *

def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


MIDDLE, REACH = np.array([0, 0.09, 0.05]), np.array([0.70, 0.70, 0.73])


def on(angle, height, lift=0.0):
    a, h = math.radians(angle), math.radians(height)
    flat = max(math.cos(h), 0) ** 0.75 * (1 + lift)
    return MIDDLE + np.array([math.sin(a) * flat * REACH[0], math.sin(h) * REACH[1] * (1 + lift), -math.cos(a) * flat * REACH[2]])


def over(start, end, count=4, arch=0.0, lift=0.0):
    """The way over the head from one (angle, height) to another."""
    return [on(start[0] + (end[0] - start[0]) * s, start[1] + (end[1] - start[1]) * s, lift + arch * math.sin(s * math.pi) + (end[2] if len(end) > 2 else 0) * s) for s in np.linspace(0, 1, count)]


def fit(p, front=0.70, back=0.80):
    """Keeps hair out of the shoulders: below the neck it lies in front of the body or behind it."""
    p = np.array(p, float)
    t = np.clip((-0.28 - p[1]) / 0.40, 0, 1)
    t = t * t * (3 - 2 * t)
    behind = p[2] >= -0.25
    want = (back if behind else front) * t
    if (p[2] < want) if behind else (p[2] > -want):
        p[2] = want if behind else -want
    return p


def hang(angle, top, bottom, count=6, flare=0.95, wave=0.0, turns=1.5, phase=0.0, curl=0.0, push=0.0, start=0.74):
    """Points that fall from the head on one side of it. wave swings it to the sides turns times, curl rolls up the end."""
    a = math.radians(angle)
    out, side = np.array([math.sin(a), 0, -math.cos(a)]), np.array([math.cos(a), 0, math.sin(a)])
    points = []
    count = max(count, int(turns * 8)) if wave else count
    for i in range(1, count + 1):
        s = i / count
        p = out * (start + (flare - start) * s) + side * (wave * min(s * 2, 1) * math.sin(s * turns * TAU + phase)) + np.array([push * s, top + (bottom - top) * s, 0.05])
        points.append(fit(p))
    if curl:
        k, last = abs(curl), points[-1]
        way = side * math.copysign(1, curl)
        for up, sideways, forth in ((-0.60, 0.35, 0.25), (-0.95, 1.05, 0.55), (-0.45, 1.70, 0.75), (0.10, 1.45, 0.75)):
            points.append(fit(last + np.array([0, up * k, 0]) + way * sideways * k + out * forth * k))
    return points


class Hair(Mesh):
    def __init__(self, name, stops, streaks=0.13, gloss=0.35, kinds=5, seed=0, edge=0.33):
        super().__init__("Hair_" + name)
        self.look = dict(streaks=streaks, gloss=gloss, edge=edge)
        self.bands = self.shades(stops, kinds, seed)
        self.turn = 0
        self.rng = np.random.default_rng(seed + 5)
        self.paths = []
        self.firm, self.tint = [], None  # shapes that keep their form, and which colours lie where on the head

    def shades(self, stops, kinds=4, seed=0, **more):
        """The same colours in slightly different lights, so that neighbouring locks can be told apart."""
        result = []
        for k in range(kinds):
            light = (0, -0.10, 0.07, -0.05, 0.12)[k % 5]
            made = [np.clip(rgb(s) * (1 + light) + (12 if light > 0 else 0), 0, 255) for s in stops]
            result.append(self.strip(made, seed=seed * 10 + k, **{**self.look, **more}))
        return result

    def pick(self, bands=None):
        self.turn += 1
        bands = bands or self.bands
        return bands[(self.turn * 2 + self.turn // 5) % len(bands)]

    def scalp(self, line, band=None, lift=-0.035, rows=9, sectors=18):
        """The hair close to the head. line gives how far down it goes at an angle."""
        self.line = line
        v, uv, f = [], [], []
        for s in range(sectors):
            for k in range(5):
                a = (s + k / 4) * 360 / sectors
                low = line(a if a <= 180 else a - 360)
                for r in range(rows + 1):
                    h = 90 + (low - 90) * r / rows
                    v.append(on(a, h, lift + 0.018 * math.sin(k / 4 * math.pi)))
                    uv.append((r / rows * 0.6, 0.04 + 0.92 * k / 4))
            for k in range(4):
                for r in range(rows):
                    a0 = (s * 5 + k) * (rows + 1) + r
                    f += [(a0, a0 + rows + 1, a0 + rows + 2), (a0, a0 + rows + 2, a0 + 1)]
        v, f = np.array(v), np.array(f)
        area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
        f = f[area > 1e-7]
        n = normals(v, f)
        if np.sum(n * (v - MIDDLE)) < 0:
            f, n = f[:, ::-1], -n
        self.add(v, f, uv, self.bands[1] if band is None else band, unit(v - MIDDLE))
        # Seen from below too.
        self.add(v * 0.985, f[:, ::-1], uv, self.bands[1] if band is None else band, -unit(v - MIDDLE))

    def cover(self, count=24):
        """Flat locks all over the head, from the crown to the hairline, under everything else. No skin shows between the others."""
        for ring, (first, last) in enumerate(((0, 0.62), (0.45, 1.0))):
            for k in range(count):
                a = (k + ring * 0.5) * 360 / count - 180
                low = self.line(a) - (3 if k % 3 else 9) - (4 if abs(a) < 60 else 0)
                top = 88
                way = [(a, top + (low - top) * (first + (last - first) * s)) for s in np.linspace(0, 1, 5)]
                self.lock([on(x, y, 0.012 + 0.014 * (1 - ring) + 0.02 * math.sin(s * math.pi)) for s, (x, y) in zip(np.linspace(0, 1, 5), way)], 0.30 if ring else 0.24, (lambda b: b[(k * 2 + k // 5) % len(b)])((self.tint and self.tint(a, 0.5)) or self.bands), n=7, ring=5, root=0.6 if ring else 0.35, full=0.4, thick=0.20, taper=2.2)

    def boxier(self):
        """A Roblox head is a rounded cylinder and not a ball, so everything near the head moves out to where its corners are."""
        def moved(p):
            p = np.asarray(p, float)
            r = np.linalg.norm(p, axis=-1, keepdims=True)
            flat, high = np.linalg.norm(p[..., [0, 2]], axis=-1, keepdims=True) / r, np.abs(p[..., 1:2]) / r
            out = (flat ** 3 + high ** 3) ** (-1 / 3) - 1
            p = p * (1 + out * (1 - smooth((r - 0.80) / 0.60)))
            dome = 0.12 * smooth((p[..., 1] - 0.42) / 0.36) * np.clip(1 - (p[..., 0] ** 2 + p[..., 2] ** 2) / 0.62, 0, 1)  # and it stays round on top
            return p + np.stack([dome * 0, dome, dome * 0], -1)
        self.v = [v if any(a <= i < b for a, b in self.firm) else moved(v) for i, v in enumerate(self.v)]
        self.tails = [(moved(p), k) for p, k in self.tails]

    def ponytail(self, points, wide, count=12, bands=None, twist=0.5, wave=0.0, waves=2.0, loose=1.0, tip=0.30, low=0.0, root=0.45, curl=0.0):
        """One tail of hair that stays together, from its tie along the points. All of it swings as one strand."""
        c = curve(points, 60)
        t = np.linspace(0, 1, 61)
        tangent = unit(np.gradient(c, axis=0))
        side = unit(np.cross(tangent, [0.05, 0.1, 1.0]))
        for i in range(1, 61):
            side[i] = unit(side[i - 1] - tangent[i] * (side[i - 1] @ tangent[i]))
        up = np.cross(tangent, side)
        c = c + side * (np.sin(t * waves * TAU) * wave * np.clip(t * 3, 0, 1))[:, None]
        thick = np.interp(t, [0, 0.10, 0.28, 0.60, 0.85, 1], [root, 0.85, 1.0, 0.95, 0.72, tip]) * wide
        with self.tail(c[::4]):
            self.paths.append((c[8::6] + side[8::6] * wide * 0.9, bands, self.chain))
            self.tube(c[:56:5], lambda s: np.interp(s * 0.92, t, thick) * 0.72, self.bands[1] if bands is None else bands[0], n=22, ring=9)
            for ring, (n, off) in enumerate(((count, 0.80), (count, 0.92))):
                for k in range(n):
                    a = TAU * (k + 0.5 * ring) / n
                    begin, end = (0, self.rng.uniform(0.80, 1.0)) if ring == 0 else (self.rng.uniform(0.0, 0.32), 0)
                    end = end or min(1.0, begin + self.rng.uniform(0.55, 0.75))
                    pts = []
                    for q in np.linspace(begin, end, 9):
                        i = int(q * 60)
                        turned = a + q * twist * TAU * 0.5 + math.sin(q * 9 + k) * 0.10 * loose
                        r = thick[i] * off * (1 + 0.10 * loose * math.sin(q * 11 + k * 2.1)) * (1 if q < end - 0.08 else 1.12)
                        pts.append(c[i] + side[i] * math.cos(turned) * r + up[i] * math.sin(turned) * r)
                    if curl and ring == 0:
                        e, way = pts[-1], unit(pts[-1] - c[min(60, int(end * 60))])
                        pts += [e + way * curl * 0.7 + (0, -curl * 0.5, 0), e + way * curl * 1.5 + (0, -curl * 0.1, 0), e + way * curl * 1.6 + (0, curl * 0.5, 0)]
                    self.lock(pts, wide * TAU / n * (1.25 if ring == 0 else 0.95), self.pick(bands), n=22 if ring == 0 else 15, ring=6, thick=0.34, root=0.5 if ring == 0 else 0.1, full=0.4, core=lambda p, c=c: c[np.argmin(np.linalg.norm(c - p, axis=1))], taper=2)

    def tuft(self, points, width, wisps=2, spread=0.10, bands=None, **how):
        """A lock with thinner ones beside it that part from it towards the end."""
        points = np.array(points, float)
        self.paths.append((points, bands, self.chain))
        self.lock(points, width, self.pick(bands), **how)
        n = len(points)
        tangent = unit(points[-1] - points[0])
        side = unit(np.cross(tangent, points[n // 2] - np.array([0, points[n // 2][1], 0.05]) + 1e-3))
        for k in range(wisps):
            way = (1 if k % 2 == 0 else -1) * (1 + k // 2 * 0.5)
            grow = np.linspace(0.25, 1, n)[:, None] ** 1.3
            jitter = self.rng.normal(0, spread * 0.25, (n, 3)) * grow
            moved = points + side * (way * spread) * grow + jitter
            fine = curve(moved, 40)
            keep = fine[: int(41 * self.rng.uniform(0.80, 1.0)) + 1: 2]
            self.lock(np.array([fit(p) for p in keep]), width * (0.55 if k < 2 else 0.4), self.pick(bands), **{**how, "tip": 0, "n": max(8, how.get("n", 16) - 3), "ring": 6})

    def strays(self, count, lift=0.12, width=0.075, first=0.15):
        """Single thin strands that lift off the locks and curl away at the end."""
        for k in range(count):
            points, bands, chain = self.paths[int(self.rng.integers(len(self.paths)))]
            fine = curve(points, 40)
            a = int(self.rng.uniform(first, 0.5) * 40)
            b = min(40, a + int(self.rng.uniform(14, 26)))
            part = fine[a:b + 1:3]
            out = unit((part - [0, 0.1, 0.05]) * [1, 0.25, 1])
            side = unit(np.cross([0, 1, 0], out))
            t = np.linspace(0, 1, len(part))[:, None]
            way = self.rng.choice([-1, 1])
            path = part + out * (np.sin(t * math.pi * 0.8) * lift * self.rng.uniform(0.6, 1.3)) + side * (t ** 2 * way * self.rng.uniform(0.05, 0.22))
            end = path[-1]
            path = np.vstack([path, end + out[-1] * 0.05 + side[-1] * way * 0.10 + [0, -0.02, 0], end + out[-1] * 0.07 + side[-1] * way * 0.17 + [0, 0.05, 0]])
            path = np.array([path[0]] + [fit(p) if p[1] < -0.28 else p for p in path[1:]])
            # The colour goes on from where the strand leaves its lock.
            self.chain = chain
            self.lock(path, width * self.rng.uniform(0.7, 1.2), self.pick(bands), n=13, ring=4, thick=0.6, root=0.25, full=0.35)
            self.chain = -1

    def fringe(self, spots, width, bands=None, thick=0.32, arch=0.05, lift=0.02, n=9):
        """Locks over the forehead, each (from angle, to angle, down to height)."""
        for k, (a, b, low) in enumerate(spots):
            way = 1 if b > a else -1
            path = over((a, 86), (b, low, 0.03), 6, arch, lift + (k % 2) * 0.03) + [on(b + way * 4, low - 7, lift + 0.05)]
            self.lock(path, width * (1.1 if k % 2 else 0.95), self.pick(bands), n=n + 2, thick=thick, root=0.5, full=0.5, taper=1.6)
            if k % 2 == 0:
                self.lock(np.array(path)[:6] * [1, 1, 1.02] + [way * 0.05, 0.0, -0.01], width * 0.45, self.pick(bands), n=n, ring=6, thick=thick, root=0.4, full=0.5)

    def plait(self, points, width, bands=None, links=9):
        """Three strands over and under."""
        c = curve(points, links * 8)
        tangent = unit(np.gradient(c, axis=0))
        out = c - np.array([0, 0.1, 0.05]) * [0, 1, 1]
        out = unit(out - tangent * np.sum(out * tangent, 1, keepdims=True))
        side = np.cross(tangent, out)
        t = np.linspace(0, links * math.pi / 1.5, len(c))
        for k in range(3):
            p = t + k * TAU / 3
            path = c + side * (np.sin(p) * width * 0.30)[:, None] + out * (np.sin(2 * p) * width * 0.17 + width * 0.1)[:, None]
            self.lock(path[::3], width * 0.52, self.pick(bands), n=links * 3, ring=6, thick=0.62, root=0.9, tip=0.7, taper=6)

    # -- what holds it ------------------------------------------------------------------------------
    def bow(self, place, size, color, dark, tails=0):
        loop = self.strip([dark, color, color], edge=0.25, gloss=0.1)
        for s in (-1, 1):
            for k in (0, 1):
                w = (1 - k * 0.32) * size
                pts = [(0, 0, 0), (0.18 * s, 0.13, -0.05), (0.36 * s, 0.17, -0.05), (0.43 * s, 0.04, 0.0), (0.33 * s, -0.08, 0.04), (0.14 * s, -0.04, 0.03), (0, 0, 0.0)]
                self.ribbon(place.points(np.array(pts) * w + [0, k * 0.05 * size, -k * 0.03 * size]), 0.24 * w, loop, n=14, notch=False, face=place.r @ np.array([0, 0.35, -1]), narrow=0.45)
        self.egg((0.13 * size, 0.18 * size, 0.13 * size), place.on((0, 0, -0.03 * size)), loop, n=6, u=(0.4, 1))

    def flower(self, place, size, petals, heart, count=5, notch=True):
        for k in range(count):
            turned = place.on(z=k * 360 / count)
            outline = [(0, 0.03), (0.13, 0.12), (0.19, 0.28), (0.15, 0.42), (0.05, 0.47), (0, 0.41 if notch else 0.48), (-0.05, 0.47), (-0.15, 0.42), (-0.19, 0.28), (-0.13, 0.12)]
            self.solid(np.array(outline) * size, 0.05 * size, turned.on((0, 0, 0), x=14), petals, bevel=0.25, domed=0.02 * size, u=lambda p: np.hypot(p[:, 0], p[:, 1]) / (0.47 * size))
        self.egg((0.15 * size, 0.15 * size, 0.12 * size), place.on((0, 0, -0.08 * size)), heart, n=5)
        for k in range(6):
            self.egg((0.04 * size,) * 3, place.on(z=k * 60 + 12).on((0, 0.13 * size, -0.1 * size)), heart, n=3)

    def beads(self, place, count, size, step, band):
        for k in range(count):
            self.egg((size,) * 3, place.on((0, -k * step, 0)), band, n=5)

    def tassel(self, place, size, cap, thread):
        self.egg((0.15 * size, 0.13 * size, 0.15 * size), place, cap, n=5)
        self.tube(place.points(np.array([(0, -0.04, 0), (0, -0.25, 0), (0, -0.52, 0)]) * size), lambda t: (0.045 + t * 0.06) * size, thread, n=5, ring=10)

    def gem(self, place, tall, wide, deep, stone, frame):
        shape = np.array([(0, 0.5 * tall), (-0.5 * wide, 0), (0, -0.5 * tall), (0.5 * wide, 0)])
        self.solid(shape * 1.35, deep * 0.6, place, frame, bevel=0.12)
        self.solid(shape, deep, place.on((0, 0, -deep * 0.4)), stone, bevel=0.45, domed=0.0)


def back(low=-52, side=-8, front=25):
    """A hairline: free forehead, down past the ears, to the neck behind."""
    def line(a):
        a = abs(a)
        return float(np.interp(a, [0, 34, 58, 84, 120, 180], [front, front - 6, 8, side, low, low - 6]))
    return line


def cotton_bob():
    h = Hair("CottonBob", ["f07cc4", "ff9bd6", "ffa9dc", "f7a5dc", "9fd0e6", "5cd3de", "46c4d2"], seed=1)
    h.scalp(back(-50))
    for i in range(13):
        a = 64 + i * 19.3
        top = 180 - (180 - a) * 0.55
        h.tuft(over((top, 86), (a, 6, 0.10), 5, 0.03) + hang(a, -0.05, -0.58 + (i % 2) * 0.05, 3, flare=0.80, wave=0.03, phase=i, start=0.78), 0.40, 2, 0.09, n=13, ring=8, tip=0.0, full=0.55, thick=0.36)
    for i in range(11):
        a = 78 + i * 20.4
        h.lock([on(a, 10, 0.02), on(a, -22, 0.06), on(a + 5, -45, 0.10), on(a + 8, -58, 0.05)], 0.34, h.pick(), n=8, ring=6, root=0.9)
    for s in (-1, 1):
        h.tuft(over((s * 16, 86), (s * 63, 16, 0.10), 4, 0.03) + [(s * 0.74, -0.12, -0.36), (s * 0.72, -0.42, -0.40), (s * 0.58, -0.66, -0.46)], 0.34, 2, 0.07, n=15, full=0.55)
        h.lock(over((s * 10, 87), (s * 47, 20, 0.10), 4, 0.04) + [(s * 0.62, -0.10, -0.55), (s * 0.56, -0.40, -0.58)], 0.23, h.pick(), n=13, full=0.5)
        h.lock([on(s * 74, 34, 0.08), (s * 0.90, 0.10, -0.18), (s * 0.99, 0.02, -0.22), (s * 1.02, 0.12, -0.24)], 0.15, h.pick(), n=9, ring=6)
    h.fringe([(-24, -40, 14), (-14, -27, 8), (-7, -14, 13), (0, -1, 6), (7, 12, 12), (15, 25, 7), (24, 39, 13)], 0.30)
    h.fringe([(-18, -20, 20), (4, 6, 21), (18, 33, 19)], 0.2, lift=0.05)
    h.strays(16)
    return h


def cocoa_waves():
    h = Hair("CocoaWaves", ["2f1a17", "4a2a23", "65402f", "4d2b24", "5b3429", "6e4433", "57332a"], seed=2, gloss=0.28)
    h.scalp(back(-52))
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -1.9, 4, flare=0.88), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(11):
        a = 96 + i * 16.8
        h.tuft(over((180, 87), (a, 6, 0.10), 4, 0.03) + hang(a, -0.15, -2.0 - 0.3 * math.sin(i / 10 * math.pi), 8, flare=1.14, wave=0.15, turns=1.6, phase=(i // 2) * 1.6, curl=0.21 * (1 if i % 2 else -1)), 0.38, 2, 0.13, n=24, ring=6, full=0.5, taper=2)
    for s in (-1, 1):
        for k in range(3):
            x = 0.62 + k * 0.17
            h.tuft(over((s * (8 + k * 5), 87), (s * (54 + k * 14), 12 - k * 4, 0.10), 4, 0.04) + [(s * 0.80, -0.30, -0.42 + k * 0.05), fit((s * (x + 0.10), -0.72, -0.74 - k * 0.03)), (s * (x - 0.05), -1.05, -0.80 - k * 0.03), (s * (x + 0.12), -1.42, -0.78), (s * (x - 0.02), -1.75 + k * 0.12, -0.80), (s * (x + 0.14), -1.90 + k * 0.12, -0.86)], 0.27, 1, 0.09, n=24, ring=6, full=0.5)
        h.lock([on(s * 84, 40, 0.06), (s * 0.95, 0.0, 0.08), (s * 1.06, -0.36, 0.35), (s * 1.22, -0.72, 0.78), (s * 1.16, -1.05, 0.88), (s * 1.36, -1.25, 0.9)], 0.17, h.pick(), n=16, ring=6)
    h.fringe([(-18, -42, 6), (-10, -28, 14), (-4, -15, 7), (3, 0, 14), (8, 14, 6), (14, 28, 13), (20, 42, 6)], 0.27)
    h.lock([(0.04, 0.76, 0), (0.24, 0.98, -0.04), (0.16, 1.14, -0.08), (-0.02, 1.08, -0.10), (-0.04, 0.96, -0.08)], 0.11, h.pick(), n=14, ring=6, core=(0.1, 0.95, 0.2), thick=0.7)
    h.strays(20)
    return h


def violet_cascade():
    h = Hair("VioletCascade", ["1e0b30", "3a1557", "5a2585", "461a6e", "5d2a8c", "7f49b5", "b088e0"], seed=3, gloss=0.4)
    h.scalp(back(-52))
    for i in range(7):
        a = 108 + i * 24
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -2.5, 4, flare=1.0), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(13):
        a = 94 + i * 14.3
        wide = (i - 6) / 6
        h.tuft(over((180, 87), (a, 6, 0.10), 4, 0.03) + hang(a, -0.15, -2.85 + abs(wide) * 0.55, 8, flare=1.28, wave=0.16, turns=1.3, phase=i * 0.5, curl=(-1 if i < 6 else 1) * (0.24 + abs(wide) * 0.12), push=-wide * 0.55), 0.36, 2, 0.15, n=24, ring=6, full=0.5, taper=1.8)
    for s in (-1, 1):
        h.tuft([on(s * 96, 50, 0.05), (s * 0.92, 0.02, 0.22), (s * 1.10, -0.36, 0.62), (s * 1.46, -0.72, 0.98), (s * 1.92, -0.98, 1.15), (s * 2.30, -0.98, 1.2), (s * 2.52, -0.80, 1.2)], 0.24, 2, 0.12, n=20, ring=6)
        for k in range(2):
            x = 0.60 + k * 0.2
            h.tuft(over((s * (7 + k * 6), 87), (s * (52 + k * 18), 10, 0.10), 4, 0.04) + [(s * 0.79, -0.30, -0.44 + k * 0.08), fit((s * (x + 0.08), -0.72, -0.74)), (s * (x + 0.06), -1.15, -0.80), (s * (x + 0.16), -1.6, -0.78), (s * (x + 0.10), -2.0 - k * 0.15, -0.80), (s * (x + 0.30), -2.25 - k * 0.15, -0.86)], 0.24, 1, 0.08, n=22, ring=6)
        h.lock(over((s * 5, 87), (s * 40, 18, 0.10), 4, 0.05) + [(s * 0.54, -0.12, -0.62), (s * 0.50, -0.46, -0.66)], 0.17, h.pick(), n=14, ring=6)
    h.fringe([(-16, -38, 2), (-9, -26, 15), (-3, -14, 3), (3, -2, 14), (8, 10, 2), (13, 23, 13), (18, 36, 3)], 0.24)
    petal = h.strip(["efc7ff", "a65be0"])
    for i, p in enumerate([(1.6, -0.5, 1.25), (-1.8, -0.75, 1.2), (2.0, -1.7, 1.25), (-1.5, -2.0, 1.35), (2.5, -0.55, 1.05), (-2.4, -1.4, 1.15), (0.5, -2.75, 1.5), (-0.9, -1.2, 1.3), (1.2, -2.4, 1.4)]):
        h.solid(np.array([(0, 0), (0.07, 0.06), (0.08, 0.15), (0, 0.22), (-0.08, 0.15), (-0.07, 0.06)]) * 1.1, 0.02, Place(p, turn(i * 47, i * 83, i * 31)), petal)
    h.strays(22)
    return h


def neon_bob():
    h = Hair("NeonBob", ["0f0c14", "1d1824", "3a3145", "1c1722", "221c2a", "8b8398", "e6e1ee"], seed=4, gloss=0.42)
    pink = h.shades(["5a1239", "d43c8e", "f35bac", "ff86c6"], 2, 41)
    h.scalp(back(-50))
    for i in range(14):
        a = 62 + i * 18.2
        top = 180 - (180 - a) * 0.55
        h.tuft(over((top, 86), (a, 6, 0.08), 5, 0.03) + hang(a, -0.05, -0.50 - (i % 3) * 0.08, 3, flare=0.76 + (i % 2) * 0.06, start=0.77), 0.34, 2, 0.09, pink if i in (2, 11) else None, n=13, ring=6, full=0.45, thick=0.32)
    for i in range(11):
        a = 78 + i * 20.4
        h.lock([on(a, 10, 0), on(a, -26, 0.04), on(a + 4, -50, 0.10), on(a + 8, -66, 0.28)], 0.28, h.pick(), n=8, ring=6, root=0.9)
    for s in (-1, 1):
        h.tuft(over((s * 12, 87), (s * 60, 14, 0.10), 4, 0.03) + [(s * 0.75, -0.20, -0.42), (s * 0.70, -0.56, -0.46), (s * 0.58, -0.86, -0.62)], 0.27, 2, 0.06, n=16, ring=6, full=0.5)
        h.lock(over((s * 8, 87), (s * 45, 18, 0.11), 4, 0.04) + [(s * 0.60, -0.12, -0.58), (s * 0.55, -0.48, -0.60)], 0.18, h.pick(pink if s == 1 else None), n=13, ring=6)
    h.fringe([(-4, -42, 8), (2, -30, 1), (7, -18, 12), (12, -5, 0), (17, 8, 11), (22, 22, 1), (27, 37, 9)], 0.25)
    for k in range(2):
        spot = Place(on(-42, 30 + k * 10, 0.17))
        look = unit(spot.at - MIDDLE)
        spot.r = np.stack([unit(np.cross([0, 1, 0], -look)), np.cross(-look, unit(np.cross([0, 1, 0], -look))), -look], 1)
        h.solid([(-0.15, -0.025), (0.15, -0.025), (0.17, 0), (0.15, 0.025), (-0.15, 0.025), (-0.17, 0)], 0.04, spot.on(z=22), h.flat("ff63b4" if k else "8f7bff"), bevel=0.2)
    h.strays(12)
    return h


def plum_blossom():
    h = Hair("PlumBlossom", ["35102f", "5a1d49", "7a3462", "8f4478", "b85a94", "ea7ab6", "ff92c6"], seed=5)
    dark = h.shades(["35102f", "4d1a40", "6b2a57", "5a2149"], 4, 51)
    satin, trim, gold = h.strip(["c01f74", "e0358c", "a31561"], gloss=0.15, edge=0.2), h.flat("f2cf90"), h.strip(["b98a45", "f4d9a0"])
    petals, thread = h.strip(["f27fb0", "ffc3dc", "ffe6f0"]), h.strip(["ffe9cf", "f3c79a"], streaks=0.2)
    h.scalp(back(-46), dark[1])
    for i in range(12):
        s = 1 if i < 6 else -1
        k = i % 6
        h.lock(over((180 - s * 3, 84 - k * 3), (180 - s * (22 + k * 13), 20, 0.06), 4, 0.02) + [on(180 - s * (50 + k * 8), -22 + k * 2, 0.10), (s * 0.84, -0.34, 0.24)], 0.30, dark[(k * 2 + i // 6) % 4], n=13, ring=6, tip=0.4, full=0.4)
    h.fringe([(-26, -44, 4), (-20, -31, 14), (-14, -19, 2), (-7, -7, 12), (-1, 5, 1), (6, 18, 12), (13, 31, 3), (19, 44, 10)], 0.27)
    for s in (-1, 1):
        h.plait([on(s * 14, 70, 0.10), on(s * 52, 52, 0.13), on(s * 82, 22, 0.15), on(s * 100, -14, 0.16)], 0.34, dark, 7)
        tie = np.array([s * 0.90, -0.36, 0.20])
        for k in range(5):  # the bun the tail comes out of
            a = k * TAU / 5
            r = np.array([math.cos(a) * 0.19, math.sin(a) * 0.17, -0.10])
            h.lock([tie + (0, 0.02, 0.05), tie + r * 1.0 + (0, 0, -0.06), tie + r * 0.6 + (0, 0, -0.20), tie + (0, 0, -0.12)], 0.20, h.pick(dark), n=9, ring=6, tip=0.7, core=tie, thick=0.6)
        h.ponytail([tie, (s * 0.98, -0.50, -0.02), (s * 0.94, -0.72, -0.56), (s * 0.84, -1.10, -0.90), (s * 0.80, -1.60, -0.92), (s * 0.82, -2.10, -0.90), (s * 0.78, -2.62, -0.92)], 0.27, 11, wave=0.05, waves=1.5, curl=0.07)
        h.lock(over((s * 8, 86), (s * 55, 10, 0.12), 4, 0.04) + [(s * 0.70, -0.24, -0.54), (s * 0.60, -0.56, -0.66), (s * 0.70, -0.84, -0.76), (s * 0.58, -1.05, -0.78)], 0.16, h.pick(), n=18, ring=6)
        pin = Place((s * 0.99, -0.16, -0.24), turn(y=-s * 36))
        h.bow(pin.on((0, -0.20, 0.06)), 0.85, "dc2f88", "8f1257")
        for k in range(2):
            path = pin.points([(s * 0.05, -0.22, 0.06), (s * (0.24 + k * 0.10), -0.50, 0.02), (s * (0.18 + k * 0.22), -0.86, -0.04), (s * (0.36 + k * 0.16), -1.20 + k * 0.22, -0.02)])
            h.ribbon(path, 0.17, trim, face=pin.r @ np.array([0, 0, -1]), roll=24, thick=0.022)
            h.ribbon(path, 0.135, satin, face=pin.r @ np.array([0, 0, -1]), roll=24, thick=0.034)
        h.flower(pin.on((0, 0.06, -0.10)), 0.62, petals, gold)
        h.flower(pin.on((-s * 0.13, -0.26, -0.13), z=30), 0.34, petals, gold)
        h.flower(pin.on((s * 0.12, 0.34, -0.06), z=20), 0.22, petals, gold)
        h.beads(pin.on((0, -0.40, -0.15)), 3, 0.085, 0.08, gold)
        h.tassel(pin.on((0, -0.66, -0.15)), 0.75, gold, thread)
    h.strays(14)
    return h


def golden_waves():
    h = Hair("GoldenWaves", ["a9763a", "cf9f58", "f0cb86", "ddb06a", "e9c27c", "f6d999", "e6bd78"], seed=6, gloss=0.3)
    h.scalp(back(-52))
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -1.9, 4, flare=0.88), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(11):
        a = 96 + i * 16.8
        h.tuft(over((180 + (a - 180) * 0.25, 88), (a, 6, 0.10), 4, 0.03) + hang(a, -0.15, -2.05 + 0.1 * (i % 3), 8, flare=1.18, wave=0.17, turns=1.7, phase=(i // 2) * 1.7, curl=0.23 * (1 if i % 2 else -1)), 0.38, 2, 0.13, n=24, ring=6, full=0.5, taper=2)
    for s in (-1, 1):
        for k in range(5):  # swept back from the parting, then over the shoulders
            x, w = 0.58 + (k % 3) * 0.20, 1 if k % 2 == 0 else -1
            z = -0.76 - (k % 2) * 0.10
            h.tuft([on(s * 2, 80 - k * 1.5, 0.06), on(s * (30 + k * 8), 64 - k * 3, 0.17), on(s * (58 + k * 9), 34 - k * 5, 0.17), (s * 0.86, -0.08, -0.36 + k * 0.05), fit((s * (x + 0.14), -0.52, z)), (s * (x + 0.02 * w), -0.92, z - 0.05), (s * (x + 0.11 * w + 0.05), -1.30, z), (s * (x - 0.09 * w + 0.04), -1.68, z), (s * (x + 0.08 * w), -1.98 - k * 0.04, z), (s * (x + 0.24 * w), -2.06 - k * 0.04, z - 0.08)], 0.32, 1, 0.10, n=26, ring=6, full=0.5, root=0.4)
        h.lock([on(s * 80, 46, 0.10), (s * 0.99, -0.02, 0.05), (s * 1.08, -0.38, 0.32), (s * 1.24, -0.68, 0.76), (s * 1.16, -0.98, 0.86), (s * 1.38, -1.16, 0.88)], 0.15, h.pick(), n=16, ring=6)
        h.lock([on(s * 1, 82, 0.05), on(s * 12, 68, 0.19), on(s * 28, 42, 0.18), (s * 0.58, 0.04, -0.64), (s * 0.72, -0.26, -0.60)], 0.32, h.pick(), n=14, full=0.5)
        h.lock([on(s * 1, 80, 0.05), on(s * 8, 64, 0.17), on(s * 19, 40, 0.16), on(s * 36, 16, 0.10), (s * 0.60, -0.12, -0.60)], 0.22, h.pick(), n=13, ring=6, full=0.5)
        h.lock([on(s * 1, 78, 0.05), on(s * 5, 58, 0.14), on(s * 11, 40, 0.12), on(s * 22, 28, 0.06)], 0.15, h.pick(), n=9, ring=6)
    h.strays(22)
    return h


def lilac_twins():
    h = Hair("LilacTwins", ["9b7d80", "c2a4a2", "e6cfc9", "cdb0ad", "d8bcbb", "c9a6d4", "b28bdc"], seed=7, gloss=0.3)
    plain = h.shades(["9b7d80", "b89a9a", "d9c0bb", "c2a5a3"], 4, 71)
    pearl, petals, heart, pink = h.strip(["d8cfe0", "ffffff"]), h.strip(["e9d4e8", "ffffff"]), h.flat("f0c3d6"), h.strip(["e57fa6", "ffb9d0"])
    satin, cream = h.strip(["bba0ec", "d8c7ff", "a98be0"], gloss=0.2, edge=0.2), h.strip(["f6eefb", "ffffff", "e6dcf0"], edge=0.15)
    h.scalp(back(-50), plain[1])
    for i in range(14):  # combed up to the tails from a parting behind
        s = 1 if i < 7 else -1
        k = i % 7
        h.lock([on(180 + s * 5, 76 - k * 19, 0.05), on(180 - s * 8, 75 - k * 18.5, 0.09), on(180 - s * 36, 72 - k * 15.5, 0.11), on(180 - s * 70, 63 - k * 8, 0.11), on(s * 92, 55, 0.10)], 0.38, plain[(k + i // 7) % 4], n=11, ring=6, root=0.9, tip=0.4, thick=0.24)
    h.fringe([(-14, -42, 2), (-9, -29, 14), (-4, -16, 3), (1, -4, 13), (5, 8, 1), (9, 21, 13), (13, 35, 3)], 0.27)
    for s in (-1, 1):
        for k in range(3):
            h.lock([on(s * 6, 84 - k * 2, 0.04), on(s * (30 + k * 7), 72 - k * 12, 0.09), on(s * (62 + k * 5), 58 - k * 5, 0.11), on(s * 88, 54, 0.12)], 0.27, plain[k], n=9, ring=6, tip=0.5, thick=0.3)
        tie = np.array([s * 0.76, 0.62, 0.05])
        h.ponytail([tie, tie + (s * 0.26, 0.20, -0.02), (s * 1.26, 0.52, -0.10), (s * 1.34, 0.02, -0.46), (s * 1.20, -0.55, -0.88), (s * 1.06, -1.05, -0.95), (s * 1.10, -1.50, -0.94), (s * 1.00, -1.95, -0.96)], 0.30, 12, wave=0.09, waves=2.2, curl=0.13)
        h.lock([tie, tie + (s * 0.10, 0.34, -0.05), tie + (s * 0.42, 0.36, -0.1), tie + (s * 0.72, 0.06, -0.15)], 0.13, h.pick(), n=12, ring=6)
        h.lock(over((s * 9, 86), (s * 57, 8, 0.12), 4, 0.04) + [(s * 0.72, -0.26, -0.52), (s * 0.60, -0.60, -0.70), (s * 0.72, -0.92, -0.76), (s * 0.56, -1.22, -0.78), (s * 0.68, -1.46, -0.8), (s * 0.60, -1.56, -0.84)], 0.15, h.pick(), n=24, ring=6)
        pin = Place((s * 0.80, 0.56, -0.44), turn(y=-s * 26, z=-s * 8))
        for k in range(3):
            path = pin.points([(0, -0.02, 0), (s * (0.02 + (k - 1) * 0.12), -0.34, -0.06), (s * (0.05 + (k - 1) * 0.20), -0.66, -0.04), (s * (0.08 + (k - 1) * 0.30), -0.98 + abs(k - 1) * 0.14, -0.06)])
            h.ribbon(path, 0.15, cream if k == 1 else satin, face=pin.r @ np.array([0, 0, -1]), roll=16)
        h.bow(pin.on((0, 0.02, -0.03)), 1.05, "d3bfff", "9a7dd6")
        h.flower(pin.on((-s * 0.05, 0.04, -0.17)), 0.40, petals, heart)
        h.beads(pin.on((-s * 0.17, -0.16, -0.14)), 7, 0.06, 0.075, pearl)
        h.flower(pin.on((-s * 0.17, -0.42, -0.16), z=20), 0.26, petals, heart)
        h.solid(np.array([(0, -0.09), (0.09, 0.02), (0.075, 0.075), (0.035, 0.085), (0, 0.055), (-0.035, 0.085), (-0.075, 0.075), (-0.09, 0.02)]), 0.05, pin.on((-s * 0.17, -0.74, -0.12)), pink, bevel=0.3)
    h.strays(20)
    return h


def wind_ponytail():
    h = Hair("WindPonytail", ["8a624a", "b4886a", "e2bd9d", "c99e7f", "d9b08f", "efcdae", "dcb594"], seed=8, gloss=0.3)
    h.scalp(back(-46))
    tie = np.array([-0.20, 0.80, 0.28])
    for i in range(15):  # everything goes up to the tie
        a = 66 + i * 16.3
        low = -40 + abs(i - 7) * 2.5
        h.lock([on(a, low, 0.03), on(a, low + 34, 0.08), on(a + (190 - a) * 0.25, 40, 0.10), on(a + (190 - a) * 0.6, 64, 0.10), tie], 0.29, h.pick(), n=12, ring=6, root=0.12, full=0.4, tip=0.45, thick=0.33)
    with h.tail([tie, (-0.70, 0.86, 0.50), (-1.08, 0.35, 0.70), (-1.18, -0.38, 0.92), (-1.08, -1.10, 1.00), (-0.80, -1.74, 1.00), (-0.90, -2.25, 1.02)]):
        for i in range(12):  # the tail
            a = i / 12 * TAU
            r = np.array([math.cos(a) * 0.24, math.sin(a) * 0.10, math.sin(a) * 0.20])
            k = i % 4
            h.tuft([tie, tie + np.array([-0.10, 0.26, 0.10]) + r * 0.6, np.array([-0.70, 0.86, 0.50]) + r * 1.1, np.array([-1.08, 0.35, 0.70]) + r * 1.4, np.array([-1.18, -0.38, 0.92]) + r * 1.5, np.array([-1.08, -1.10, 1.00]) + r * 1.4, np.array([-0.86 + k * 0.05, -1.74, 1.00]) + r * 1.3, np.array([-0.62 - k * 0.26, -2.18 - k * 0.05, 1.02]) + r * 1.2, np.array([-0.38 - k * 0.40, -2.36 + k * 0.06, 1.05]) + r * 1.2], 0.30, 1, 0.12, n=26, ring=6, full=0.4, core=(-0.95, 0.0, 0.62))
    for k in range(3):
        h.lock([tie, tie + (-0.18, 0.34, 0.02 + k * 0.06), tie + (-0.62 - k * 0.1, 0.30 - k * 0.05, 0.05), tie + (-1.02, 0.12 - k * 0.12, 0.05), tie + (-1.26, 0.26 - k * 0.2, 0.05)], 0.18, h.pick(), n=16, ring=6)
    for k in range(5):  # loops over the tie
        a = -40 + k * 40
        d = np.array([math.sin(math.radians(a)) * 0.24, 0.0, -math.cos(math.radians(a)) * 0.20])
        h.lock([tie + d * 0.9 + (0, -0.06, 0), tie + d * 1.1 + (0, 0.16, 0), tie + d * 0.5 + (0, 0.34, 0.02), tie + (0, 0.18, 0.05)], 0.19, h.pick(), n=10, ring=6, tip=0.5, core=tie, thick=0.5)
    h.fringe([(-30, -48, 0), (-20, -34, 12), (-10, -22, -2), (-2, -10, 11), (6, 2, -4), (13, 15, 9), (20, 28, -3), (28, 42, 8)], 0.28, arch=0.09, lift=0.05)
    for s in (-1, 1):
        h.tuft(over((s * 24, 80), (s * 62, 14, 0.14), 4, 0.05) + [(s * 0.80, -0.14, -0.46), (s * 0.72, -0.52, -0.66), (s * 0.80, -0.92, -0.78), (s * 0.66, -1.34, -0.80), (s * 0.78, -1.70, -0.84)], 0.23, 2, 0.07, n=20, ring=6)
        h.lock([on(s * 34, 74, 0.10), on(s * 66, 46, 0.22), (s * 1.02, 0.22, -0.30), (s * 1.10, -0.06, -0.34), (s * 1.24, -0.18, -0.36)], 0.21, h.pick(), n=13, ring=6)
        h.lock([on(s * 60, 62, 0.08), on(s * 88, 34, 0.18), (s * 1.02, 0.02, 0.02), (s * 1.06, -0.30, 0.05), (s * 1.20, -0.42, 0.05)], 0.19, h.pick(), n=13, ring=6)
    h.strays(18)
    return h


def scarlet_ribbon():
    h = Hair("ScarletRibbon", ["9d92a6", "cbc1d0", "f6f0f8", "ddd4e2", "e8e0ec", "fbf7fd", "d9d0e2"], seed=9, gloss=0.25, streaks=0.10)
    red, deep = h.strip(["8f0f20", "c91c33", "7d0b1a"], gloss=0.15, edge=0.2), h.flat("7d0b1a")
    petals, heart = h.strip(["e58a97", "ffffff"]), h.flat("c91c33")
    h.scalp(back(-52))
    for i in range(7):
        a = 108 + i * 24
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -2.4, 4, flare=0.98), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(13):
        a = 94 + i * 14.3
        w = (i - 6) / 6
        h.tuft(over((180, 88), (a, 6, 0.08), 4, 0.02) + hang(a, -0.15, -2.65 + abs(w) * 0.5, 8, flare=1.26, wave=0.15, turns=1.4, phase=i * 0.6, curl=(-1 if i < 6 else 1) * 0.30, push=-w * 0.45), 0.35, 2, 0.14, n=24, ring=6, full=0.5, taper=1.8)
    h.plait([on(74, 34, 0.12), on(112, 26, 0.16), on(148, 18, 0.18), on(180, 14, 0.19), on(212, 18, 0.18), on(248, 26, 0.16), on(286, 34, 0.12)], 0.30, None, 13)
    for s in (-1, 1):
        for k in range(2):
            x = 0.58 + k * 0.22
            h.tuft([on(s * 2, 82, 0.05), on(s * 26, 68, 0.16), on(s * (52 + k * 14), 30, 0.15), (s * 0.84, -0.16, -0.46 + k * 0.08), fit((s * (x + 0.10), -0.62, -0.76)), (s * (x + 0.02), -1.08, -0.80), (s * (x + 0.16), -1.55, -0.78), (s * (x + 0.06), -1.95, -0.80), (s * (x + 0.30), -2.15, -0.86)], 0.25, 1, 0.08, n=24, ring=6)
        h.lock([on(s * 1, 84, 0.04), on(s * 12, 66, 0.17), on(s * 27, 36, 0.15), (s * 0.50, 0.04, -0.68), (s * 0.62, -0.26, -0.66)], 0.30, h.pick(), n=14, full=0.5)
        h.lock([on(s * 1, 82, 0.04), on(s * 9, 62, 0.16), on(s * 20, 32, 0.13), on(s * 26, 6, 0.09), on(s * 34, -8, 0.10)], 0.18, h.pick(), n=13, ring=6, full=0.5)
        h.lock([on(s * 3, 84, 0.04), on(s * 8, 60, 0.14), on(s * 13, 24, 0.10)], 0.15, h.pick(), n=9, ring=6)
        h.lock([on(s * 78, 46, 0.10), (s * 0.98, 0.02, 0.06), (s * 1.10, -0.36, 0.36), (s * 1.34, -0.66, 0.76), (s * 1.60, -0.72, 0.86)], 0.15, h.pick(), n=16, ring=6)
    pin = Place((-0.86, 0.32, 0.06), turn(y=82))
    h.bow(pin.on((0, -0.04, -0.03)), 1.05, "c91c33", "6f0815")
    h.flower(pin.on((0, 0.14, -0.14)), 0.46, petals, heart, 7, False)
    h.flower(pin.on((0.20, 0.00, -0.13)), 0.28, petals, heart, 7, False)
    for k in range(3):
        h.ribbon([(-0.92, 0.26, 0.06 + k * 0.05), (-1.10 - k * 0.05, -0.18, 0.12 + k * 0.16), (-1.06 - k * 0.12, -0.66, 0.40 + k * 0.22), (-1.34 - k * 0.12, -1.10 + k * 0.12, 0.72 + k * 0.12), (-1.24 - k * 0.24, -1.62 + k * 0.30, 0.86 + k * 0.1)], 0.22, red, face=(-0.8, 0, 0.7), roll=40, n=18)
    h.strays(26)
    return h


def ashen_shag():
    h = Hair("AshenShag", ["131015", "1c191f", "332f39", "77727f", "d0ccd8", "ffffff", "ffffff", "ffffff"], seed=10, gloss=0.16, streaks=0.17)
    pale = h.shades(["4a4552", "b5b1be", "f0eef5", "ffffff", "ffffff"], 4, 101)
    h.scalp(back(-52), h.bands[1])
    for i in range(15):  # three layers, each fuller than the one below it
        a = 66 + i * 16.3
        h.tuft([on(a, 0, 0.10), on(a + 5, -24, 0.20), on(a - 4, -44, 0.24), on(a + 5, -58, 0.42), on(a - 2, -66, 0.68 + (i % 3) * 0.10), on(a + 8, -71, 0.98 + (i % 3) * 0.10)], 0.30, 1, 0.08, pale, n=12, ring=6, root=0.8)
    for i in range(15):
        a = 58 + i * 17.4
        h.tuft([on(a - 3, 52, 0.08), on(a + 3, 24, 0.24), on(a - 3, -6, 0.32), on(a + 5, -30, 0.36), on(a + 10, -43, 0.36 + (i % 2) * 0.10), on(a + 16, -48, 0.52)], 0.33, 1, 0.10, pale, n=13, ring=6, root=0.5, thick=0.42)
    for i in range(15):
        a = 50 + i * 18.6
        top = 180 - (180 - a) * 0.5
        h.tuft(over((top, 87), (a, 26, 0.24), 5, 0.07) + [on(a + 4, 2, 0.33), on(a - 2, -16 - (i % 3) * 5, 0.36), on(a + 6, -26 - (i % 3) * 5, 0.42)], 0.34, 2, 0.10, n=15, ring=6, full=0.45, thick=0.42)
    h.fringe([(-28, -52, -2), (-20, -39, 9), (-13, -27, -4), (-6, -14, 8), (1, -2, -3), (8, 11, 7), (15, 24, -3), (22, 37, 8), (28, 50, -2)], 0.27, arch=0.12, lift=0.09)
    h.fringe([(-15, -30, 22), (-4, -8, 24), (8, 14, 22), (16, 32, 24)], 0.22, arch=0.16, lift=0.12)
    for s in (-1, 1):
        h.lock([on(s * 34, 76, 0.06), on(s * 62, 54, 0.26), (s * 1.02, 0.46, -0.06), (s * 1.26, 0.42, -0.08), (s * 1.42, 0.55, -0.08)], 0.22, h.pick(), n=14, ring=6)
        h.lock([on(s * 50, 70, 0.06), on(s * 78, 40, 0.30), (s * 1.12, 0.16, 0.02), (s * 1.28, -0.02, 0.0), (s * 1.38, 0.04, -0.02)], 0.2, h.pick(), n=13, ring=6)
        h.tuft(over((s * 18, 85), (s * 60, 8, 0.22), 4, 0.07) + [(s * 0.86, -0.20, -0.44), (s * 0.74, -0.48, -0.56), (s * 0.80, -0.70, -0.66), (s * 0.72, -0.82, -0.72)], 0.30, 2, 0.09, n=15, ring=6)
    h.lock([(0.02, 0.74, 0.02), (0.02, 1.02, 0), (0.24, 1.22, -0.02), (0.54, 1.16, -0.04), (0.72, 0.94, -0.04)], 0.10, h.bands[1], n=16, ring=6, thick=0.8, core=(0.35, 0.7, 0), root=0.8)
    h.strays(14, 0.10)
    return h


def valkyrie_braids():
    h = Hair("ValkyrieBraids", ["b78963", "d6ab84", "f8dabb", "e4bd98", "edcaa7", "fbe3c8", "e9c5a2"], seed=11, gloss=0.28)
    gold, gem, feather = h.strip(["b57a1f", "e8b445", "ffe08a"]), h.strip(["1668c9", "3fb0ff", "c6efff"]), h.strip(["ead2b4", "fffaf2", "ffffff"], streaks=0.06, edge=0.12)
    h.scalp(back(-52))
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -1.8, 4, flare=0.90), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(10):
        a = 96 + i * 18.6
        h.tuft([on(180 + (a - 180) * 0.8, 40, 0.04), on(a, 8, 0.10)] + hang(a, -0.15, -1.95 - (i % 2) * 0.14, 8, flare=1.18, wave=0.17, turns=1.7, phase=(i // 2) * 1.8, curl=0.25 * (1 if i % 2 else -1)), 0.40, 2, 0.13, n=22, ring=6, full=0.5, taper=2)
    for s in (-1, 1):
        h.plait([on(s * 3, 60, 0.10), on(s * 38, 58, 0.13), on(s * 74, 46, 0.14), on(s * 112, 34, 0.15), on(s * 146, 22, 0.17), on(s * 172, 8, 0.18)], 0.31, None, 10)
        h.plait([on(s * 60, 84, 0.06), on(s * 150, 70, 0.09), on(s * 164, 44, 0.12), on(s * 168, 16, 0.14)], 0.30, None, 6)
        for k in range(3):
            x, w = 0.60 + k * 0.17, 1 if k % 2 == 0 else -1
            z = -0.76 - (k % 2) * 0.09
            h.tuft([on(s * 26, 56, 0.05), on(s * (48 + k * 10), 28, 0.12), (s * 0.80, -0.10, -0.44 + k * 0.06), fit((s * (x + 0.10), -0.55, z)), (s * (x + 0.02), -0.95, z - 0.03), (s * (x + 0.12 * w + 0.04), -1.32, z), (s * (x - 0.10 * w + 0.04), -1.68, z), (s * (x + 0.08 * w), -1.92, z), (s * (x + 0.26 * w), -1.98, z - 0.08)], 0.29, 1, 0.09, n=24, ring=6, full=0.5)
        root = Place((s * 0.86, 0.34, -0.22), turn(y=-s * 26))
        for k in range(6):
            long = 0.80 - k * 0.095
            outline = np.array([(0, 0), (0.06, long * 0.25), (0.075, long * 0.6), (0.03, long * 0.92), (0, long), (-0.045, long * 0.85), (-0.06, long * 0.5), (-0.04, long * 0.15)])
            h.solid(outline * [s, 1], 0.035, root.on((s * 0.02, 0.02, 0.05 - k * 0.018), z=-s * (6 + k * 16)), feather, bevel=0.3)
        h.gem(root.on((0, 0, -0.03)), 0.34, 0.20, 0.08, gem, gold)
        for k in range(3):
            h.egg((0.055,) * 3, root.on((0, -0.27 - k * 0.24, -0.05)), gold, n=4)
            h.gem(root.on((0, -0.39 - k * 0.24, -0.04)), 0.14, 0.09, 0.05, gem, gold)
    h.fringe([(-20, -42, 5), (-14, -29, 14), (-8, -17, 4), (-2, -5, 13), (4, 8, 3), (10, 20, 13), (16, 33, 4), (21, 44, 12)], 0.25, arch=0.03)
    h.gem(Place(on(0, 52, 0.26), turn(x=30)), 0.24, 0.24, 0.07, gem, gold)
    h.strays(20)
    return h


def spiked_fade():
    h = Hair("SpikedFade", ["3a3028", "5d5042", "83725d", "a08d74", "bfae92"], seed=12, gloss=0.0, streaks=0.2)
    fade = h.strip(["3f342b", "463a30", "5a4a3e", "8a7464"], streaks=0.05)
    h.scalp(lambda a: float(np.interp(abs(a), [0, 40, 60, 90, 130, 180], [44, 38, 16, 2, -22, -30])), fade, lift=-0.075)
    rng = np.random.default_rng(4)
    for ring, (height, count) in enumerate(((86, 8), (74, 20), (62, 30), (50, 38), (40, 40))):
        for i in range(count):
            a = i / count * 360 + ring * 13 + rng.uniform(-6, 6)
            if height < 45 and 110 < a % 360 < 250:
                continue
            base = on(a, height + rng.uniform(-4, 4), -0.05)
            out = unit(base - MIDDLE)
            swirl = unit(np.cross([0, 1, 0], out)) * rng.uniform(-0.8, 0.8)
            long = rng.uniform(0.24, 0.44) * (1 if height > 45 else 0.85)
            way = unit(out * 0.9 + swirl + np.array([0, 0.45 if height > 45 else 0.05, -0.35]))
            bend = unit(swirl * 0.8 + [0, -0.5, -0.6])
            wide = rng.uniform(0.10, 0.17)
            h.lock([base, base + way * long * 0.5 + (0, 0.03, 0), base + way * long * 0.9 + bend * 0.06, base + way * long * 1.05 + bend * 0.15], wide, h.pick(), n=5, ring=5, root=1, thick=0.55, full=0.1, core=base - out)
            if i % 2 == 0:
                h.lock([base, base + unit(way + swirl * 0.7) * long * 0.6, base + unit(way + swirl) * long * 1.1 + bend * 0.1], wide * 0.5, h.pick(), n=4, ring=4, root=1, thick=0.6, full=0.1, core=base - out)
    for i in range(24):  # over the forehead
        a = -58 + i * 5
        h.lock([on(a * 0.8, 60, 0.08), on(a, 42, 0.24 - (i % 2) * 0.05), on(a + 4, 24, 0.26 - (i % 2) * 0.08), on(a + rng.uniform(-7, 7), 13 - (i % 4) * 6, 0.12), on(a + rng.uniform(-9, 9), 5 - (i % 4) * 6, 0.10)], rng.uniform(0.08, 0.15), h.pick(), n=8, ring=5, full=0.4)
    for row in range(5):  # cropped to a point behind
        for i in range(13):
            a = 116 + i * 10.7 + row % 2 * 5
            c = 180 + (a - 180) * 0.90
            h.lock([on(a, 44 - row * 11, 0.05 - row * 0.012), on(c, 30 - row * 12, 0.09 - row * 0.015), on(180 + (a - 180) * 0.76, 12 - row * 11 - abs(i - 6) * -1.5, 0.04 - row * 0.012)], 0.17, h.pick(), n=5, ring=5, root=0.7, thick=0.35)
    return h


def rose_sweep():
    h = Hair("RoseSweep", ["a88398", "cfa5b4", "f7dce3", "e6c0cb", "efced7", "d9b6cf", "bd9fd2"], seed=13, gloss=0.3)
    h.scalp(back(-50, -4))
    for i in range(9):  # from the parting over to the right
        h.tuft([on(-26 + i * 5, 60 + i * 3, 0.03), on(6 + i * 11, 78 - i * 4, 0.22), on(40 + i * 12, 46 - i * 3, 0.30), on(58 + i * 13, 14 - (i % 2) * 8, 0.27), on(64 + i * 13, -7 - (i % 3) * 8, 0.36), on(72 + i * 13, -11 - (i % 3) * 8, 0.62)], 0.42, 1, 0.12, n=16, full=0.4, thick=0.36, taper=1.4)
    h.tuft([on(-12, 70, 0.06), on(20, 58, 0.26), on(44, 26, 0.24), (0.80, -0.10, -0.54), (0.74, -0.50, -0.68), (0.56, -0.90, -0.80), (0.34, -1.22, -0.84)], 0.34, 1, 0.08, n=20, full=0.45, taper=1.4)
    h.lock([on(-8, 72, 0.06), on(28, 52, 0.26), on(56, 20, 0.24), (0.90, -0.16, -0.36), (0.86, -0.52, -0.42), (0.96, -0.76, -0.52)], 0.29, h.pick(), n=17, full=0.45, taper=1.4)
    h.lock([on(-18, 66, 0.05), on(-6, 66, 0.22), on(10, 40, 0.24), on(22, 16, 0.16), on(26, 4, 0.12)], 0.26, h.pick(), n=12, full=0.4, taper=1.4)
    for i in range(6):  # the short side
        h.tuft([on(-22 - i * 7, 74, 0.02), on(-40 - i * 11, 52 - i * 2, 0.15), on(-62 - i * 14, 22, 0.15), on(-68 - i * 15, -2 - (i % 2) * 8, 0.12), on(-66 - i * 15, -16 - (i % 2) * 8, 0.16)], 0.34, 1, 0.09, n=13, full=0.4, thick=0.34, taper=1.3)
    # Behind: long pointed locks from a whorl, over layers that come together in the middle.
    for row in (3, 2, 1):
        count = 13
        for i in range(count):
            a = 92 + i * 176 / (count - 1) + (row % 2) * 6
            c = 180 + (a - 180) * 0.82
            top = 44 - row * 22
            h.lock([on(a + (a - 180) * 0.10, top + 16, 0.02), on(a, top - 2, 0.13 - row * 0.012), on((a + c) / 2, top - 20, 0.15 - row * 0.012), on(c, top - 38 - (i % 2) * 5, 0.13 + (0.10 if row == 3 else 0))], 0.30, h.pick(), n=9, ring=8, root=0.5, thick=0.32, full=0.35, taper=1.2)
    for i in range(11):
        a = 96 + i * 17 
        h.lock([on(200, 76, 0.03), on(190 + (a - 190) * 0.55, 62, 0.17), on(a + 4, 34, 0.24), on(a + 8, 6 - (i % 2) * 8, 0.23), on(a + 4, -16 - (i % 2) * 9, 0.18)], 0.37, h.pick(), n=14, full=0.42, thick=0.36, taper=1.25)
    return h


def rose_lamb():
    h = Hair("RoseLamb", ["d9698f", "f08fae", "ffabc4", "f796b4", "fba6c0", "ffc4d6", "ffffff", "ffffff"], seed=14, gloss=0.35)
    white = h.shades(["f3dbe6", "ffffff"], 2, 141)
    h.scalp(back(-52))
    for i in range(7):
        a = 108 + i * 24
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -2.2, 4, flare=1.0), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(13):
        a = 94 + i * 14.3
        w = (i - 6) / 6
        h.tuft(over((180, 87), (a, 6, 0.12), 4, 0.03) + hang(a, -0.15, -2.45 + abs(w) * 0.4, 8, flare=1.26, wave=0.07, turns=1.0, phase=i * 0.4, curl=(-1 if i < 6 else 1) * 0.20, push=-w * 0.4), 0.42, 2, 0.12, n=20, ring=6, full=0.55, taper=2.2)
    for s in (-1, 1):
        for k in range(2):
            x = 0.60 + k * 0.2
            h.tuft(over((s * (8 + k * 6), 87), (s * (52 + k * 18), 10, 0.11), 4, 0.04) + [(s * 0.79, -0.30, -0.44 + k * 0.08), fit((s * (x + 0.08), -0.72, -0.74)), (s * (x + 0.05), -1.05, -0.80), (s * (x + 0.14), -1.35, -0.80), (s * (x + 0.30), -1.52, -0.84)], 0.28, 1, 0.08, n=18, ring=6)
        h.lock(over((s * 5, 87), (s * 40, 18, 0.12), 4, 0.05) + [(s * 0.56, -0.12, -0.62), (s * 0.48, -0.42, -0.64)], 0.2, h.pick(white if s < 0 else None), n=14, ring=6)
        # A knot of hair on each side of the crown.
        bun = np.array([s * 0.40, 0.76, -0.10])
        for k in range(6):
            a = k * TAU / 6
            r = np.array([math.cos(a) * 0.19, 0, math.sin(a) * 0.19])
            h.lock([bun + (0, -0.05, 0), bun + r + (0, 0.06, 0), bun + r * 0.7 + (0, 0.20, 0), bun + (0, 0.17, 0)], 0.22, h.pick(), n=9, ring=6, tip=0.6, core=bun, thick=0.55)
    h.fringe([(-16, -38, 2), (-9, -26, 14), (-3, -14, 2), (3, -2, 13), (8, 10, 1), (13, 23, 13), (18, 36, 3)], 0.27)
    h.lock(over((-1, 86), (-7, 4, 0.10), 6, 0.06, 0.05), 0.15, white[1], n=12, ring=6)
    h.strays(18)
    return h


def lavender_bob():
    h = Hair("LavenderBob", ["5e5a94", "7f7ab8", "a9a3dc", "8f8ac6", "9b95d0", "b3a6dc", "b0a2d8"], seed=15, gloss=0.42)
    clip, gem = h.strip(["e6e2ee", "ffffff"]), h.strip(["f48ab4", "ffd2e4"])
    h.scalp(back(-50))
    for i in range(12):
        a = 72 + i * 19.6
        w = 1 if i % 2 else -1
        h.tuft(over((180 + (a - 180) * 0.35, 87), (a, 6, 0.13), 5, 0.04) + [on(a + 4, -20, 0.17), on(a - 3, -42, 0.26), on(a + 3, -54, 0.45), on(a + 8 * w, -58, 0.66), on(a + 15 * w, -54, 0.60)], 0.42, 2, 0.10, n=18, ring=6, full=0.55, taper=2)
    for i in range(11):
        a = 82 + i * 19.6
        h.lock([on(a, 4, 0.05), on(a, -30, 0.12), on(a + 4, -50, 0.26), on(a + 10, -58, 0.46), on(a + 18, -56, 0.44)], 0.3, h.pick(), n=10, ring=6, root=0.9)
    for s in (-1, 1):
        h.lock([on(s * 1, 84, 0.04), on(s * 13, 66, 0.18), on(s * 30, 36, 0.16), (s * 0.60, 0.02, -0.62), (s * 0.76, -0.24, -0.54), (s * 0.80, -0.46, -0.52), (s * 0.66, -0.66, -0.60), (s * 0.58, -0.64, -0.68)], 0.34, h.pick(), n=20, full=0.5)
        h.lock([on(s * 1, 82, 0.04), on(s * 18, 62, 0.20), on(s * 48, 34, 0.18), (s * 0.80, 0.0, -0.44), (s * 0.88, -0.30, -0.34), (s * 0.88, -0.56, -0.36), (s * 0.74, -0.74, -0.42)], 0.34, h.pick(), n=20, full=0.5)
        h.lock([on(s * 1, 80, 0.04), on(s * 9, 60, 0.16), on(s * 22, 36, 0.13), on(s * 34, 16, 0.10), (s * 0.58, -0.06, -0.60)], 0.2, h.pick(), n=13, ring=6)
    for k in range(3):
        spot = Place((-0.66 - k * 0.03, 0.34 - k * 0.13, -0.50 + k * 0.03), turn(y=44, z=-24 + k * 6))
        h.solid([(-0.17, -0.022), (0.17, -0.022), (0.19, 0), (0.17, 0.022), (-0.17, 0.022), (-0.19, 0)], 0.035, spot, clip if k != 1 else gem, bevel=0.2)
    h.flower(Place((-0.60, 0.46, -0.54), turn(y=40)), 0.20, gem, clip)
    h.strays(14, 0.10)
    return h


def honey_tail():
    h = Hair("HoneyTail", ["b98a4c", "d8ac68", "f8d798", "e6bd7c", "eeca8a", "fbe0aa", "f0cd90"], seed=16, gloss=0.32)
    scrunch, spots = h.strip(["a8743c", "d9a45e", "a8743c"], edge=0.2), h.flat("4a2c18")
    pin, bright = h.strip(["ff8fb8", "ffc4d8"]), h.strip(["9fd4ff", "e2f3ff"])
    h.scalp(back(-48))
    tie = np.array([0.58, 0.62, 0.20])  # high on the wearer's right
    for i in range(14):
        a = 76 + i * 17.2
        low = -40 + abs(i - 6) * 2.5
        h.lock([on(a, low, 0.03), on(a + (62 - a) * 0.15, low + 32, 0.09), on(a + (62 - a) * 0.55, 46, 0.13), on(a + (64 - a) * 0.8, 52, 0.12), tie - (0.04, 0.02, 0)], 0.32, h.pick(), n=13, ring=6, root=0.12, full=0.4, tip=0.5, thick=0.33)
    ring = np.linspace(0, TAU, 25)
    way = unit(np.array([0.75, 0.55, 0.15]))
    x = unit(np.cross(way, [0, 0, 1])); y = np.cross(way, x)
    path = tie + np.cos(ring)[:, None] * x * 0.17 + np.sin(ring)[:, None] * y * 0.17 + way * 0.02
    h.tube(path, lambda t: 0.10 + 0.022 * np.sin(t * TAU * 9), scrunch, n=54, ring=9)
    for k in range(16):  # leopard
        a = k * TAU / 16 + (k % 2) * 0.1
        out = np.cos(a) * x + np.sin(a) * y
        h.egg((0.07, 0.05, 0.05), Place(tie + out * 0.255 + way * (0.05 if k % 2 else -0.03)), spots, n=4)
    h.ponytail([tie + way * 0.04, tie + way * 0.30, (1.06, 0.72, 0.34), (1.20, 0.26, 0.56), (1.12, -0.30, 0.86), (1.00, -0.85, 1.00), (0.98, -1.35, 1.00), (0.90, -1.85, 1.02)], 0.29, 12, wave=0.08, waves=2.0, curl=0.12)
    h.fringe([(-24, -48, 6), (-18, -34, 17), (-11, -22, 8), (-3, -10, 18), (5, 2, 8), (12, 15, 17), (18, 28, 8), (25, 42, 14)], 0.28, arch=0.08, lift=0.04)
    for s in (-1, 1):
        h.tuft(over((s * 22, 82), (s * 60, 12, 0.13), 4, 0.05) + [(s * 0.78, -0.16, -0.46), (s * 0.70, -0.52, -0.66), (s * 0.82, -0.88, -0.78), (s * 0.66, -1.22, -0.80), (s * 0.80, -1.50, -0.84)], 0.26, 2, 0.08, n=20, ring=6)
        h.lock([on(s * 40, 72, 0.08), on(s * 70, 44, 0.18), (s * 0.98, 0.14, -0.28), (s * 1.02, -0.14, -0.30), (s * 1.12, -0.26, -0.32)], 0.17, h.pick(), n=13, ring=6)
    for k, band in enumerate((pin, bright, pin)):
        h.solid([(-0.16, -0.02), (0.16, -0.02), (0.18, 0), (0.16, 0.02), (-0.16, 0.02), (-0.18, 0)], 0.035, Place((0.62 + k * 0.02, 0.22 - k * 0.07, -0.60 + k * 0.03), turn(y=-42, z=30 - k * 34)), band, bevel=0.2)
    h.strays(18)
    return h


def snow_veil():
    h = Hair("SnowVeil", ["b6b2be", "dedbe4", "ffffff", "eeecf2", "f7f5fa", "ffffff", "ffffff"], seed=17, gloss=0.20, streaks=0.09)
    tie_band = h.strip(["8f8b9a", "ffffff"])
    h.scalp(back(-52))
    # Combed to a low tie on the wearer's right, and the long tail falls from there.
    tie = np.array([0.52, -0.22, 0.74])
    for i in range(14):
        a = 82 + i * 15.0
        h.lock([on(180 + (a - 180) * 0.3, 84, 0.02), on(a, 48, 0.09), on(a + (145 - a) * 0.25, 8, 0.12), on(a + (145 - a) * 0.6, -14, 0.12), tie], 0.34, h.pick(), n=14, ring=6, tip=0.35, full=0.5, thick=0.33)
    h.tube([tie + (0.0, 0.10, -0.10), tie + (0.02, -0.02, 0.0), tie + (0.04, -0.14, 0.06)], 0.17, tie_band, n=6, ring=12)
    with h.tail([tie, (0.70, -0.50, 0.92), (0.80, -0.95, 1.05), (1.00, -1.55, 1.10), (1.10, -2.15, 1.10), (1.25, -2.70, 1.10), (1.55, -3.00, 1.15)]):
        for i in range(13):
            a = i / 13 * TAU
            r = np.array([math.cos(a) * 0.22, 0, math.sin(a) * 0.14])
            w = 1 if i % 2 else -1
            h.tuft([tie + (0, 0.02, 0), tie + (0.10, -0.24, 0.12) + r * 0.7, np.array([0.80, -0.95, 1.05]) + r * 1.4, np.array([1.00, -1.55, 1.10]) + r * 2.0 + (0.08 * w, 0, 0), np.array([1.10, -2.15, 1.10]) + r * 2.4 - (0.10 * w, 0, 0), np.array([1.25, -2.70 - (i % 3) * 0.12, 1.10]) + r * 2.6 + (0.10 * w, 0, 0), np.array([1.50 + r[0] * 2.6, -3.02 - (i % 3) * 0.14, 1.15]), np.array([1.80 + r[0] * 2.6, -3.00 - (i % 3) * 0.14, 1.2])], 0.34, 2, 0.13, n=24, ring=6, full=0.45, core=lambda p: (0.7 + max(0, -p[1]) * 0.18, p[1], 0.95))
    for s in (-1, 1):
        h.tuft(over((s * 10, 87), (s * 56, 12, 0.12), 4, 0.04) + [(s * 0.78, -0.18, -0.46), (s * 0.70, -0.52, -0.60), fit((s * 0.66, -0.86, -0.76)), (s * 0.74, -1.20, -0.82), (s * 0.60, -1.50, -0.84)], 0.30, 2, 0.08, n=18, ring=6)
        h.lock(over((s * 5, 87), (s * 42, 18, 0.12), 4, 0.05) + [(s * 0.58, -0.12, -0.60), (s * 0.52, -0.44, -0.64)], 0.2, h.pick(), n=14, ring=6)
        h.lock([on(s * 84, 40, 0.08), (s * 0.98, 0.02, 0.10), (s * 1.06, -0.36, 0.34), (s * 1.34, -0.70, 0.70), (s * 1.60, -0.74, 0.8)], 0.16, h.pick(), n=16, ring=6)
    h.fringe([(-18, -40, 0), (-11, -28, 12), (-5, -16, -2), (1, -4, 11), (7, 8, -3), (12, 21, 11), (17, 35, 0)], 0.28)
    h.strays(20)
    return h


def ears(h, fur, inner, at=0.44, tall=0.56, wide=0.46, lean=18):
    """Wolf ears with tufts inside."""
    begin = len(h.v)
    _ears(h, fur, inner, at, tall, wide, lean)
    h.firm.append((begin, len(h.v)))


def _ears(h, fur, inner, at, tall, wide, lean):
    for s in (-1, 1):
        root = Place((s * at, 0.76, -0.02), turn(x=-6, z=-s * lean, y=-s * 16))
        side = np.array([(-0.5 * wide, -0.06), (-0.50 * wide, 0.28 * tall), (-0.26 * wide, 0.74 * tall), (0, tall), (0.22 * wide, 0.76 * tall), (0.46 * wide, 0.30 * tall), (0.5 * wide, -0.06)])
        h.solid(side, 0.18, root.on((0, 0, 0.09)), fur, bevel=0.10)
        h.solid(side * [0.70, 0.76] + [0, 0.05], 0.03, root.on((0, 0, -0.085)), inner, bevel=0.2)
        for k in range(5):
            x = (k - 2) * 0.07
            h.lock(root.points([(x, -0.05, -0.10), (x * 1.1, 0.14, -0.17), (x * 0.7, 0.32 - abs(x), -0.12)]), 0.10, inner, n=6, ring=5, core=root.at, thick=0.5)
        for k in range(4):
            x = (-0.5 + k * 0.33) * wide
            h.lock(root.points([(x * 0.9, 0.14 + 0.1 * (k % 2), 0.10), (x * 1.0, 0.0, 0.13), (x * 1.1, -0.16, 0.12)]), 0.16, h.pick(), n=6, ring=5, core=root.at, thick=0.4)


def frost_wolf():
    h = Hair("FrostWolf", ["5d78c4", "87a2e6", "bccdfb", "9fb7f0", "aabff4", "c6d5fd", "b4c8f8"], seed=18, gloss=0.35)
    fur, inner = h.strip(["6f8ad2", "9fb7f0", "c6d5fd"], streaks=0.15), h.strip(["dfe7fb", "ffffff"], streaks=0.1)
    petals, heart, satin, gold, thread = h.strip(["f3b9c8", "ffe6ec", "ffffff"]), h.strip(["c98f3c", "ffe2a0"]), h.strip(["2f55b8", "5f8df0"]), h.strip(["b98a45", "f4d9a0"]), h.strip(["ffe9cf", "f3c79a"], streaks=0.2)
    h.scalp(back(-52))
    ears(h, fur, inner)
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -1.9, 4, flare=0.92), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(11):
        a = 96 + i * 16.8
        h.tuft(over((180, 87), (a, 6, 0.10), 4, 0.02) + hang(a, -0.15, -2.05 - (i % 3) * 0.08, 8, flare=1.20, wave=0.15, turns=1.8, phase=(i // 2) * 1.7, curl=0.20 * (1 if i % 2 else -1)), 0.40, 2, 0.13, n=22, ring=6, full=0.5, taper=2)
    h.plait([on(66, 40, 0.13), on(104, 26, 0.17), on(144, 16, 0.19), on(180, 12, 0.20), on(216, 16, 0.19), on(256, 26, 0.17), on(294, 40, 0.13)], 0.32, None, 13)
    for s in (-1, 1):
        for k in range(2):
            x = 0.62 + k * 0.2
            h.tuft(over((s * (8 + k * 6), 87), (s * (54 + k * 16), 10, 0.12), 4, 0.04) + [(s * 0.80, -0.30, -0.42 + k * 0.06), fit((s * (x + 0.08), -0.72, -0.74)), (s * (x - 0.04), -1.05, -0.80), (s * (x + 0.12), -1.40, -0.78), (s * (x - 0.02), -1.70, -0.80), (s * (x + 0.16), -1.86, -0.86)], 0.30, 1, 0.09, n=22, ring=6)
    h.fringe([(-18, -42, 3), (-11, -29, 14), (-5, -16, 3), (2, -3, 13), (8, 10, 2), (14, 24, 13), (19, 38, 4)], 0.27)
    pin = Place((0.72, 0.42, -0.40), turn(y=-46, z=-6))
    h.bow(pin.on((0, -0.20, 0.03)), 0.72, "4a78e0", "2747a0")
    for k in range(2):
        h.ribbon(pin.points([(0, -0.22, 0.0), (0.06 + k * 0.10, -0.46, -0.05), (0.02 + k * 0.16, -0.74, -0.03)]), 0.14, satin, face=pin.r @ np.array([0, 0, -1]), roll=20)
    h.flower(pin.on((0, 0, -0.07)), 0.46, petals, heart)
    h.beads(pin.on((-0.05, -0.26, -0.10)), 4, 0.065, 0.065, gold)
    h.tassel(pin.on((-0.05, -0.53, -0.10)), 0.72, gold, thread)
    h.strays(16)
    return h


def doll_curls():
    h = Hair("DollCurls", ["a97f7c", "cfa39c", "f3cfc4", "e0b8ad", "e6c0b5", "f6d8ce", "ecc9be"], seed=19, gloss=0.35)
    h.scalp(back(-52))
    for i in range(9):  # short waves behind
        a = 116 + i * 16
        h.tuft(over((180, 87), (a, 6, 0.10), 4, 0.02) + hang(a, -0.10, -0.95, 6, flare=1.0, wave=0.07, turns=1.2, phase=i * 0.8, curl=0.16 * (1 if i % 2 else -1)), 0.42, 1, 0.12, n=18, ring=6, full=0.6, taper=2.2)
    h.lock([on(96, 24, 0.13), on(140, 14, 0.15), on(180, 10, 0.16), on(220, 14, 0.15), on(264, 24, 0.13)], 0.17, h.bands[2], n=16, root=0.8, tip=0.8, taper=8)
    for s in (-1, 1):
        for k in range(4):  # combed to the sides
            h.lock([on(s * 4, 84 - k * 2, 0.04), on(s * (34 + k * 16), 70 - k * 7, 0.10), on(s * (66 + k * 14), 48 - k * 4, 0.13), (s * 0.86, 0.36, 0.05)], 0.34, h.pick(), n=11, ring=6, tip=0.5)
        # Ringlets: bands that wind down around a line, thick at the top and thin at the end.
        top = np.array([s * 0.94, 0.42, 0.02])
        for k in range(5):
            a = k * TAU / 5
            r = np.array([math.cos(a) * 0.26, math.sin(a) * 0.20, 0])
            h.lock([top + (0, 0, 0.0), top + r * 1.0 + (s * 0.10, 0, -0.18), top + r * 1.1 + (s * 0.16, -0.05, 0.10), top + r * 0.5 + (s * 0.10, -0.10, 0.22)], 0.30, h.pick(), n=10, ring=6, tip=0.6, core=top, thick=0.5)
        turns, long = 6.2, 2.55
        with h.tail([(s * (1.10 - 0.12 * q), 0.40 - q * long, 0.02 - 1.02 * smooth((q - 0.04) / 0.26)) for q in np.linspace(0, 1, 9)]):
            for strand in range(2):
                t = np.linspace(0, 1, 90)
                a = s * (t * turns * TAU + strand * math.pi)
                r = 0.34 * (1 - t) ** 0.55 * (0.75 + 0.6 * np.sin(np.minimum(t * 1.8 + 0.15, 1) * math.pi)) + 0.05
                ahead = np.clip((t - 0.04) / 0.26, 0, 1)
                axis = np.column_stack([s * (1.10 - 0.12 * t), 0.40 - t * long, 0.02 - 1.02 * ahead * ahead * (3 - 2 * ahead)])
                path = axis + np.column_stack([np.cos(a) * r, 0 * a, np.sin(a) * r])
                c = path
                way = unit(np.gradient(c, axis=0))
                out = unit(c - axis)
                wide = (0.40 * (1 - t) ** 0.5 + 0.05) * np.clip(t * 14 + 0.3, 0, 1)
                band = h.pick()
                side = np.cross(way, out)
                ringn = 6
                ang = np.arange(ringn) / ringn * TAU
                x, y = np.cos(ang), np.sin(ang)
                y = np.where(y > 0, y, -0.4 * np.abs(y))
                v = c[:, None] + side[:, None] * (x[None, :, None] * wide[:, None, None] / 2) + out[:, None] * (y[None, :, None] * wide[:, None, None] * 0.22)
                f = []
                for i in range(len(c) - 1):
                    for j in range(ringn):
                        p, q = i * ringn + j, i * ringn + (j + 1) % ringn
                        f += [(p, q, q + ringn), (p, q + ringn, p + ringn)]
                v = v.reshape(-1, 3)
                u = np.mod(t * 1.0, 1)
                uv = np.stack([np.repeat(u[:, None], ringn, 1), np.repeat((x[None] * 0.46 + 0.5), len(c), 0)], -1).reshape(-1, 2)
                h.add(v, outward(v, f, np.repeat(c, ringn, 0)), uv, band)
            end = np.array([s * 0.98, 0.40 - long, -1.0])
            h.lock([end + (0, 0.12, 0), end + (s * 0.02, -0.04, 0), end + (s * 0.12, -0.10, 0), end + (s * 0.16, 0.0, 0), end + (s * 0.08, 0.03, 0)], 0.10, h.pick(), n=14, ring=6, core=end)
        h.tuft(over((s * 12, 86), (s * 58, 10, 0.12), 4, 0.04) + [(s * 0.72, -0.20, -0.50), (s * 0.62, -0.50, -0.62), (s * 0.70, -0.72, -0.72)], 0.24, 1, 0.07, n=16, ring=6)
    # A straight, full fringe.
    for k in range(13):
        a = -42 + k * 7
        h.lock(over((a * 0.45, 86), (a, 10, 0.05), 5, 0.06, 0.04) + [on(a, 4 - (k % 2) * 3, 0.05)], 0.21, h.pick(), n=9, ring=6, tip=0.5, taper=4, root=0.5, full=0.4)
    h.strays(12, 0.09)
    return h


def lion_mane():
    h = Hair("LionMane", ["8f8784", "bab2ac", "ece6df", "d6cec7", "dfd8d1", "f1ece6", "f6f2ec"], seed=20, gloss=0.15, streaks=0.14)
    tie = h.strip(["2a2522", "4d443e", "2a2522"], edge=0.2)
    h.scalp(back(-52, -4, 44))
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -2.1, 4, flare=0.95), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for row in range(6):  # jagged layers, the lowest first
        level = 5 - row
        y = -0.05 - level * 0.40
        for i in range(10):
            a = 92 + i * 19.6 + (row % 2) * 9
            if a > 276:
                continue
            r = 0.92 + level * 0.045 - (0 if level else 0.05)
            g = math.radians(a)
            out = np.array([math.sin(g), 0, -math.cos(g)])
            base = out * (r - 0.16) + np.array([0, y + 0.42, 0.05])
            w = 1 if (i + row) % 2 else -1
            side = np.array([math.cos(g), 0, math.sin(g)]) * w
            pts = [base, out * (r - 0.02) + [0, y + 0.10, 0.05], out * (r + 0.05) + side * 0.04 + [0, y - 0.22, 0.05], out * (r + 0.12) + side * 0.12 + [0, y - 0.52, 0.05]]
            h.tuft([fit(p, back=0.72) for p in pts], 0.40, 1, 0.10, n=10, ring=6, root=0.5, full=0.35, taper=1.3, thick=0.38)
    for i in range(17):  # swept back from the face
        a = -80 + i * 10
        first = unit((on(a * 0.9, 42 - abs(a) * 0.42) - MIDDLE) / REACH)
        last = unit((on(180 - a * 0.9 + (5 if i % 2 else -5), 14 - (i % 3) * 9) - MIDDLE) / REACH)
        path = []
        for t, lift in ((0, 0.02), (0.22, 0.22), (0.45, 0.25), (0.70, 0.22), (0.88, 0.20), (1.0, 0.30)):
            d = unit(first * (1 - t) + last * t + np.array([0, 1.0 - abs(a) / 110, 0]) * math.sin(t * math.pi))
            path.append(MIDDLE + d * REACH * (1 + lift))
        h.lock(path, 0.34, h.pick(), n=16, ring=7, root=0.3, full=0.4, taper=1.5, thick=0.4)
        if i % 2:  # shorter ones on top that stick up at the end
            up = np.array(path)[:4]
            h.lock(np.vstack([up * [1, 1.02, 1], [up[-1] + (up[-1] - up[-2]) * 0.35 + (up[-1] - MIDDLE) * 0.16]]), 0.24, h.pick(), n=12, ring=6, root=0.3, full=0.4, taper=1.3, thick=0.45)
    for s in (-1, 1):
        for k in range(3):
            h.lock([on(s * (60 + k * 12), 50 - k * 9, 0.10), (s * 0.96, 0.24 - k * 0.14, -0.28 + k * 0.14), (s * 1.06, 0.06 - k * 0.16, -0.28 + k * 0.16), (s * 1.18, -0.02 - k * 0.18, -0.26 + k * 0.18)], 0.27, h.pick(), n=9, ring=6, taper=1.2)
        path = [(s * 0.76, -0.02, -0.42), (s * 0.80, -0.36, -0.60), (s * 0.76, -0.76, -0.80), (s * 0.74, -1.20, -0.82)]
        h.plait(path, 0.36, None, 5)
        h.tube([(s * 0.74, -1.17, -0.80), (s * 0.74, -1.33, -0.80)], 0.115, tie, n=3, ring=12)
        for k in range(5):
            a = k * TAU / 5
            r = np.array([math.cos(a) * 0.09, 0, math.sin(a) * 0.07])
            h.lock([np.array([s * 0.74, -1.30, -0.80]), np.array([s * 0.74, -1.48, -0.80]) + r * 1.3, np.array([s * 0.74, -1.72, -0.80]) + r, np.array([s * 0.74, -1.92, -0.80])], 0.16, h.pick(), n=8, ring=6, core=(s * 0.74, -1.5, -0.80), thick=0.6)
    return h


def silver_sage():
    h = Hair("SilverSage", ["8f979c", "b9c1c4", "eef2f1", "d5dcdc", "dfe5e4", "f3f6f5", "e9eeed"], seed=21, gloss=0.22, streaks=0.15)
    h.scalp(back(-52, -4, 40))
    tie = np.array([0, 0.82, 0.16])
    for i in range(20):  # up into the knot
        a = i * 18
        low = float(np.interp(abs((a + 180) % 360 - 180), [0, 50, 90, 180], [38, 30, 8, 14]))
        h.lock([on(a, low, 0.02), on(a, low + 24, 0.09), on(a, 74, 0.09), tie], 0.25, h.pick(), n=9, ring=6, root=0.2, full=0.4, tip=0.5, thick=0.35)
    for k in range(9):
        a = k * TAU / 9
        d = np.array([math.cos(a), 0, math.sin(a)])
        h.lock([tie + (0, -0.02, 0), tie + d * 0.20 + (0, 0.10, 0), tie + d * 0.22 + (0, 0.28, 0), tie + d * 0.10 + (0, 0.40, 0), tie + (0, 0.36, 0)], 0.22, h.pick(), n=11, ring=6, tip=0.7, core=tie + (0, 0.18, 0), thick=0.5)
    ring = np.linspace(0, TAU, 21)
    h.lock(tie + np.column_stack([np.cos(ring) * 0.17, ring * 0 + 0.02, np.sin(ring) * 0.17]), 0.13, h.bands[1], n=24, ring=6, root=1, tip=1, taper=9, core=tie, thick=0.6)
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -2.9, 4, flare=0.84), 0.62, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for i in range(14):  # long and straight
        a = 92 + i * 13.5
        h.tuft([on(a, 28, 0.02), on(a, 4, 0.10)] + hang(a, -0.2, -3.05 - (i % 3) * 0.12, 6, flare=0.92, wave=0.03, turns=0.7, phase=i, curl=0.05 * (1 if i % 2 else -1)), 0.36, 2, 0.09, n=16, ring=6, full=0.5, taper=2.6)
    for s in (-1, 1):
        for k in range(3):  # parted in front
            h.lock([on(s * 2, 58 - k * 5, 0.05), on(s * (16 + k * 6), 48 - k * 3, 0.15), on(s * (36 + k * 8), 24 - k * 3, 0.15), on(s * (52 + k * 8), 2 - k * 6, 0.15), on(s * (60 + k * 8), -10 - k * 7, 0.24)], 0.24, h.pick(), n=12, ring=6, full=0.4)
        h.lock([on(s * 80, 30, 0.10), (s * 1.0, 0.10, 0.0), (s * 1.10, -0.08, 0.02), (s * 1.18, -0.10, 0.02)], 0.2, h.pick(), n=9, ring=6)
        for k in range(2):
            x = 0.62 + k * 0.14
            h.tuft([on(s * 66, 24, 0.08), (s * 0.80, -0.14, -0.38), fit((s * (x + 0.06), -0.66, -0.74)), (s * x, -1.30, -0.80), (s * (x + 0.05), -1.95, -0.80), (s * x, -2.45 - k * 0.15, -0.84)], 0.20, 1, 0.06, n=15, ring=6)
    h.strays(12, 0.08, 0.05)
    return h


def tide_locs():
    h = Hair("TideLocs", ["2d1410", "4a231b", "6b382c", "55291f", "5f3026", "6f3b2e"], seed=22, gloss=0.10, streaks=0.16)
    leather, bone, blue, stripe = h.strip(["6b4a2c", "a9814f", "6b4a2c"], edge=0.2), h.strip(["d6bd95", "fff0d2"]), h.strip(["1f4f8f", "4a90d8"]), h.flat("3a2418")
    h.scalp(back(-44, -4, 32))
    tie = np.array([0, 0.74, 0.44])
    def loc(points, r=0.075):
        """One dreadlock: round, with knots along it."""
        shift = h.rng.uniform(0, 6)
        h.tube(points, lambda t: r * (1 - 0.35 * t ** 3) * (1 + 0.16 * np.sin(t * 34 + shift) + 0.08 * np.sin(t * 71 + shift)) * np.clip((1 - t) * 9, 0.15, 1), h.pick(), n=26, ring=7)
    def cuff(points, at, long, r, band):
        c = curve(points, 60)
        i = int(at * 60)
        a, b = c[i], c[min(60, i + max(1, int(long / max(np.linalg.norm(c[-1] - c[0]), 0.1) * 60)))]
        h.tube([a, (a + b) / 2, b], r, band, n=3, ring=10)
    for i in range(20):  # pulled back in rows
        a = i * 18
        low = float(np.interp(abs((a + 180) % 360 - 180), [0, 50, 90, 180], [38, 28, 0, -40]))
        h.lock([on(a, low, 0.02), on(a + (180 - a) * 0.10 if a <= 180 else a - (a - 180) * 0.10, low + 26, 0.08), on(a + (180 - a) * 0.35 if a <= 180 else a - (a - 180) * 0.35, 62, 0.12), tie], 0.24, h.pick(), n=10, ring=7, root=0.4, full=0.3, tip=0.6, thick=0.45)
    ring = np.linspace(0, TAU, 25)
    way = unit(np.array([0, 0.75, 0.65]))
    x = np.array([1.0, 0, 0]); y = np.cross(way, x)
    for k, (band, r, off) in enumerate(((leather, 0.05, -0.02), (bone, 0.045, 0.06))):
        h.tube(tie + np.cos(ring)[:, None] * x * 0.23 + np.sin(ring)[:, None] * y * 0.23 + way * off, r, band, n=30, ring=7)
    for k in range(7):
        a = k * TAU / 7
        h.egg((0.10, 0.09, 0.09), Place(tie + np.cos(a) * x * 0.27 + np.sin(a) * y * 0.27 + way * 0.13), blue if k % 2 else bone, n=5)
    with h.tail([tie, tie + way * 0.24, (0, 0.98, 0.98), (0, 0.42, 1.24), (0, -0.40, 1.26), (0, -1.05, 1.18), (0, -1.90, 1.16)]):
        for i in range(17):
            a = i / 17 * TAU
            r = np.array([math.cos(a) * 0.20, 0, 0]) + y * math.sin(a) * 0.18
            s = math.cos(a)
            long = -1.60 - ((i * 5) % 7) * 0.13
            pts = [tie, tie + way * 0.24 + r * 1.1, np.array([s * 0.44, 0.98 + 0.10 * math.sin(a), 0.98]) + r * 0.3, np.array([s * 0.62, 0.42, 1.24 + 0.14 * math.sin(a)]), np.array([s * 0.70, -0.40, 1.26 + 0.16 * math.sin(a)]), np.array([s * 0.72 + 0.06 * (-1) ** i, -1.05, 1.18 + 0.16 * math.sin(a)]), np.array([s * 0.76, long, 1.16 + 0.12 * math.sin(a)])]
            loc(pts, 0.095)
            if i % 3 == 0:
                cuff(pts, 0.66, 0.10, 0.115, bone); cuff(pts, 0.72, 0.10, 0.115, blue); cuff(pts, 0.78, 0.09, 0.112, bone)
            elif i % 3 == 1 and i % 2:
                cuff(pts, 0.55, 0.16, 0.112, leather)
    for s in (-1, 1):
        for k in range(2):
            pts = [on(s * (48 + k * 16), 40 - k * 8, 0.07), (s * (0.82 + k * 0.05), 0.10, -0.42 + k * 0.16), (s * (0.84 + k * 0.05), -0.30, -0.50 + k * 0.14), fit((s * (0.76 + k * 0.10), -0.78, -0.76)), (s * (0.74 + k * 0.12), -1.18 - k * 0.12, -0.80)]
            loc(pts, 0.085)
            if k == 0:
                cuff(pts, 0.60, 0.10, 0.108, bone); cuff(pts, 0.68, 0.10, 0.108, blue); cuff(pts, 0.76, 0.10, 0.106, bone)
    return h


def heart_twins():
    h = Hair("HeartTwins", ["0e0c10", "1c191e", "39343d", "1f1b22", "28232b", "3b3640"], seed=23, gloss=0.40)
    pink = h.shades(["ff5f9e", "ff8cba", "ff74ab"], 2, 231)
    heart, pin = h.strip(["ff5c9c", "ff9cc6"], gloss=0.2), h.strip(["cfccd6", "ffffff"])
    h.scalp(back(-50), h.bands[1])
    for i in range(16):  # smooth, from the parting to the sides
        s = 1 if i < 8 else -1
        k = i % 8
        h.lock([on(180 + s * 5, 84 - k * 17, 0.05), on(180 - s * 8, 82 - k * 16.5, 0.09), on(180 - s * 34, 74 - k * 15, 0.11), on(180 - s * 66, 60 - k * 9, 0.11), on(s * 94, 46 - k * 1.5, 0.10)], 0.38, h.pick(), n=11, ring=6, root=0.9, tip=0.4, thick=0.24)
    heart_shape = np.array([(math.sin(t) ** 3 * 0.5, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 32) for t in np.linspace(0, TAU, 26, endpoint=False)])
    for s in (-1, 1):
        for k in range(3):
            h.lock([on(s * 5, 84 - k * 2, 0.04), on(s * (30 + k * 8), 72 - k * 11, 0.09), on(s * (62 + k * 6), 54 - k * 6, 0.11), on(s * 90, 46, 0.12)], 0.28, h.pick(), n=9, ring=6, tip=0.5, thick=0.3)
        tie = np.array([s * 0.84, 0.52, 0.06])
        way = [tie, tie + (s * 0.20, 0.12, -0.04), (s * 1.16, 0.30, -0.24), (s * 1.18, -0.16, -0.62), (s * 1.06, -0.62, -0.90), (s * 0.98, -1.00, -0.94), (s * 0.94, -1.34, -0.95)]
        h.ponytail(way, 0.23, 10, wave=0.03, curl=0.06)
        with h.tail(way):
            for k in range(2):  # a pink lock in front
                h.lock([np.array(p) + (s * (0.05 + k * 0.11), 0, -0.17 + k * 0.03) for p in way[1:]] + [(s * (1.10 + k * 0.10), -1.46, -1.10), (s * (1.22 + k * 0.08), -1.40, -1.08)], 0.17, pink[k], n=20, ring=7, core=lambda p: (s * 1.05, p[1], p[2] + 0.3), full=0.4)
        for k in range(2):
            h.lock([tie, tie + (s * 0.22, 0.16, -0.04), tie + (s * 0.46, 0.06 - k * 0.12, -0.05), tie + (s * 0.66, 0.10 - k * 0.24, -0.05)], 0.12, h.pick(), n=10, ring=6)
        for k, (x, y, z, size, roll) in enumerate(((0.02, 0.12, -0.18, 0.38, 14), (0.24, 0.20, -0.10, 0.28, -18), (-0.16, 0.00, -0.18, 0.24, 26), (0.10, -0.12, -0.19, 0.22, -8))):
            h.solid(heart_shape * size, 0.10 * size / 0.38 + 0.03, Place(tie + (s * x, y, z), turn(y=-s * 24, z=roll * s)), heart, bevel=0.35, domed=0.03)
        h.tuft(over((s * 14, 86), (s * 58, 10, 0.11), 4, 0.04) + [(s * 0.72, -0.24, -0.48), (s * 0.66, -0.56, -0.60), (s * 0.62, -0.88, -0.74)], 0.26, 1, 0.06, n=15, ring=6, full=0.55, taper=2.4)
    for k in range(12):
        a = -38 + k * 7
        h.lock(over((a * 0.45, 86), (a, 11, 0.04), 5, 0.06, 0.04) + [on(a, 5 - (k % 2) * 2, 0.04)], 0.2, h.pick(), n=9, ring=6, tip=0.55, taper=4, root=0.5, full=0.4)
    spot = Place(on(-14, 30, 0.19))
    look = unit(spot.at - MIDDLE)
    side = unit(np.cross([0, 1, 0], -look))
    spot.r = np.stack([side, np.cross(-look, side), -look], 1)
    for z in (32, -28):
        h.solid([(-0.17, -0.014), (0.17, -0.014), (0.18, 0), (0.17, 0.014), (-0.17, 0.014), (-0.18, 0)], 0.03, spot.on(z=z), pin, bevel=0.2)
    h.strays(8, 0.07)
    return h


def storm_shag():
    h = Hair("StormShag", ["2a2528", "3a3437", "574f53", "6d6468", "8b8185", "bdb3b6", "e2dadb"], seed=24, gloss=0.18, streaks=0.17)
    h.scalp(back(-52, -6, 40), h.bands[1])
    for i in range(6):
        a = 112 + i * 27
        h.lock([on(a, 20, 0)] + hang(a, -0.1, -1.5, 4, flare=0.90), 0.6, h.bands[1], n=9, ring=6, root=0.9, thick=0.25, full=0.6)
    for row in range(5):  # feathered layers, the lowest first
        level = 4 - row
        y = -0.10 - level * 0.40
        for i in range(10):
            a = 90 + i * 20 + (row % 2) * 9
            if a > 278:
                continue
            g = math.radians(a)
            r = 0.92 + level * 0.05
            out, side = np.array([math.sin(g), 0, -math.cos(g)]), np.array([math.cos(g), 0, math.sin(g)]) * (1 if (i + row) % 2 else -1)
            pts = [out * (r - 0.18) + [0, y + 0.50, 0.05], out * (r - 0.02) + [0, y + 0.14, 0.05], out * (r + 0.02) + side * 0.03 + [0, y - 0.18, 0.05], out * (r + 0.10) + side * 0.12 + [0, y - 0.42, 0.05], out * (r + 0.24) + side * 0.26 + [0, y - 0.54, 0.05]]
            h.tuft([fit(p, back=0.72) for p in pts], 0.33, 1, 0.13, n=9, ring=6, root=0.4, full=0.4, taper=1.4)
    for i in range(15):  # from the crown out over the sides and the back
        a = 48 + i * 18.9
        h.tuft([on(180 + (a - 180) * 0.4, 84, 0.04), on(a, 56, 0.22), on(a + 3, 22, 0.28), on(a - 4, -8, 0.30), on(a + 5, -24, 0.40), on(a + 12, -28, 0.62)], 0.36, 1, 0.14, n=13, ring=6, full=0.42, taper=1.5, thick=0.4)
    for s in (-1, 1):
        for k in range(4):  # parted, sweeping to the sides
            h.tuft([on(s * 2, 80 - k * 3, 0.06), on(s * (16 + k * 7), 68 - k * 3, 0.26), on(s * (36 + k * 9), 40 - k * 4, 0.28), on(s * (50 + k * 9), 12 - k * 4, 0.24), on(s * (54 + k * 9), -6 - k * 5, 0.30), on(s * (62 + k * 9), -14 - k * 5, 0.50)], 0.30, 1, 0.09, n=15, ring=6, full=0.42, taper=1.4, thick=0.4)
        h.lock([on(s * 1, 78, 0.05), on(s * 8, 62, 0.20), on(s * 19, 34, 0.18), on(s * 24, 10, 0.12), on(s * 32, -2, 0.12)], 0.2, h.pick(), n=13, ring=6, taper=1.4)
        for k in range(2):
            x = 0.70 + k * 0.16
            h.tuft([on(s * 70, 14, 0.12), (s * 0.90, -0.26, -0.30), fit((s * (x + 0.08), -0.66, -0.74)), (s * (x + 0.02), -1.0, -0.80), (s * (x + 0.12), -1.35 - k * 0.12, -0.82), (s * (x + 0.28), -1.52 - k * 0.12, -0.88)], 0.27, 2, 0.09, n=16, ring=6, taper=1.5)
    h.strays(18, 0.12)
    return h


ALL = [cotton_bob, cocoa_waves, violet_cascade, neon_bob, plum_blossom, golden_waves, lilac_twins, wind_ponytail, scarlet_ribbon, ashen_shag, valkyrie_braids, spiked_fade, rose_sweep,
    rose_lamb, lavender_bob, honey_tail, snow_veil, frost_wolf, doll_curls, lion_mane, silver_sage, tide_locs, heart_twins, storm_shag]


def _whole(style, covered):
    def made():
        h = style()
        if covered:
            h.cover()
        h.boxier()
        return h
    made.__name__ = style.__name__
    return made


for _name in ("cotton_bob cocoa_waves violet_cascade neon_bob plum_blossom golden_waves lilac_twins wind_ponytail scarlet_ribbon ashen_shag valkyrie_braids spiked_fade rose_sweep "
              "rose_lamb lavender_bob honey_tail snow_veil frost_wolf doll_curls lion_mane silver_sage tide_locs heart_twins storm_shag").split():
    globals()[_name] = _whole(globals()[_name], _name not in ("spiked_fade", "lion_mane"))
