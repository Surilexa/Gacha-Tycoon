"""Clothes: smooth shells around a body part, with a painted picture wrapped around each. The picture also holds how far the
cloth stands out, so that folds, pleats and ribs are in the shape and in the shading alike.

Along a shell, s is how far around it a spot is in studs: 0 in the middle of the front, positive to the right as you look at
it from the front. y is the height on the body part."""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
from kit import *


class Shell:
    """Rows from top to bottom: (y, half width, half depth, middle x, middle z, how boxy). Fewer values are filled in."""
    def __init__(self, rows, levels=18, cols=40, place=None):
        rows = np.array([list(r) + [0, 0, 3][len(r) - 3:] if len(r) < 6 else r for r in rows], float)
        fine = np.stack([curve(rows, 200)[:, 0]] * 1, 1)
        fine = self._smooth(rows)
        step = np.linalg.norm(np.diff(fine[:, :3], axis=0), axis=1)
        self.long = np.concatenate([[0], np.cumsum(step)])
        self.fine, self.tall, self.levels, self.cols = fine, self.long[-1], levels, cols
        self.place = place or Place()
        # How far around the front each angle is, on the widest row.
        wide = fine[np.argmax(fine[:, 1] + fine[:, 2])]
        self.angles = np.linspace(-math.pi, math.pi, 721)
        ring = self._ring(wide, self.angles)
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))])
        self.around, self.arc = along[-1], along - along[360]

    @staticmethod
    def _smooth(rows):
        t = np.linspace(0, len(rows) - 1, 241)
        i = np.clip(t.astype(int), 0, len(rows) - 2)
        f = (t - i)[:, None]
        slope = np.zeros_like(rows)
        slope[1:-1] = (rows[2:] - rows[:-2]) / 2
        slope[0], slope[-1] = rows[1] - rows[0], rows[-1] - rows[-2]
        # No overshoot where a value turns around.
        turns = (rows[1:-1] - rows[:-2]) * (rows[2:] - rows[1:-1]) <= 0
        slope[1:-1][turns] = 0
        a, b, m, n = rows[i], rows[i + 1], slope[i], slope[i + 1]
        return (2 * f ** 3 - 3 * f ** 2 + 1) * a + (f ** 3 - 2 * f ** 2 + f) * m + (-2 * f ** 3 + 3 * f ** 2) * b + (f ** 3 - f ** 2) * n

    @staticmethod
    def _ring(row, a):
        _, hx, hz, cx, cz, p = row
        s, c = np.sin(a), np.cos(a)
        r = ((np.abs(s) / hx) ** p + (np.abs(c) / hz) ** p) ** (-1 / p)
        return np.stack([cx - r * s, np.full_like(a, row[0]), cz - r * c], -1)  # s to the viewer's right is -X

    def row(self, d):
        return np.array([np.interp(d, self.long, self.fine[:, i]) for i in range(6)])

    def depth(self, y):
        """How far down the shell a height is."""
        order = np.argsort(self.fine[:, 0])
        return np.interp(y, self.fine[order, 0], self.long[order])

    def angle(self, s):
        return np.interp(np.mod(np.asarray(s, float) + self.around / 2, self.around) - self.around / 2, self.arc, self.angles)

    def point(self, s, y, lift=0.0):
        return self.spot(s, y, lift).at

    def spot(self, s, y, lift=0.0, x=0, turned=0, z=0):
        """A place on the shell whose -Z looks away from it."""
        d = self.depth(y)
        a = float(self.angle(s))
        p = self._ring(self.row(d), np.array([a - 0.03, a, a + 0.03]))
        q = self._ring(self.row(min(d + 0.04, self.tall)), np.array([a]))[0] - self._ring(self.row(max(d - 0.04, 0)), np.array([a]))[0]
        side = unit(p[2] - p[0])
        out = unit(np.cross(side, q))
        if out @ (p[1] - [self.row(d)[3], p[1][1], self.row(d)[4]]) < 0:
            out = -out
        up = unit(np.cross(side, out))
        if up[1] < 0:
            up = -up
        r = np.stack([np.cross(up, -out), up, -out], 1)
        inner = Place(p[1] + out * lift, r)
        return Place(self.place.points(inner.at), self.place.r @ inner.r).on(x=x, y=turned, z=z)

    def paint(self, color, to=None, density=120):
        return Paint(self, color, to, density)


class Paint:
    def __init__(self, shell, color, to=None, density=120):
        self.shell = shell
        self.w, self.h = int(np.clip(shell.around * density, 32, 1020)), int(np.clip(shell.tall * density, 16, 640))
        self.big = (self.w * 2, self.h * 2)
        t = np.linspace(0, 1, self.big[1])
        rows = mix(color if isinstance(color, (list, tuple)) else [color, to or color], t)
        self.image = Image.fromarray(np.repeat(rows[:, None], self.big[0], 1).astype(np.uint8))
        self.pen = ImageDraw.Draw(self.image)
        self.relief = np.zeros((self.h, self.w))
        self.weave = np.zeros((self.h, self.w))
        # Heights and places of every pixel.
        self.y = np.interp(np.linspace(0, shell.tall, self.h), shell.long, shell.fine[:, 0])[:, None]
        self.s = (np.linspace(-0.5, 0.5, self.w) * shell.around)[None]

    def _px(self, points):
        return [((s / self.shell.around + 0.5) * self.big[0], self.shell.depth(y) / self.shell.tall * self.big[1]) for s, y in points]

    def _each(self, points):
        p = self._px(points)
        for k in (-1, 0, 1):
            moved = [(x + k * self.big[0], y) for x, y in p]
            if max(m[0] for m in moved) > -60 and min(m[0] for m in moved) < self.big[0] + 60:
                yield moved

    def poly(self, points, color):
        for p in self._each(points):
            self.pen.polygon(p, fill=_c(color))
        return self

    def line(self, points, width, color, smooth=False):
        if smooth:
            points = [tuple(p[:2]) for p in curve([(a, b, 0) for a, b in points], 24)]
        size = max(1, int(width / self.shell.around * self.big[0]))
        for p in self._each(points):
            self.pen.line(p, fill=_c(color), width=size, joint="curve")
        return self

    def dot(self, s, y, r, color, tall=1.0, turned=0):
        a = np.linspace(0, TAU, 26)
        c, n = math.cos(math.radians(turned)), math.sin(math.radians(turned))
        x, z = np.cos(a) * r, np.sin(a) * r * tall
        return self.poly(list(zip(s + x * c - z * n, y + x * n + z * c)), color)

    def band(self, top, bottom, color):
        a = self.shell.around
        return self.poly([(-a / 2 - 0.1, top), (a / 2 + 0.1, top), (a / 2 + 0.1, bottom), (-a / 2 - 0.1, bottom)], color)

    def area(self, left, right, top, bottom, color):
        return self.poly([(left, top), (right, top), (right, bottom), (left, bottom)], color)

    # -- shape
    def wrinkles(self, force=0.03, across=0.35, down=0.12, seed=0, where=None):
        rng = np.random.default_rng(seed)
        n = gaussian_filter(rng.normal(size=(self.h, self.w)), (down * self.h / self.shell.tall, across * self.w / self.shell.around), mode=("nearest", "wrap"))
        n /= n.std() + 1e-9
        ridge = 1 - np.minimum(np.abs(n) / 1.1, 1)
        self.relief += force * (ridge ** 1.5 * 1.2 - 0.4) * (1 if where is None else where(self.y, self.s))
        return self

    def rib(self, top, bottom, step=0.075, force=0.018):
        on = (self.y <= top) & (self.y >= bottom)
        count = max(4, round(self.shell.around / step))
        self.relief += on * force * np.abs(np.sin(self.s / self.shell.around * math.pi * count))
        return self

    def rings(self, top, bottom, step=0.16, force=0.05, wave=0.03):
        """Folds that lie around, as on a slouchy sock."""
        on = np.clip((top - self.y) * 12, 0, 1) * np.clip((self.y - bottom) * 12, 0, 1)
        y = self.y + wave * np.sin(self.s / self.shell.around * TAU * 2 + self.y * 7)
        self.relief += on * force * (np.abs(np.sin(y / step * math.pi)) ** 0.7 - 0.5)
        return self

    def pleats(self, count, force=0.08, top=None, sharp=0.75):
        """Folds that run down and open towards the hem."""
        y0, y1 = self.y.max() if top is None else top, self.y.min()
        grow = np.clip((y0 - self.y) / (y0 - y1), 0, 1) ** 0.7
        t = np.mod(self.s / self.shell.around * count, 1)
        self.relief += grow * force * (np.where(t < sharp, t / sharp, (1 - t) / (1 - sharp)) - 0.5)
        return self

    def groove(self, points, width=0.03, depth=0.02, smooth=False):
        """A seam: a line pressed into the cloth."""
        self.relief -= depth * self._mask(lambda p: p.line(points, width, "ffffff", smooth))
        return self

    def raise_(self, draw, force):
        """Everything that draw paints stands out by this much."""
        self.relief += force * self._mask(draw)
        return self

    def _mask(self, draw):
        keep, pen = self.image, self.pen
        self.image = Image.new("RGB", self.big)
        self.pen = ImageDraw.Draw(self.image)
        draw(self)
        mask = np.asarray(self.image.convert("L").resize((self.w, self.h), Image.Resampling.BOX), float) / 255
        self.image, self.pen = keep, pen
        return mask

    def stitches(self, points, color, step=0.07, width=0.016, smooth=False):
        line = curve([(a, b, 0) for a, b in points], 100)[:, :2] if smooth or len(points) > 2 else curve([(a, b, 0) for a, b in points], 100)[:, :2]
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        for d in np.arange(0, long[-1] - step * 0.5, step):
            a, b = [tuple(np.interp(x, long, line[:, i]) for i in (0, 1)) for x in (d, d + step * 0.55)]
            self.line([a, b], width, color)
        return self

    def grain(self, force=0.05, seed=3):
        """The threads of the cloth."""
        rng = np.random.default_rng(seed)
        self.weave += force * gaussian_filter(rng.normal(size=(self.h, self.w)), (1.2, 0.5), mode=("nearest", "wrap"))
        return self

    def knit(self, force=0.10, step=0.055):
        x, y = self.s / step, self.y / step
        self.weave += force * (np.abs(np.sin((x + np.abs(np.mod(y, 1) - 0.5)) * math.pi)) - 0.6)
        return self

    # -- pictures on the cloth
    def stamp(self, shape, s, y, size, color, turned=0):
        """Draws one of the outlines in STAMPS."""
        c, n = math.cos(math.radians(turned)), math.sin(math.radians(turned))
        for part in STAMPS[shape]:
            points = [(s + (a * c - b * n) * size, y + (a * n + b * c) * size) for a, b in part]
            self.poly(points, color)
        return self

    def finish(self):
        base = np.asarray(self.image.resize((self.w, self.h), Image.Resampling.BOX), float)
        r = self.relief * self.w / self.shell.around  # in pixels
        wide = np.pad(r, ((0, 0), (12, 12)), mode="wrap")
        cavity = (wide - gaussian_filter(wide, 5, mode="nearest"))[:, 12:-12]
        slope = np.gradient(gaussian_filter(wide, 0.7, mode="nearest"), axis=0)[:, 12:-12]
        side = np.gradient(gaussian_filter(wide, 0.7, mode="nearest"), axis=1)[:, 12:-12]
        light = 1 + np.clip(cavity * 0.09, -0.34, 0.12) + np.clip(slope * 0.16, -0.16, 0.10) - np.clip(np.abs(side) * 0.05, 0, 0.14) + self.weave
        return Image.fromarray(np.clip(base * light[..., None], 0, 255).astype(np.uint8))


def _c(color):
    return tuple(int(v) for v in (rgb(color) if isinstance(color, str) else color))


def _blossom(petals=5, notch=0.16, inner=0.12):
    points = []
    for k in range(petals):
        for a, r in ((-0.5, inner * 2.2), (-0.36, 0.72), (-0.17, 0.98), (-0.05, 1.0), (0, 1 - notch), (0.05, 1.0), (0.17, 0.98), (0.36, 0.72)):
            t = (k + a) / petals * TAU + math.pi / 2
            points.append((math.cos(t) * r / 2, math.sin(t) * r / 2))
    return points


def _oval(x, y, a, b, turned=0, n=18):
    t = np.linspace(0, TAU, n, endpoint=False)
    c, s = math.cos(math.radians(turned)), math.sin(math.radians(turned))
    return [(x + p * c - q * s, y + p * s + q * c) for p, q in zip(np.cos(t) * a, np.sin(t) * b)]


def _heart():
    t = np.linspace(0, TAU, 30, endpoint=False)
    return list(zip(np.sin(t) ** 3 * 0.5, (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 32))


STAMPS = {
    "paw": [_oval(0, -0.16, 0.30, 0.24), _oval(-0.36, 0.10, 0.11, 0.16, 25), _oval(-0.13, 0.28, 0.11, 0.17, 8), _oval(0.13, 0.28, 0.11, 0.17, -8), _oval(0.36, 0.10, 0.11, 0.16, -25)],
    "blossom": [_blossom()],
    "heart": [_heart()],
    "star": [[(0, 0.5), (0.1, 0.1), (0.5, 0), (0.1, -0.1), (0, -0.5), (-0.1, -0.1), (-0.5, 0), (-0.1, 0.1)]],
    "cross": [[(-0.05, 0.5), (0.05, 0.5), (0.035, 0.2), (0.3, 0.215), (0.3, 0.105), (0.035, 0.12), (0.05, -0.5), (-0.05, -0.5), (-0.035, 0.12), (-0.3, 0.105), (-0.3, 0.215), (-0.035, 0.2)]],
    "butterfly": [[(0, 0.05), (0.18, 0.36), (0.44, 0.42), (0.5, 0.2), (0.34, 0.0), (0.06, -0.04)], [(0, 0.0), (0.24, -0.08), (0.36, -0.24), (0.24, -0.42), (0.08, -0.26)],
        [(0, 0.05), (-0.18, 0.36), (-0.44, 0.42), (-0.5, 0.2), (-0.34, 0.0), (-0.06, -0.04)], [(0, 0.0), (-0.24, -0.08), (-0.36, -0.24), (-0.24, -0.42), (-0.08, -0.26)]],
}


class Cloth(Mesh):
    BAND = 256

    def shell(self, shell, paint, cap_top=None, cap_bottom=None, inside=None, span=None, hem=None):
        """Adds a shell with its picture. inside is the colour that shows from below. span keeps only this part of the way
        around, in studs from the middle of the front, and hem(s) lets the lower edge hang lower or higher there."""
        rows, cols = shell.levels, shell.cols
        soft = gaussian_filter(paint.relief, (0.8, 0.8), mode=("nearest", "wrap"))
        # Columns lie where the relief needs them: evenly around.
        s = np.linspace(*(span or (-shell.around / 2, shell.around / 2)), cols + 1)
        a = shell.angle(np.clip(s, -shell.around / 2 + 1e-6, shell.around / 2 - 1e-6))
        d = np.linspace(0, shell.tall, rows + 1)
        v = np.stack([shell._ring(shell.row(k), a) for k in d])
        push = map_coordinates(soft, np.meshgrid(d / shell.tall * (paint.h - 1), (s / shell.around + 0.5) * (paint.w - 1), indexing="ij"), order=1, mode="nearest")
        if not span:
            push[:, -1] = push[:, 0]
        middle = np.stack([[shell.row(k)[3], shell.row(k)[0], shell.row(k)[4]] for k in d])[:, None]
        out = unit((v - middle) * [1, 0, 1])
        v = v + out * push[..., None]
        if hem:
            v[..., 1] += np.array([hem(k) for k in s])[None] * ((d / shell.tall) ** 1.5)[:, None]
        uv = np.stack(np.meshgrid(d / shell.tall, s / shell.around + 0.5, indexing="ij")[::-1], -1)
        f = []
        for i in range(rows):
            for j in range(cols):
                p, q = i * (cols + 1) + j, (i + 1) * (cols + 1) + j
                f += [(p, p + 1, q + 1), (p, q + 1, q)]
        flat = v.reshape(-1, 3)
        f = np.array(f)
        f = outward(flat, f, np.repeat(middle, cols + 1, 1).reshape(-1, 3))
        n = normals(flat, f).reshape(v.shape)
        if not span:
            join = unit(n[:, 0] + n[:, -1])
            n[:, 0], n[:, -1] = join, join
        number = self.picture(paint.finish())
        place = shell.place
        self.add(place.points(flat), f, uv.reshape(-1, 2), number, n.reshape(-1, 3) @ place.r.T)
        if inside is not None:
            shrunk = (middle + (v - middle) * 0.965).reshape(-1, 3)
            band = self.flat(inside)
            self.add(place.points(shrunk), f[:, ::-1], np.full((len(flat), 2), 0.5), band, -n.reshape(-1, 3) @ place.r.T)
        for cap, k, way in ((cap_top, 0, 1), (cap_bottom, rows, -1)):
            if cap is None:
                continue
            band = cap if isinstance(cap, int) else self.flat(cap)
            ring = v[k, :-1]
            pts = np.vstack([ring, (middle[k] + [0, 0, 0])])
            faces = np.array([(j, (j + 1) % cols, cols) for j in range(cols)])
            if np.cross(pts[1] - pts[0], pts[cols] - pts[0])[1] * way < 0:
                faces = faces[:, ::-1]
            self.add(place.points(pts), faces, np.full((len(pts), 2), 0.5), band, np.tile([0, way, 0], (len(pts), 1)) @ place.r.T)
        return self

    def strap(self, shell, points, width, band, lift=0.03, thick=0.04, n=14):
        """A band that lies on a shell along points (s, y)."""
        path = curve([(a, b, 0) for a, b in points], n)
        spots = [shell.spot(p[0], p[1], lift) for p in path]
        self.sheet([q.at for q in spots], [-q.r[:, 2] for q in spots], width, band, thick)

    def sheet(self, points, outs, width, band, thick=0.04, axis=None):
        """A flat band along points, with its own direction to look at each, and real edges."""
        c, out = np.array(points), unit(np.array(outs))
        n = len(c) - 1
        tangent = unit(np.gradient(c, axis=0))
        out = unit(out - tangent * np.sum(out * tangent, 1, keepdims=True))
        side = np.cross(tangent, out)
        w = np.broadcast_to(np.asarray(width, float), (n + 1,))[:, None] / 2
        corners = [side * w + out * thick, side * w, -side * w, -side * w + out * thick]
        t = np.linspace(0, 1, n + 1)
        for a, b, look, across in ((3, 0, out, (0.0, 1.0)), (0, 1, side, (0.95, 1)), (1, 2, -out, (0.4, 0.6)), (2, 3, -side, (0, 0.05))):
            v = np.vstack([c + corners[a], c + corners[b]])
            f = []
            for i in range(n):
                f += [(i, i + 1, n + 2 + i), (i, n + 2 + i, n + 1 + i)]
            f = np.array(f)
            if np.sum(np.cross(v[f[0, 1]] - v[f[0, 0]], v[f[0, 2]] - v[f[0, 0]]) * look[0]) < 0:
                f = f[:, ::-1]
            uv = np.vstack([np.column_stack([t, np.full(n + 1, across[0])]), np.column_stack([t, np.full(n + 1, across[1])])])
            self.add(v, f, uv, band, np.vstack([look, look]))

    def button(self, spot, size, band, deep=0.04):
        a = np.linspace(0, TAU, 14, endpoint=False)
        self.solid(np.column_stack([np.cos(a), np.sin(a)]) * size / 2, deep, spot, band, bevel=0.25)

    def slab(self, spot, wide, tall, deep, band, soft=0.25, bevel=0.12, domed=0.0):
        """A block with round corners, lying on a spot."""
        k = min(wide, tall) / 2 * soft * 2
        points = []
        for cx, cy, start in ((wide / 2 - k, tall / 2 - k, 0), (-wide / 2 + k, tall / 2 - k, 90), (-wide / 2 + k, -tall / 2 + k, 180), (wide / 2 - k, -tall / 2 + k, 270)):
            for a in (0, 30, 60, 90):
                points.append((cx + math.cos(math.radians(start + a)) * k, cy + math.sin(math.radians(start + a)) * k))
        self.solid(points, deep, spot, band, bevel=bevel, domed=domed)

    def cord(self, points, radius, band, n=14, ring=6):
        self.tube(points, radius, band, n=n, ring=ring)

    def bow(self, place, size, color, dark, tails=0.0, tail_width=0.14):
        loop = self.strip([dark, color, color], edge=0.25)
        for s in (-1, 1):
            pts = [(0, 0, 0), (0.18 * s, 0.13, -0.05), (0.38 * s, 0.17, -0.06), (0.45 * s, 0.02, -0.02), (0.36 * s, -0.12, 0.02), (0.16 * s, -0.07, 0.02), (0, 0, 0.0)]
            self.ribbon(place.points(np.array(pts) * size), 0.25 * size, loop, n=14, notch=False, face=place.r @ np.array([0, 0.35, -1]), narrow=0.4)
            if tails:
                self.ribbon(place.points([(0, 0, 0.0), (s * 0.12 * size, -tails * 0.4, -0.02), (s * 0.20 * size, -tails, 0.0)]), tail_width * size, loop, n=8, face=place.r @ np.array([0, 0, -1]), roll=14)
        self.egg((0.15 * size, 0.19 * size, 0.13 * size), place.on((0, 0, -0.03 * size)), loop, n=6, u=(0.4, 1))

    def flower(self, place, size, petals, heart, count=5):
        for k in range(count):
            turned = place.on(z=k * 360 / count)
            outline = [(0, 0.03), (0.13, 0.12), (0.19, 0.28), (0.15, 0.42), (0.05, 0.47), (0, 0.41), (-0.05, 0.47), (-0.15, 0.42), (-0.19, 0.28), (-0.13, 0.12)]
            self.solid(np.array(outline) * size, 0.05 * size, turned.on(x=14), petals, bevel=0.25, domed=0.02 * size, u=lambda p: np.hypot(p[:, 0], p[:, 1]) / (0.47 * size))
        self.egg((0.16 * size, 0.16 * size, 0.12 * size), place.on((0, 0, -0.08 * size)), heart, n=5)

    def tassel(self, place, size, cap, thread):
        self.egg((0.15 * size, 0.13 * size, 0.15 * size), place, cap, n=5)
        self.tube(place.points(np.array([(0, -0.04, 0), (0, -0.25, 0), (0, -0.52, 0)]) * size), lambda t: (0.045 + t * 0.06) * size, thread, n=5, ring=10)


# Parts that several outfits share ------------------------------------------------------------------------------
# An upper body is 2 x 1.6 x 1, with the hips 0.4 below it. An upper arm is 1.17 tall, a lower one 1.05. A lower leg is 1.2
# tall and a foot 0.3. All are 1 wide and deep.

def body(top=0.82, bottom=-1.2, wide=1.04, deep=0.58, waist=0.0, hem=0.0, boxy=3.4, levels=22, cols=44):
    """Around the chest and down over the hips."""
    return Shell([(top, wide * 0.52, deep * 0.72, 0, 0.0, 2.4), (top - 0.07, wide * 0.80, deep * 0.90, 0, 0, 2.8), (top - 0.20, wide * 0.97, deep, 0, 0, boxy), (0.2, wide, deep + 0.02, 0, 0, boxy),
        (-0.35, wide - waist, deep - waist * 0.5, 0, 0, boxy), (bottom + 0.28, wide + hem * 0.7, deep + hem * 0.7, 0, 0, boxy), (bottom, wide + hem, deep + hem, 0, 0, boxy)], levels, cols)


def upper_arm(wide=0.54, puff=0.0, boxy=3.2):
    return Shell([(0.66, wide * 0.55, wide * 0.6, 0, 0, 2.4), (0.60, wide * 0.86, wide * 0.90, 0, 0, 2.8), (0.44, wide, wide, 0, 0, boxy), (0, wide + puff * 0.5, wide + puff * 0.5, 0, 0, boxy), (-0.4, wide + puff, wide + puff, 0, 0, boxy), (-0.64, wide + puff * 0.9, wide + puff * 0.9, 0, 0, boxy)], 12, 26)


def lower_arm(wide=0.54, puff=0.0, cuff=0.50, at=-0.36, boxy=3.2, end=-0.53):
    """A sleeve that gathers in a cuff, which is a little wider than a hand."""
    cuff = max(cuff, 0.545)
    return Shell([(0.58, wide + puff * 0.7, wide + puff * 0.7, 0, 0, boxy), (0.2, wide + puff, wide + puff, 0, 0, boxy), (at + 0.12, wide + puff * 0.8, wide + puff * 0.8, 0, 0, boxy), (at + 0.02, cuff + 0.02, cuff + 0.02, 0, 0, 4.4), (at, cuff, cuff, 0, 0, 4.6), (end, cuff + 0.01, cuff + 0.01, 0, 0, 4.6)], 16, 26)


def shorts(mesh, color="24222a", down=-0.18):
    shell = Shell([(0.60, 0.50, 0.50, 0, 0, 5), (0.2, 0.525, 0.525, 0, 0, 5), (down, 0.53, 0.53, 0, 0, 5)], 4, 20)
    mesh.shell(shell, shell.paint(color, density=40).grain(0.03))


def sock(top, bottom=-0.62, wide=0.53, more=0.0):
    return Shell([(top, wide + 0.02, wide + 0.02, 0, 0, 4.5), (top - 0.12, wide + 0.02, wide + 0.02, 0, 0, 4.5), ((top + bottom) / 2, wide + more, wide + more, 0, 0, 4), (bottom + 0.2, wide - 0.05 + more, wide - 0.05 + more, 0, 0, 3.6), (bottom, wide - 0.09, wide - 0.09, 0, 0, 3.4)], 16, 26)


def sole(low=-0.16, tall=0.20, long=0.74, wide=0.53, ahead=-0.17, heel=0.0):
    """Under a shoe. heel makes it higher behind."""
    return Shell([(low + tall + heel * 0.4, wide - 0.02, long - 0.03, 0, ahead, 2.9), (low + tall * 0.75, wide + 0.02, long + 0.01, 0, ahead, 2.9), (low + tall * 0.3, wide + 0.01, long, 0, ahead, 2.9), (low, wide - 0.03, long - 0.05, 0, ahead, 2.9)], 7, 40)


def shoe(low, high, long=0.72, wide=0.51, ahead=-0.17, ankle=0.50, back=0.0):
    """The upper of a shoe, from the ankle down to the sole."""
    tall = high - low
    return Shell([(high, ankle, ankle, 0, 0.0 + back, 3.4), (high - tall * 0.12, ankle + 0.01, ankle + 0.01, 0, back, 3.4), (high - tall * 0.42, ankle + 0.0, ankle + 0.05, 0, -0.03, 3.1), (high - tall * 0.66, wide, long * 0.90, 0, ahead * 0.72, 2.8), (low + tall * 0.12, wide + 0.015, long + 0.005, 0, ahead, 2.7), (low, wide, long, 0, ahead, 2.7)], 16, 40)


def laces(mesh, shell, band, tops, wide=0.17, eyelet=None, thick=0.022):
    """Crossed laces up the front of a shoe."""
    for low, high in zip(tops[:-1], tops[1:]):
        for s in (-1, 1):
            mesh.cord([shell.point(s * wide, low, 0.02), shell.point(0, (low + high) / 2, 0.055), shell.point(-s * wide, high, 0.02)], thick, band, 4, 5)
    if eyelet is not None:
        for y in tops:
            for s in (-1, 1):
                mesh.button(shell.spot(s * wide, y, 0.005), 0.06, eyelet, 0.02)


def hood(mesh, colors, seed=1, deep=0.30, lining=None, y=0.80):
    """A hood that lies on the shoulders behind the neck."""
    shell = Shell([(y + 0.17, 0.60, 0.42, 0, 0.26, 2.3), (y + 0.15, 0.72, 0.53, 0, 0.27, 2.4), (y - 0.02, 0.80, 0.52 + deep * 0.35, 0, 0.30, 2.5), (y - 0.24, 0.70, 0.46 + deep * 0.5, 0, 0.32, 2.4), (y - 0.45, 0.40, 0.28 + deep * 0.4, 0, 0.34, 2.2)], 12, 34)
    paint = shell.paint(colors).wrinkles(0.05, 0.5, 0.09, seed).grain(0.03)
    mesh.shell(shell, paint, cap_top=lining or (colors[0] if isinstance(colors, list) else colors), cap_bottom=colors[-1] if isinstance(colors, list) else colors)
    # The edge that comes together at the throat.
    band = mesh.strip([colors[0] if isinstance(colors, list) else colors] * 2, edge=0.2)
    ring = [(0.12, y - 0.10, -0.60), (0.40, y + 0.04, -0.46), (0.66, y + 0.13, -0.05), (0.62, y + 0.17, 0.42), (0, y + 0.19, 0.66), (-0.62, y + 0.17, 0.42), (-0.66, y + 0.13, -0.05), (-0.40, y + 0.04, -0.46), (-0.12, y - 0.10, -0.60)]
    mesh.tube(ring, lambda t: 0.085 + 0.055 * np.sin(t * math.pi), band, n=30, ring=9, squash=0.9)


def skirt(mesh, color, count=22, force=0.10, length=1.12, flare=0.42, inside="1d1a22", paint=None, waist=None, top=0.24, cols=None, deep=0.0):
    shell = Shell([(top, 0.99, 0.55, 0, 0, 3.4), (top - 0.14, 1.02, 0.57, 0, 0, 3.4), (top - 0.14 - (length - 0.14) * 0.5, 1.05 + flare * 0.55, 0.62 + deep + flare * 0.62, 0, 0, 2.9), (top - length, 1.08 + flare, 0.66 + deep + flare * 1.1, 0, 0, 2.7)], 9, cols or count * 4)
    p = shell.paint(color, density=112)
    if paint:
        paint(p, shell, top - length)
    p.pleats(count, force, top - 0.13)
    if waist:
        p.band(top + 0.02, top - 0.13, waist)
    p.groove([(-9, top - 0.13), (9, top - 0.13)], 0.03, 0.02)
    p.grain(0.025)
    mesh.shell(shell, p, inside=inside, cap_top=waist or (color if isinstance(color, str) else color[0]))
    return shell
