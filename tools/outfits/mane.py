"""Hair in sheets. A sheet is a surface that the hair flows along, from the parting to the tips. It is closed, so no skin ever shows
through, and flat locks lie on it like tiles: wide ones first, then finer ones that overlap them and end in loose points. The locks
follow the sheet, so all of them flow the same way and lie close to the head.

An angle around the head is in degrees, 0 in front and positive towards the wearer's right. Heights are in studs from the middle of
the head, which reaches from -0.6 to 0.6. The eyes end at 0.25, 0.12 to 0.22 to the sides."""
import math
from contextlib import contextmanager
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image
from kit import *
from hair import Hair

AROUND, ALONG = 180, 72  # how finely a sheet is measured
X, Z, LOW, TALL, ROUND = 0.725, 0.735, 0.06, 0.79, 2.25  # the shape of the hair around the head: half as wide, half as deep, where the round part begins, how high, how boxy


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def ease(x, low, high):
    return smooth((np.asarray(x, float) - low) / (high - low))


def spread(*spots):
    """A smooth function of the angle through (angle, value) spots, the same on both sides if only angles from 0 to 180 are given."""
    spots = sorted(spots)
    a, v = np.array([s[0] for s in spots], float), np.array([s[1] for s in spots], float)
    both = a.min() >= 0
    if not both:
        a, v = np.concatenate([a - 360, a, a + 360]), np.tile(v, 3)

    def at(x):
        x = (np.asarray(x, float) + 180) % 360 - 180
        return np.interp(np.abs(x) if both else x, a, v)
    return at


class Sheet:
    """A surface of points [across, along]. closed: the first and the last way down are neighbours."""
    def __init__(self, points, closed=False, core=None):
        p = np.asarray(points, float)
        self.closed, self.p = closed, p
        side = np.gradient(np.concatenate([p[-1:], p, p[:1]]), axis=0)[1:-1] if closed else np.gradient(p, axis=0)
        way = np.gradient(p, axis=1)
        self.wide = np.linalg.norm(side, axis=2) * (len(p) - (0 if closed else 1))
        n = np.cross(side, way)
        size = np.linalg.norm(n, axis=2, keepdims=True)
        n = n / np.maximum(size, 1e-9)
        core = p.mean(0) if core is None else np.asarray(core, float)
        self.core = core
        away = np.sum(n * (p - core), 2)
        if np.sum(away * size[..., 0]) < 0:
            n = -n
        # Where all ways meet there is no room for a direction, so it comes from farther down.
        thin = size[..., 0] < 1e-5
        for k in range(p.shape[1] - 2, -1, -1):
            n[thin[:, k], k] = n[thin[:, k], k + 1]
        self.n = unit(n)
        self.way = unit(way)
        self.side = unit(side)
        self.long = np.linalg.norm(np.diff(p, axis=1), axis=2).sum(1)

    def _look(self, table, u, s):
        rows = table.shape[0]
        at = np.array([np.asarray(u) * (rows if self.closed else rows - 1), np.asarray(s) * (table.shape[1] - 1)])
        if self.closed:
            at[0] %= rows
            table = np.concatenate([table, table[:1]])
        return np.stack([map_coordinates(table[..., k], at, order=1, mode="nearest") for k in range(table.shape[2])], -1)

    def at(self, u, s):
        """Places on the sheet with their directions: the place, away from the head, along the hair."""
        s = np.asarray(s, float)
        p, n, w = self._look(self.p, u, s), unit(self._look(self.n, u, s)), unit(self._look(self.way, u, s))
        over = np.clip(s - 1, 0, None)[..., None]
        return p + w * over * self.long.mean(), n, w

    def wavy(self, size, waves=1.5, start=0.3, shift=0.0, out=0.45, phase=0.0, end=1.0):
        """The same sheet in waves. size is in studs, start where they begin, shift by how many turns the two edges differ, out how much they also
        come forward."""
        count, long = self.p.shape[:2]
        s = np.linspace(0, 1, long)[None]
        u = np.linspace(0, 1, count)[:, None]
        turn = ((s - start) / (1 - start) * waves + u * shift + phase) * TAU
        force = size * smooth((s - start) / 0.25) * (1 + (end - 1) * s)
        p = self.p + self.side * (force * np.sin(turn))[..., None] + self.n * (force * out * np.cos(turn))[..., None]
        return Sheet(p, self.closed, self.core)

    def room(self, u, s):
        return self._look(self.wide[..., None], u, s)[..., 0]

    def steps(self, u, first, last, count):
        """Shares along the way at this place across, closer together where it bends."""
        s = np.linspace(first, last, 80)
        p = self.at(np.full(80, float(u)), s)[0]
        move = np.diff(p, axis=0)
        size = np.linalg.norm(move, axis=1)
        way = move / np.maximum(size, 1e-9)[:, None]
        angle = np.concatenate([[0], np.arccos(np.clip(np.sum(way[1:] * way[:-1], 1), -1, 1))])
        angle = np.convolve(np.pad(angle, 4, mode="edge"), np.ones(9) / 9, "valid")
        cost = np.concatenate([[0], np.cumsum(size / max(size.sum(), 1e-6) + angle / max(angle.sum(), 1.2) * 1.3)])
        return np.interp(np.linspace(0, cost[-1], count + 1), cost, s)


def around(sweep=0, first=-180, last=180, count=AROUND):
    return np.linspace(first, last, count, endpoint=last - first < 359.9)


def head(hem, part=None, drift=None, size=None, tuck=None, first=-180, last=180, bend=0.0, rise=0.0, fine=140, after=None, x=1.0, z=1.0):
    """The sheet over the head. Functions of the angle: hem(a) how far down it goes, part(a) the (x, z) spot on top where that hair
    starts, drift(a) degrees it turns aside on its way down, tuck(a) how much closer to the head its end is, size(a, y) more or less
    room. after(p, a, s) changes the finished points."""
    a = around(0, first, last)
    whole = last - first > 359.9
    start = np.array([part(v) for v in a]) if part else np.zeros((len(a), 2)) + [0, 0.10]
    low = np.asarray(hem(a), float)
    t = np.linspace(0, 1, fine)
    # From the parting out to the edge of the head, and then straight down.
    k = np.sin(t * math.pi / 2) ** 0.9
    rad = np.radians(a)[:, None]
    edge = np.stack([np.sin(rad), -np.cos(rad)], -1)
    flat = start[:, None] * (1 - k[None, :, None]) + edge * k[None, :, None] * [X, Z]
    flat = flat + np.stack([np.cos(rad), np.sin(rad)], -1) * (bend * np.sin(k * math.pi))[None, :, None]
    out = np.sqrt((flat[..., 0] / X) ** 2 + (flat[..., 1] / Z) ** 2)
    flat = flat / np.maximum(out, 1)[..., None]
    out = np.minimum(out, 1)
    y = LOW + (TALL + rise) * (1 - out ** ROUND) ** (1 / ROUND)
    down = np.linspace(0, 1, fine)[1:]
    reach = np.minimum(low, LOW - 0.02)
    under = np.stack([np.repeat(edge[:, :, 0] * X, fine - 1, 1), LOW + (reach[:, None] - LOW) * down[None], np.repeat(edge[:, :, 1] * Z, fine - 1, 1)], -1)
    p = np.concatenate([np.stack([flat[..., 0], y, flat[..., 1]], -1), under], 1)
    result = np.zeros((len(a), ALONG, 3))
    for i in range(len(a)):
        q = p[i]
        high = q[:, 1]
        stop = np.nonzero(high <= low[i])[0]
        if len(stop) and stop[0] > 0:
            j = stop[0]
            share = (high[j - 1] - low[i]) / max(high[j - 1] - high[j], 1e-9)
            q = np.vstack([q[:j], q[j - 1] + (q[j] - q[j - 1]) * share])
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        want = np.linspace(0, along[-1], ALONG)
        result[i] = np.stack([np.interp(want, along, q[:, j]) for j in range(3)], 1)
    s = np.linspace(0, 1, ALONG)[None]
    scale = np.ones((len(a), ALONG))
    if size:
        scale = scale * size(a[:, None], result[..., 1])
    if tuck:
        scale = scale * (1 - np.asarray(tuck(a), float)[:, None] * smooth((s - 0.45) / 0.55))
    turned = np.radians(np.asarray(drift(a), float))[:, None] * smooth(s) if drift else np.zeros((1, 1))
    c, d = np.cos(turned), np.sin(turned)
    px, pz = result[..., 0] * scale * x, result[..., 2] * scale * z
    result = np.stack([px * c - pz * d, result[..., 1], pz * c + px * d], -1)
    if after:
        result = after(result, a[:, None], s)
    return Sheet(result, whole, core=(0, 0.0, 0.02))


def across(ways, count=72, core=None):
    """A sheet through several ways down, given as lists of points."""
    lines = np.array([curve(w, ALONG - 1) for w in ways])
    return Sheet(np.stack([curve(lines[:, k], count - 1) for k in range(ALONG)], 1), core=core)


def onto(p, room=1.0):
    """The place on the surface of the hair that lies in the direction of p from the middle of the head."""
    p = np.asarray(p, float) - [0, LOW, 0]
    flat = np.sqrt((p[..., 0] / X) ** 2 + (p[..., 2] / Z) ** 2)
    high = np.where(p[..., 1] > 0, np.abs(p[..., 1]) / TALL, 0)
    size = (np.maximum(flat, 1e-6) ** ROUND + high ** ROUND) ** (-1 / ROUND)
    return p * (size * room)[..., None] + [0, LOW, 0]


def gather(line, tie, count=96, close=0.86, room=0.985):
    """The sheet of hair that is combed from a line around the head to where it is tied. line is a closed loop of points."""
    loop = curve(np.vstack([line, line[:1]]), count)[:-1]
    start, end = loop - [0, LOW, 0], np.asarray(tie, float) - [0, LOW, 0]
    size = np.linalg.norm(start, axis=1)
    d0, d1 = unit(start), unit(end)
    angle = np.arccos(np.clip(d0 @ d1, -1, 0.99999))[:, None]
    s = np.linspace(0, 1, ALONG)[None]
    way = (np.sin((1 - s) * angle) / np.sin(angle))[..., None] * d0[:, None] + (np.sin(s * angle) / np.sin(angle))[..., None] * d1[None, None]
    p = onto(way + [0, LOW, 0], 1.0) - [0, LOW, 0]
    # Close to the skin at the hairline.
    p = p * (room * (close + (1 - close) * smooth(s / 0.22)))[..., None] + [0, LOW, 0]
    return Sheet(p, True, core=(0, 0, 0))


def rope(points, wide, deep=None, count=48, face=(0, 0, 1), roll=0.0):
    """A closed sheet around a line of points, for tails. wide and deep are functions of how far along, or lists of values."""
    c = curve(points, ALONG - 1)
    t = np.linspace(0, 1, ALONG)
    size = lambda f: f(t) if callable(f) else np.interp(t, np.linspace(0, 1, len(f)), f)
    way = unit(np.gradient(c, axis=0))
    side = np.cross(way, face)
    side = unit(np.where(np.linalg.norm(side, axis=1, keepdims=True) < 0.05, [1.0, 0, 0], side))
    for k in range(1, ALONG):
        side[k] = unit(side[k - 1] - way[k] * (side[k - 1] @ way[k]))
    out = np.cross(side, way)
    w, d = size(wide), size(deep if deep is not None else wide)
    turned = np.radians(roll) * t
    a = np.linspace(0, TAU, count, endpoint=False)[:, None] + turned[None]
    p = c[None] + side[None] * (np.cos(a) * w)[..., None] + out[None] * (np.sin(a) * d)[..., None]
    sheet = Sheet(p, True, core=c)
    sheet.line = c
    return sheet


ACROSS = np.array([-1, -0.62, 0, 0.62, 1.0])  # the corners across a lock
HIGH = np.array([0.0, 0.80, 1.0, 0.80, 0.0])


class Mane(Hair):
    """root, body and tip are the colours along the hair. Every lock takes one of a few slightly different lights of them."""
    def __init__(self, name, stops, seed=0, kinds=6, fine=1.0, gloss=0.24, deep=0.62, contrast=1.0, reach=None, ends=0.35):
        Mesh.__init__(self, "Hair_" + name)
        self.rng = np.random.default_rng(seed + 3)
        self.seed, self.fine, self.gloss, self.deep, self.contrast = seed, fine, gloss, deep, contrast
        self.bands = self.shades(stops, kinds)
        self.inner = self.under(stops)
        self.turn = 0
        self.span, self.capped = None, False
        self.reach, self.ends = reach, ends  # over how many studs the colours change from root to tip, and how much every end has the last one

    def shade_at(self, sheet, along, t):
        """How far through the colours a place is, along a sheet and along its lock."""
        if self.span:
            return self.span[0] + (self.span[1] - self.span[0]) * np.clip(np.asarray(along, float), 0, 1)
        if not self.reach:
            return np.clip(along, 0, 1) if t is None else np.clip(along * (1 - self.ends) + t * self.ends, 0, 1)
        far = np.clip(np.asarray(along) * sheet.long.mean() / self.reach, 0, 1)
        return far if t is None else np.maximum(far, far * (1 - self.ends) + self.ends * t ** 1.5)

    @contextmanager
    def toned(self, first, last):
        """What is made inside takes only this part of the colours, such as a braid around the head."""
        self.span, before = (first, last), self.span
        yield
        self.span = before

    # -- colour ---------------------------------------------------------------------------------------
    def strands(self, stops, light=1.0, seed=0, tall=52, root=0.72, edge=0.38, gloss=None):
        """A band with fine strands: darker at the root and along the edges, with a soft shine over the crown."""
        rng = np.random.default_rng(self.seed * 97 + seed)
        long = self.BAND - 2 * PAD
        u, v = np.linspace(0, 1, long), np.linspace(-1, 1, tall)[:, None]
        base = mix(stops, u) * light
        tone = np.zeros((tall, long))
        for wide, count, force in ((0.030, 34, 0.10), (0.075, 13, 0.085), (0.20, 5, 0.06)):
            for _ in range(int(count * self.fine)):
                middle, start = rng.uniform(-1.05, 1.05), rng.uniform(-0.5, 0.7)
                end = start + rng.uniform(0.5, 1.5)
                line = middle * (1 - 0.25 * u) + rng.uniform(-0.12, 0.12) * u
                fade = np.clip((u - start) * 7, 0, 1) * np.clip((end - u) * 7, 0, 1)
                tone += rng.choice([-1.25, 1.0]) * force * np.exp(-((v - line) / wide) ** 2) * fade
        shine = (gloss if gloss is not None else self.gloss) * np.exp(-((u - 0.30 - 0.02 * np.sin(v * 7 + seed)) / 0.085) ** 2) * (1 - v ** 2 * 0.7)
        value = (1 + np.clip(tone, -0.30, 0.30) * self.contrast) * (1 - edge * np.abs(v) ** 5) * (root + (1 - root) * np.clip(u / 0.24, 0, 1) ** 0.8)
        row = base[None] * value[..., None]
        row = row + (255 - row) * np.clip(shine + np.clip(tone, 0, 1) * shine * 3, 0, 0.6)[..., None]
        self.strips.append(np.pad(np.clip(row, 0, 255).astype(np.uint8), ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge"))
        return len(self.strips) - 1

    def shades(self, stops, kinds=6, **how):
        lights = (1.0, 0.88, 1.09, 0.95, 1.15, 0.80)[:kinds]
        base = len(self.strips)
        return [self.strands(stops, light, seed=base + k, **how) for k, light in enumerate(lights)]

    def under(self, stops, deep=None):
        """The darker colour of the sheet below the locks."""
        return self.strands([rgb(s) if isinstance(s, str) else s for s in stops], deep or self.deep, seed=77 + len(self.strips), edge=0.0, root=0.85, gloss=0.0)

    def pick(self, bands=None):
        bands = bands or self.bands
        self.turn += 1
        return bands[int(self.rng.integers(len(bands)))]

    # -- shapes ---------------------------------------------------------------------------------------
    def lay(self, sheet, until=0.86, band=None, rows=12, columns=None, deep=0.035, lift=-0.022, first=0.0, u=(0.0, 1.0), step=0.16, inside=True):
        """The sheet itself, with a thickness, or without its inside where nobody can see it. until is how far down it goes, a number or a function of the place across."""
        band = self.inner if band is None else band
        columns = columns or int(np.clip(sheet.wide.max() * (u[1] - u[0]) / step, 6, 44))
        us = np.linspace(u[0], u[1], columns + 1)
        ends = np.array([until(x) if callable(until) else until for x in us])
        s = np.array([sheet.steps(x, first, end, rows) for x, end in zip(us, ends)])
        far = self.shade_at(sheet, s, None)
        grid = np.repeat(us[:, None], rows + 1, 1)
        p, n, _ = sheet.at(grid, s)
        i, j = np.meshgrid(np.arange(columns), np.arange(rows), indexing="ij")
        a = (i * 2 * (rows + 1) + j).reshape(-1)
        b = a + rows + 1
        f = np.concatenate([np.column_stack([a, b, b + 1]), np.column_stack([a, b + 1, a + 1])])
        for side, away in ((1, lift), (-1, lift - deep))[:2 if inside else 1]:
            v = p + n * away
            # Every column has its own corners, so that the strands of the texture repeat.
            vv = np.stack([v[:-1], v[1:]], 1).reshape(-1, 3)
            nn = np.stack([n[:-1], n[1:]], 1).reshape(-1, 3) * side
            uv = np.stack([np.stack([far[:-1], far[1:]], 1), np.broadcast_to(np.array([0.06, 0.94])[None, :, None], (columns, 2, rows + 1))], -1).reshape(-1, 2)
            g = f
            tri = vv[g]
            if np.sum(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]) * nn[g[:, 0]]) < 0:
                g = g[:, ::-1]
            size = np.linalg.norm(np.cross(vv[g[:, 1]] - vv[g[:, 0]], vv[g[:, 2]] - vv[g[:, 0]]), axis=1)
            self.add(vv, g[size > 1e-7], uv, band, nn)

    def tile(self, sheet, u, s=(0.0, 1.0), width=0.2, band=None, rise=0.05, thick=0.045, aside=0.0, flick=0.0, curl=0.0, ramp=0.45, wave=0.0, waves=1.5, phase=0.0, full=0.45, taper=1.5, root=0.35, n=13, free=0.10, end=0.0, soft=0.45, dip=0.02):
        """One flat lock on the sheet, centred at u across and from s[0] to s[1] along. rise is how high it lies, flick how far its end
        turns away from the head, curl how far it turns up, and aside how far it wanders across, all in studs."""
        along = sheet.steps(u, s[0], s[1], n)
        t = (along - s[0]) / (s[1] - s[0])
        shape = np.where(t < full, root + (1 - root) * np.sin(np.clip(t / full, 0, 1) * math.pi / 2), end + (1 - end) * np.clip(1 - np.clip((t - full) / (1 - full), 0, 1) ** taper, 0, 1))
        half = np.maximum(width / 2 * shape, 0.0015)
        middle = np.full(n + 1, float(u))
        room = np.maximum(sheet.room(middle, along), 0.05)
        way = aside * smooth(t) + wave * np.sin(t * waves * TAU + phase) * np.clip(t * 2.5, 0, 1)
        room_low = np.maximum(room, 0.55 * room.max())
        middle = middle + way / room_low
        reach = np.minimum(half / np.maximum(room, 1e-3), width * 0.75 / room.max())
        grid = middle[:, None] + reach[:, None] * ACROSS[None]
        if not sheet.closed:
            grid = np.clip(grid, -0.02, 1.02)
        p, normal, flow = sheet.at(grid, np.repeat(along[:, None], 5, 1))
        up = (rise + dip) * smooth(t / ramp) - dip + flick * np.clip((t - 0.45) / 0.55, 0, 1) ** 2.2
        solid = np.maximum(thick * np.clip(half / (width / 2), 0, 1) ** 0.7, 0.003)
        loose = np.maximum(ease(up, free, free + 0.06), ease(along, 0.90, 1.0))
        rim = np.minimum((up - solid * 0.6) * loose + (-0.012) * (1 - loose), up)
        high = rim[:, None] + (up - rim)[:, None] * HIGH[None] ** 0.8
        low = np.clip((t - 0.62) / 0.38, 0, 1) ** 2.4
        v = p + normal * high[..., None] - flow * (curl * low)[:, None, None]
        below = v[:, 2] - normal[:, 2] * (solid * 1.5)[:, None]
        # On top
        count = n + 1
        i, j = np.meshgrid(np.arange(n), np.arange(4), indexing="ij")
        a = (i * 5 + j).reshape(-1)
        f = np.concatenate([np.column_stack([a, a + 5, a + 6]), np.column_stack([a, a + 6, a + 1])])
        vv = v.reshape(-1, 3)
        own = normals(vv, f)
        base = normal.reshape(-1, 3)
        if np.sum(own * base) < 0:
            f, own = f[:, ::-1], -own
        band = self.pick() if band is None else band
        look = unit(own * (1 - soft) + base * soft)
        uv = np.stack([np.repeat(self.shade_at(sheet, along, t)[:, None], 5, 1), np.repeat((ACROSS * 0.47 + 0.5)[None], count, 0)], -1).reshape(-1, 2)
        self.add(vv, f, uv, band, look)
        # Below, only where it can be seen
        seen = np.nonzero(loose[1:] > 0.02)[0]
        if len(seen):
            k0 = max(seen[0], 0)
            k = np.arange(k0, n)
            under = np.concatenate([v[:, 0], below, v[:, 4]])
            g = []
            for left, right in ((0, count), (count, 2 * count)):
                g += [np.column_stack([left + k, right + k + 1, left + k + 1]), np.column_stack([left + k, right + k, right + k + 1])]
            g = np.concatenate(g)
            m = normals(under, g)
            if np.sum(m * np.concatenate([normal[:, 0], normal[:, 2], normal[:, 4]])) > 0:
                g, m = g[:, ::-1], -m
            uv2 = np.stack([np.tile(uv.reshape(count, 5, 2)[:, 0, 0], 3), np.repeat([0.04, 0.5, 0.96], count)], -1)
            self.add(under, g, uv2, self.inner, m)

    def comb(self, sheet, count, width, s=(0.0, 1.0), u=(0.0, 1.0), jitter=0.35, uneven=0.10, rise=(0.03, 0.07), bands=None, keep=None, until=None, aside=0.0, **how):
        """Locks side by side all over the sheet. uneven is how different their ends are, until(u) where they end, keep(u) whether there is one."""
        rng = self.rng
        order = np.concatenate([np.arange(0, count, 2), np.arange(1, count, 2)])  # every other one lies on its neighbours
        for k in order:
            at = u[0] + (u[1] - u[0]) * (k + 0.5 + rng.uniform(-jitter, jitter)) / count
            if keep and not keep(at):
                continue
            last = (until(at) if until else s[1]) - rng.uniform(0, uneven)
            first = s[0] + (rng.uniform(0, 0.12) if s[0] > 0.02 else 0)
            more = {name: (value(at) if callable(value) else rng.uniform(*value) if isinstance(value, tuple) else value) for name, value in how.items()}
            wide = (width(at) if callable(width) else width) * rng.uniform(0.82, 1.18)
            self.tile(sheet, at, (first, last), wide, self.pick(bands(at) if callable(bands) else bands), rise=rise[0] + (rise[1] - rise[0]) * (0.55 * (k % 2) + 0.45 * rng.uniform()), aside=(aside(at) if callable(aside) else rng.uniform(*aside) if isinstance(aside, tuple) else aside) + rng.uniform(-0.03, 0.03), **more)

    def curl_tube(self, points, wide, turns=5, bands=None, ridge=0.20, ring=22, rows=9, tip=0.12):
        """One long curl like a spiral staircase: a closed cone with a step that winds around it."""
        steps = int(turns * rows)
        c = curve(points, steps)
        t = np.linspace(0, 1, steps + 1)
        way = unit(np.gradient(c, axis=0))
        side = unit(np.cross(way, [0, 0, 1.0]))
        out = np.cross(side, way)
        a = np.linspace(0, TAU, ring + 1)
        size = (np.interp(t, [0, 0.06, 0.22, 0.6, 1], [0.55, 0.86, 1.0, 0.84, tip]) * wide)[:, None]
        band = bands or self.bands
        # How far through the step a corner is: the ribbon is narrow at its upper edge and stands out at its lower one.
        phase = (t[:, None] * turns - a[None] / TAU) % 1
        radius = size * (1 - ridge + ridge * 1.35 * np.minimum(phase / 0.80, (1 - phase) / 0.20) ** 0.85)
        v = c[:, None] + side[:, None] * (np.cos(a)[None] * radius)[..., None] + out[:, None] * (np.sin(a)[None] * radius)[..., None]
        i, j = np.meshgrid(np.arange(steps), np.arange(ring), indexing="ij")
        k = (i * (ring + 1) + j).reshape(-1)
        f = np.concatenate([np.column_stack([k, k + 1, k + ring + 2]), np.column_stack([k, k + ring + 2, k + ring + 1])])
        # The strands run along the ribbon, so across the texture is across the step.
        flow = (t[:, None] * turns * 0.42 + a[None] / TAU * 0.42)
        v = v.reshape(-1, 3)
        f = outward(v, f, np.repeat(c, ring + 1, 0))
        uv = np.stack([np.abs((flow + 0.12) % 1.4 - 0.7) + 0.15, 0.06 + 0.88 * phase], -1).reshape(-1, 2)
        # Triangles over the edge of the step take the colour of one side only.
        p = phase.reshape(-1)[f]
        cut = p.max(1) - p.min(1) > 0.5
        whole = f[~cut]
        self.add(v, whole, uv, self.pick(band), normals(v, f))
        if cut.any():
            g = f[cut]
            w = np.concatenate([v[g[:, x]] for x in range(3)])
            n = np.concatenate([normals(v, f)[g[:, x]] for x in range(3)])
            q = np.arange(len(g))
            uv2 = np.concatenate([np.column_stack([uv[g[:, x], 0], np.full(len(g), 0.03)]) for x in range(3)])
            self.add(w, np.column_stack([q, q + len(g), q + 2 * len(g)]), uv2, self.inner, n)
