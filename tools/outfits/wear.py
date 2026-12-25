"""Clothes for the slim figure (see figure.py). Everything is measured from the middle of the head on a character that stands
still with its arms down: the floor is at -4.6, the right arm hangs along x = ARM and the right leg along x = LEG.

A Piece collects one mesh per body part. wrap() puts cloth around something and cuts it at the joints, so that folds and
pictures go on over the elbow and the knee."""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
from kit import *
from cloth import Shell, Paint, Cloth, STAMPS, _c, _oval, _blossom

ARM, LEG = 0.75, 0.33
ELBOW, WRIST, WAIST, HIP, KNEE, ANKLE, FLOOR = -1.565, -2.325, -2.2, -2.6, -3.422, -4.348, -4.6
# The middle of every body part, and how much further in than its middle the figure's limb is.
CENTER = {"UpperTorso": (0, -1.4), "LowerTorso": (0, -2.4), "UpperArm": (1.5, -1.231), "LowerArm": (1.5, -1.824), "Hand": (1.5, -2.45),
    "UpperLeg": (0.5, -3.021), "LowerLeg": (0.5, -3.801), "Foot": (0.5, -4.45)}
AXIS = {"UpperTorso": 0, "LowerTorso": 0, "UpperArm": ARM, "LowerArm": ARM, "Hand": ARM, "UpperLeg": LEG, "LowerLeg": LEG, "Foot": LEG}


class Piece:
    def __init__(self, name, covers=(), mirrored=()):
        """covers are the body parts that are not shown while it is worn. On mirrored ones the left side is the mirror image of
        the right one, and otherwise the same."""
        self.name, self.covers, self.mirrored, self.meshes = name, set(covers), set(mirrored), {}
        self.swing = {}  # [body part] = the height below which its cloth hangs freely

    def on(self, part="", side=""):
        if part == "UpperArm" and not side:  # a shoulder is never the same on both sides
            side = "Right"
            self.mirrored.add(part)
        key = side + part
        if key not in self.meshes:
            self.meshes[key] = Cloth(self.name + ("__" + key if key else ""))
            self.meshes[key].part = part
        return self.meshes[key]


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


class Tube(Shell):
    """A shell by rows (y, half width, half depth, x, z, how boxy)."""
    def __init__(self, rows, density=230):
        super().__init__(rows)
        self.density = density

    def rings(self, s, d):
        """Points at distances around and down, both arrays of the same shape."""
        turns = np.floor(s / self.around + 0.5)
        a = np.interp(s - turns * self.around, self.arc, self.angles) + turns * TAU
        row = [np.interp(d, self.long, self.fine[:, i]) for i in range(6)]
        c, n = np.cos(a), np.sin(a)
        r = ((np.abs(n) / row[1]) ** row[5] + (np.abs(c) / row[2]) ** row[5]) ** (-1 / row[5])
        middle = np.stack([row[3], row[0], row[4]], -1)
        return np.stack([row[3] - r * n, row[0], row[4] - r * c], -1), middle

    def paint(self, color, to=None, density=None):
        return Brush(self, color, to, density or self.density)


class Panel:
    """A flat piece of cloth that may bend: rows from top to bottom, each a list of points from the viewer's left to right."""
    def __init__(self, rows, density=230, wide=None):
        self.rows = [np.array(r, float) for r in rows]
        grid = np.stack([curve(r, 24) for r in self.rows])
        self.grid = np.stack([curve(grid[:, j], 40) for j in range(25)], 1) if len(rows) > 1 else grid
        self.around = wide or np.linalg.norm(np.diff(self.grid, axis=1), axis=2).sum(1).max()
        self.tall = np.linalg.norm(np.diff(self.grid, axis=0), axis=2).sum(0).max()
        self.long = np.linspace(0, self.tall, 41)
        self.fine = np.stack([-self.long] * 6, 1)
        self.density = density

    def depth(self, y):
        return np.clip(-np.asarray(y, float), 0, self.tall)

    def rings(self, s, d):
        at = [np.clip(d / self.tall, 0, 1) * 40, np.clip(s / self.around + 0.5, 0, 1) * 24]
        return np.stack([map_coordinates(self.grid[..., i], at, order=1) for i in range(3)], -1), None

    def paint(self, color, to=None, density=None):
        return Brush(self, color, to, density or self.density)


class Brush(Paint):
    def __init__(self, shell, color, to, density):
        self.shell = shell
        self.w, self.h = int(np.clip(shell.around * density, 48, 1000)), int(np.clip(shell.tall * density, 32, 1000))
        self.big = (self.w * 2, self.h * 2)
        rows = mix(color if isinstance(color, (list, tuple)) else [color, to or color], np.linspace(0, 1, self.big[1]))
        self.image = Image.fromarray(np.repeat(rows[:, None], self.big[0], 1).astype(np.uint8))
        self.pen = ImageDraw.Draw(self.image)
        self.relief, self.weave = np.zeros((self.h, self.w)), np.zeros((self.h, self.w))
        self.y = np.interp(np.linspace(0, shell.tall, self.h), shell.long, shell.fine[:, 0])[:, None]
        self.s = (np.linspace(-0.5, 0.5, self.w) * shell.around)[None]
        self.shine, self.flat, self.fade = 0.0, isinstance(shell, Panel), None
        self.tint = np.ones((self.h, self.w, 3))

    def noise(self, across, down, seed):
        """Soft hills with these sizes in studs, about -2 to 2."""
        rng = np.random.default_rng(seed)
        n = gaussian_filter(rng.normal(size=(self.h, self.w)), (down * self.h / self.shell.tall, across * self.w / self.shell.around), mode=("nearest", "nearest" if self.flat else "wrap"))
        return n / (n.std() + 1e-9)

    def within(self, top, bottom, soft=0.06):
        return smooth((top - self.y) / soft + 0.5) * smooth((self.y - bottom) / soft + 0.5)

    # -- folds. All of them are in the shape as well as in the picture.
    def stack(self, top, bottom, step=0.17, force=0.03, seed=0, wave=0.9, broken=0.55, slant=0.0):
        """Folds that lie around a limb where the cloth is pushed together."""
        bend = self.noise(0.30, 0.25, seed) * wave * 0.5 + self.noise(0.12, 0.30, seed + 1) * 0.12
        around = self.shell.around
        t = (self.y + slant * (self.s if self.flat else np.sin(self.s / around * 2 * math.pi) * around / (2 * math.pi))) / step + bend
        ridge = (1 - np.abs(np.mod(t, 1) * 2 - 1.0)) ** 0.85
        mask = np.clip(1 - broken + broken * self.noise(0.22, 0.12, seed + 2), 0, 1.3)
        self.relief += force * self.within(top, bottom, 0.16) * mask * (ridge - 0.45)
        return self

    def flow(self, count, force=0.05, top=None, bottom=None, seed=0, sway=0.35, sharp=1.3):
        """Long folds that run down and open towards the hem."""
        y0 = self.y.max() if top is None else top
        y1 = self.y.min() if bottom is None else bottom
        grow = smooth((y0 - self.y) / max(y0 - y1, 1e-6)) ** 0.8
        t = self.s / self.shell.around * count + self.noise(0.5, 0.5, seed) * sway * 0.5 + self.noise(0.35, 2.5, seed + 1) * 0.22
        self.relief += grow * force * (np.abs(np.sin(t * math.pi)) ** sharp - 0.5)
        return self

    def gathers(self, y, reach, count=26, force=0.022, seed=0):
        """Small folds that start at a seam and run out after reach studs, downwards when it is positive."""
        away = (y - self.y) / reach
        on = np.where(away >= 0, (1 - smooth(away * (0.75 + 0.35 * np.clip(self.noise(0.05, 9, seed + 5), -1, 1)))) * smooth(away * 9), 0)
        t = self.s / self.shell.around * count + self.noise(0.10, 0.5, seed) * 0.35
        self.relief += force * on * (np.abs(np.sin(t * math.pi)) ** 0.8 - 0.5)
        return self

    def soft(self, force=0.02, across=0.2, down=0.2, seed=0, where=None):
        """Loose wrinkles without a direction."""
        n = self.noise(across, down, seed)
        self.relief += force * ((1 - np.minimum(np.abs(n) / 1.2, 1)) ** 1.4 * 1.3 - 0.45) * (1 if where is None else where(self.y, self.s))
        return self

    def crease(self, points, width=0.10, force=0.025):
        """One fold along the points: raised, with a dip below it."""
        line = [tuple(p[:2]) for p in curve([(a, b, 0) for a, b in points], 20)]
        mask = np.zeros((self.h, self.w))
        n = len(line)
        up = self._mask(lambda p: [p.line(line[i:i + 2], width * (0.35 + 0.65 * math.sin(math.pi * (i + 0.5) / n)), "ffffff") for i in range(n - 1)])
        blur = width * 0.30 * self.w / self.shell.around
        mask = gaussian_filter(up, blur, mode="nearest")
        drop = int(max(1, width * 0.55 * self.h / self.shell.tall))
        self.relief += force * (mask - 0.7 * np.roll(mask, drop, 0))
        return self

    def pull(self, s, y, ends, width=0.10, force=0.03):
        """Folds that run from one spot, such as an armpit, to each of the ends."""
        for a, b in ends:
            self.crease([(s, y), ((s + a) / 2, (y + b) / 2 - 0.03), (a, b)], width, force)
        return self

    def bulge(self, s, y, wide, tall, force):
        self.relief += force * np.exp(-((self.s - s) / wide) ** 2 - ((self.y - y) / tall) ** 2)
        return self

    def bust(self, force=0.07, y=-1.20, s=0.20):
        for k in (-1, 1):
            self.bulge(k * s, y, 0.19, 0.17, force)
        return self

    # -- cloth
    def denim(self, seed=3, worn=0.18):
        rng = np.random.default_rng(seed)
        twill = np.sin((self.s * 1.0 + self.y) * 190) * 0.5 + rng.normal(size=(self.h, self.w)) * 0.5
        self.weave += 0.045 * twill + 0.05 * self.noise(0.02, 0.10, seed + 1) * 0.6
        self.fade = worn
        return self

    def cable(self, s, wide=0.14, step=0.20, force=0.03):
        """A twisted plait knitted into the cloth, from top to bottom."""
        for k in (0, 1):
            x = s + math.pi * 0 + np.sin(self.y / step * math.pi + k * math.pi) * wide * 0.27
            near = np.cos(self.y / step * math.pi + k * math.pi)
            self.relief += force * np.exp(-((self.s - x) / (wide * 0.24)) ** 2) * (1 + 0.35 * near)
        for k in (-1, 1):
            self.relief -= force * 0.8 * np.exp(-((self.s - s - k * wide * 0.72) / 0.018) ** 2)
        return self

    def tone(self, color, mask):
        """Blends a colour in where the mask, 0 to 1, says so."""
        self.image = Image.composite(Image.new("RGB", self.big, _c(color)), self.image, Image.fromarray((np.clip(mask * np.ones((self.h, self.w)), 0, 1) * 255).astype(np.uint8)).resize(self.big))
        self.pen = ImageDraw.Draw(self.image)
        return self

    def seam(self, points, stitch=None, smooth=False, off=0.028):
        self.groove(points, 0.022, 0.016, smooth)
        if stitch:
            a = np.array(points, float)
            d = a[-1] - a[0]
            side = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9) * off
            self.stitches([tuple(p) for p in a + side], stitch, 0.055, 0.011, smooth)
        return self

    def around(self, y, stitch=None):
        """A seam all the way around."""
        return self.seam([(-9, y), (9, y)], None) if not stitch else self.seam([(-self.shell.around / 2, y), (self.shell.around / 2, y)], stitch)

    def finish(self):
        base = np.asarray(self.image.resize((self.w, self.h), Image.Resampling.BOX), float)
        px = self.shell.around / self.w
        mode = "nearest" if self.flat else "wrap"
        wide = np.pad(self.relief, ((0, 0), (40, 40)), mode="edge" if self.flat else "wrap")
        fine = gaussian_filter(wide, 0.8, mode="nearest")
        gy, gx = np.gradient(fine, px * 0 + self.shell.tall / self.h, px)
        flat = 1 / np.sqrt(1 + gx ** 2 + gy ** 2)
        lit = (0.30 * gx + 0.58 * gy + 0.76) * flat / 0.76  # from above and a little from the side
        cave = np.clip((fine - gaussian_filter(fine, 0.055 / px, mode="nearest")) / 0.016, -1.4, 1.0)
        light = 1 + 0.62 * np.clip(lit - 1, -0.75, 0.40) + np.where(cave < 0, 0.15, 0.06) * cave
        light = light[:, 40:-40] + self.weave
        if self.fade:
            high = np.clip(cave[:, 40:-40], 0, 1) * self.fade
            base = base + (255 - base) * high[..., None] * 0.6
        dark = np.minimum(light, 1)[..., None]
        out = base * np.stack([dark[..., 0] ** 0.98, dark[..., 0] ** 1.12, dark[..., 0] ** 0.94], -1)
        out += (255 - out) * np.clip(light - 1, 0, 1)[..., None] * 0.55 + out * np.clip(light - 1, 0, 1)[..., None] * 0.45
        if self.shine:
            h = np.array([0.18, 0.42, 0.89])
            spec = np.clip((h[0] * gx + h[1] * gy + h[2]) * flat, 0, 1)[:, 40:-40] ** 26
            out += (255 - out) * (np.clip(spec - 0.02, 0, 1) * self.shine)[..., None]
        return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def wrap(piece, parts, shell, paint, cuts=(), side="", top=None, bottom=None, gap=None, rows=26, cols=48, lift=0.0, thick=0.03, lip=(True, True), lining=None,
        close=None, warp=None, span=None):
    """Puts cloth on body parts, cut at the heights in cuts. top and bottom are the edges, as heights or functions of the way
    around. gap(y) leaves the front open by that much to each side, and span keeps only a stretch of the way around. lip gives
    the edges a thickness, lining a colour inside, and close = (top, bottom) shuts an end with a rounded cap."""
    flat = isinstance(shell, Panel)
    soft = gaussian_filter(paint.relief, 1.0, mode=("nearest", "nearest" if flat else "wrap"))
    picture = paint.finish()
    parts = [parts] if isinstance(parts, str) else parts
    close = close or (False, False)
    low, high = float(shell.fine[:, 0].min()), float(shell.fine[:, 0].max())
    limits = [top if top is not None else high, *cuts, bottom if bottom is not None else low]
    whole = not flat and gap is None and span is None
    for index, part in enumerate(parts):
        mesh = piece.on(part, side)
        t = np.linspace(0, 1, cols + 1)
        if whole or flat:
            s0 = (t - 0.5) * shell.around
            sides = lambda y: np.broadcast_to(s0, y.shape)
        elif span:
            s0 = span[0] + (span[1] - span[0]) * t
            sides = lambda y: np.broadcast_to(s0, y.shape)
        else:
            sides = lambda y: gap(y) + t[None] * (shell.around - 2 * gap(y))
            s0 = gap(np.zeros(1) + (limits[index] if not callable(limits[index]) else high)) + t * shell.around
        count = max(4, round(rows / len(parts)))
        r = np.linspace(0, 1, count + 1)[:, None]
        ends = []
        for limit in (limits[index], limits[index + 1]):
            ends.append(np.array([limit(k) for k in np.mod(s0 + shell.around / 2, shell.around) - shell.around / 2]) if callable(limit) else np.full(cols + 1, float(limit)))
        y = ends[0][None] * (1 - r) + ends[1][None] * r
        d = shell.depth(y)
        s = sides(y)
        shrink = np.ones_like(y)
        extra = []
        # Round ends inside the neighbour keep a bent joint closed.
        reach = 0.6 * float(np.interp(shell.depth(limits[1]), shell.long, shell.fine[:, 1])) if cuts else 0
        if index > 0:
            k = np.array([1.0, 0.75, 0.45])[:, None]
            d, s = np.vstack([np.repeat(d[:1], 3, 0) - k * reach, d]), np.vstack([np.repeat(s[:1], 3, 0), s])
            shrink = np.vstack([np.repeat(np.sqrt(1 - (k * 0.9) ** 2) * 0.97, cols + 1, 1), shrink])
        if index < len(parts) - 1:
            k = np.array([0.45, 0.75, 1.0])[:, None]
            d, s = np.vstack([d, np.repeat(d[-1:], 3, 0) + k * reach]), np.vstack([s, np.repeat(s[-1:], 3, 0)])
            shrink = np.vstack([shrink, np.repeat(np.sqrt(1 - (k * 0.9) ** 2) * 0.97, cols + 1, 1)])
        v, middle = shell.rings(s, d)
        u = np.mod(s / shell.around + 0.5, 1) if gap or span else s / shell.around + 0.5
        push = map_coordinates(soft, [np.clip(d / shell.tall, 0, 1) * (paint.h - 1), np.clip(u, 0, 1) * (paint.w - 1)], order=1, mode="nearest") + lift
        if whole:
            push[:, -1] = push[:, 0]
        if flat:
            a, b = np.gradient(v, axis=0), np.gradient(v, axis=1)
            out = unit(np.cross(b, a))
            if getattr(shell, "face", None) is not None and np.sum(out * np.asarray(shell.face)) < 0:
                out = -out
        else:
            out = unit((v - middle) * [1, 0, 1])
            v = middle + (v - middle) * shrink[..., None]
        v = v + out * push[..., None]
        if warp:
            v = warp(v)
        n0, m0 = v.shape[:2]
        f = np.array([q for i in range(n0 - 1) for j in range(m0 - 1) for q in ((i * m0 + j, i * m0 + j + 1, (i + 1) * m0 + j + 1), (i * m0 + j, (i + 1) * m0 + j + 1, (i + 1) * m0 + j))])
        p = v.reshape(-1, 3)
        if np.sum(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) * out.reshape(-1, 3)[f[:, 0]]) < 0:
            f = f[:, ::-1]
        # The seam behind crosses the edge of the picture.
        uv = np.stack([u, np.clip(d / shell.tall, 0, 1)], -1)
        n = normals(p, f).reshape(v.shape)
        if whole:
            join = unit(n[:, 0] + n[:, -1])
            n[:, 0], n[:, -1] = join, join
        number = mesh.picture(picture)
        cell = f
        if gap or span:  # triangles over the picture's edge would show all of it
            jump = np.ptp(uv.reshape(-1, 2)[f][:, :, 0], axis=1) > 0.5
            wrapped = uv.reshape(-1, 2)[f[jump]].copy()
            mesh.add(p, f[~jump], uv.reshape(-1, 2), number, n.reshape(-1, 3))
            if jump.any():
                wrapped[..., 0] = np.where(wrapped[..., 0] < 0.5, 1.0, wrapped[..., 0])
                mesh.add(p[f[jump]].reshape(-1, 3), np.arange(jump.sum() * 3).reshape(-1, 3), wrapped.reshape(-1, 2), number, n.reshape(-1, 3)[f[jump]].reshape(-1, 3))
        else:
            mesh.add(p, f, uv.reshape(-1, 2), number, n.reshape(-1, 3))
        inner = v - out * thick
        if lining is not None:
            band = lining if isinstance(lining, int) and lining >= 0 else None
            if lining == "same":
                mesh.add(inner.reshape(-1, 3), f[:, ::-1], uv.reshape(-1, 2), number, -n.reshape(-1, 3))
            else:
                band = mesh.flat(lining) if band is None else band
                mesh.add(inner.reshape(-1, 3), f[:, ::-1], np.full((len(p), 2), 0.5), band, -n.reshape(-1, 3))
        edges = []
        if index == 0 and lip[0]:
            edges.append((v[0], out[0], v[1] - v[0], uv[0]))
        if index == len(parts) - 1 and lip[1]:
            edges.append((v[-1], out[-1], v[-2] - v[-1], uv[-1]))
        if (gap or span or flat) and (lip[0] or lip[1]):
            edges += [(v[:, 0], out[:, 0], v[:, 1] - v[:, 0], uv[:, 0]), (v[:, -1], out[:, -1], v[:, -2] - v[:, -1], uv[:, -1])]
        for edge, away, into, spot in edges:
            into = unit(into)
            rows3 = np.stack([edge, edge - away * thick] + ([edge - away * thick + into * 0.07] if lining is None and not flat else []))
            uv3 = np.repeat(np.clip(spot, 0.004, 0.996)[None], len(rows3), 0)
            _strip(mesh, rows3, uv3, number, -into)
        for end, shut in ((0, close[0] and index == 0), (-1, close[1] and index == len(parts) - 1)):
            if shut:
                heart = v[end, :-1].mean(0)
                ring = v[end, :-1]
                pts = np.vstack([ring, heart[None]])
                k = len(ring)
                faces = np.array([(j, (j + 1) % k, k) for j in range(k)])
                up = 1 if end == 0 else -1
                if np.cross(pts[1] - pts[0], heart - pts[0])[1] * up < 0:
                    faces = faces[:, ::-1]
                mesh.add(pts, faces, np.vstack([uv[end, :-1], uv[end, k // 2][None]]), number, np.tile([0, up, 0], (k + 1, 1)))
    return shell


def _strip(mesh, rows, uv, band, look):
    """A strip between rows of points that looks roughly the given way."""
    n0, m0 = rows.shape[:2]
    f = np.array([q for i in range(n0 - 1) for j in range(m0 - 1) for q in ((i * m0 + j, i * m0 + j + 1, (i + 1) * m0 + j + 1), (i * m0 + j, (i + 1) * m0 + j + 1, (i + 1) * m0 + j))])
    p = rows.reshape(-1, 3)
    if np.sum(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])[: 2 * (m0 - 1)] * np.repeat(look[:-1], 2, 0)) < 0:
        f = f[:, ::-1]
    mesh.add(p, f, uv.reshape(-1, 2), band)


def ringband(piece, part, shell, top, bottom, color, lift=0.02, side="", paint=None, cols=44, thick=0.035, shine=0.0, span=None, warp=None, rows=2):
    """A band around a shell, such as a belt or a cuff."""
    y0, y1 = (top, bottom)
    p = shell.paint(color, density=110)
    p.shine = shine
    if paint:
        paint(p)
    wrap(piece, part, shell, p, side=side, top=y0, bottom=y1, lift=lift, rows=rows, cols=cols, thick=thick, span=span, warp=warp)


def pocket(piece, part, shell, s, y, wide, tall, color, side="", lift=0.045, flap=0.0, stitch=None, paint=None, button=None, tilt=0.0):
    """A pocket that lies on a shell. (s, y) is the middle of its upper edge. flap is how much of it the lid covers."""
    mesh = piece.on(part, side)
    def pad(y0, tall, lift, seed, more=None):
        cells = []
        for r in np.linspace(0, 1, 7):
            cells.append([shell.spot(s + (u * wide) + tilt * r, y0 - r * tall, 0).on((0, 0, 0)) for u in np.linspace(-0.5, 0.5, 9)])
        flat = Panel([[c.at for c in row] for row in cells], density=150, wide=wide)
        flat.face = -np.mean([c.r[:, 2] for row in cells for c in row], 0)
        p = flat.paint(color)
        p.soft(0.010, 0.10, 0.08, seed)
        a, b = wide / 2 - 0.03, flat.tall - 0.03
        if stitch:
            p.stitches([(-a, -0.02), (-a, -b)], stitch, 0.05, 0.010).stitches([(a, -0.02), (a, -b)], stitch, 0.05, 0.010).stitches([(-a, -b), (a, -b)], stitch, 0.05, 0.010)
        edge = np.minimum(np.minimum((p.s + flat.around / 2), flat.around / 2 - p.s), np.minimum(-p.y, p.y + flat.tall))
        p.relief += lift * (smooth(edge / 0.045) - 0.0)
        if more:
            more(p)
        q = Piece("x")
        wrap(q, "a", flat, p, rows=6, cols=9, lift=0.004, lip=(False, False))
        m = q.on("a")
        base = mesh.count
        number = mesh.picture(m.pictures[0])
        for v, n, f, (uv, _) in zip(m.v, m.n, m.f, m.uv):
            mesh.add(v, f, uv, number, n)
    pad(y, tall, lift, int(abs(s * 100)) + 1, paint)
    if flap:
        pad(y + 0.02, tall * flap, lift + 0.03, int(abs(s * 100)) + 2)
    if button:
        mesh.button(shell.spot(s, y - tall * max(flap, 0.2) + 0.05, lift + 0.035), 0.06, mesh.strip([button, button]), 0.02)


def frill(piece, part, path, outs, deep, color, folds=24, wave=0.045, side="", down=(0, -1, 0), flare=0.4, trim=None, rows=3, closed=True, shine=0.0, lace=False, back=None):
    """A strip of gathered cloth that hangs from a path. outs are the ways it looks along the path."""
    mesh = piece.on(part, side)
    n = folds * 6
    at = np.linspace(0, len(path) - 1, n + 1)
    path, outs = np.asarray(path, float), unit(np.asarray(outs, float))
    c = np.stack([np.interp(at, np.arange(len(path)), path[:, i]) for i in range(3)], 1)
    o = unit(np.stack([np.interp(at, np.arange(len(path)), outs[:, i]) for i in range(3)], 1))
    drop = np.broadcast_to(np.asarray(down, float), c.shape)
    phase = np.linspace(0, folds * TAU, n + 1)
    side_way = unit(np.cross(o, drop))
    long = np.linalg.norm(np.diff(c, axis=0), axis=1).sum()
    grid = []
    for r in np.linspace(0, 1, rows + 1):
        push = (0.35 + 0.65 * r) * wave * np.sin(phase) + r * deep * flare
        sway = wave * 0.55 * r * np.sin(phase * 2)
        fall = r * deep * (1 + (0.10 * np.cos(phase) if lace else 0))
        grid.append(c + o * push[:, None] + side_way * sway[:, None] + drop * fall[:, None])
    v = np.stack(grid)
    wide, tall = 256, 64
    x, y = np.meshgrid(np.linspace(0, 1, wide), np.linspace(0, 1, tall))
    top = mix(color if isinstance(color, list) else [color, color], np.linspace(0, 1, tall))
    shade = 0.90 + 0.14 * np.sin(x * TAU * 4 + 0.6) * (0.4 + 0.6 * y) - 0.16 * np.exp(-y * 9)
    art = top[:, None] * shade[..., None]
    if trim is not None:
        art[y > 0.84] = rgb(trim)
    if lace:
        holes = ((np.mod(x * 32, 1) - 0.5) ** 2 + ((np.mod(y * 5, 1) - 0.5) * 0.8) ** 2 < 0.05) & (y > 0.35) & (y < 0.92)
        art[holes] *= 0.80
    number = mesh.picture(Image.fromarray(np.clip(art, 0, 255).astype(np.uint8)))
    u = np.abs(np.mod(at / (len(path) - 1) * folds / 4, 2) - 1)
    uv = np.stack([np.repeat(u[None], rows + 1, 0), np.repeat(np.linspace(0, 1, rows + 1)[:, None], n + 1, 1)], -1)
    m0 = n + 1
    f = np.array([q for i in range(rows) for j in range(n) for q in ((i * m0 + j, i * m0 + j + 1, (i + 1) * m0 + j + 1), (i * m0 + j, (i + 1) * m0 + j + 1, (i + 1) * m0 + j))])
    p = v.reshape(-1, 3)
    if np.sum(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) * np.tile(o, (rows + 1, 1))[f[:, 0]]) < 0:
        f = f[:, ::-1]
    nn = normals(p, f)
    mesh.add(p, f, uv.reshape(-1, 2), number, nn)
    mesh.add(p - np.tile(o, (rows + 1, 1)) * 0.012, f[:, ::-1], uv.reshape(-1, 2), number, -nn)


def ringpath(shell, y, count=60, lift=0.0, span=None):
    """Points and directions around a shell at a height (or a function of the way around)."""
    s = np.linspace(*(span or (-shell.around / 2 + 1e-4, shell.around / 2 - 1e-4)), count)
    spots = [shell.spot(k, y(k) if callable(y) else y, lift) for k in s]
    return np.array([p.at for p in spots]), np.array([-p.r[:, 2] for p in spots])


def chain(mesh, points, size, band, thick=0.012, count=None):
    """Links along points."""
    long = np.linalg.norm(np.diff(curve(points, 60), axis=0), axis=1).sum()
    count = count or max(2, int(long / (size * 0.72)))
    c = curve(points, count)
    for i in range(count):
        way = unit(c[i + 1] - c[i])
        side = unit(np.cross(way, [0.3, 0.2, 1] if i % 2 else [1, 0.2, 0.3]))
        a = np.arange(6) / 6 * TAU
        middle = (c[i] + c[i + 1]) / 2
        ring = middle + way * (np.cos(a) * size * 0.52)[:, None] + side * (np.sin(a) * size * 0.32)[:, None]
        other = np.cross(way, side)
        v, f = [], []
        out = unit(ring - middle)
        for k in range(6):
            v += [ring[k] + out[k] * thick, ring[k] + other * thick, ring[k] - out[k] * thick, ring[k] - other * thick]
        for k in range(6):
            for j in range(4):
                p, q = k * 4 + j, k * 4 + (j + 1) % 4
                r, t = ((k + 1) % 6) * 4 + j, ((k + 1) % 6) * 4 + (j + 1) % 4
                f += [(p, q, t), (p, t, r)]
        v, f = np.array(v), np.array(f)
        core = np.repeat(ring, 4, 0)
        look = unit(v - core)
        if np.sum(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * look[f[:, 0]]) < 0:
            f = f[:, ::-1]
        mesh.add(v, f, np.column_stack([np.linspace(0.2, 0.8, len(v)), np.full(len(v), 0.5)]), band, look)


def buckle(mesh, spot, wide, tall, band, deep=0.03, bar=0.022, prong=True):
    """A metal frame."""
    a, b = wide / 2 - bar / 2, tall / 2 - bar / 2
    for x, y, w, h in ((0, b, wide, bar), (0, -b, wide, bar), (a, 0, bar, tall), (-a, 0, bar, tall)):
        mesh.slab(spot.on((x, y, 0)), w, h, deep, band, 0.3)
    if prong:
        mesh.slab(spot.on((a * 0.3, 0, -deep * 0.4)), wide * 0.7, bar * 0.9, deep * 0.8, band, 0.3)


def zipper(piece, part, shell, points, side="", metal="c9ccd6", tape=None, wide=0.045, pull=True, lift=0.012):
    """Along points (s, y) on a shell."""
    mesh = piece.on(part, side)
    line = curve([(a, b, 0) for a, b in points], 26)
    if tape:
        mesh.strap(shell, points, wide * 2.4, mesh.flat(tape), lift, 0.008, 18)
    band = np.zeros((16, 256, 3)) + rgb(metal) * 0.55
    x = np.arange(256)
    for k in (0, 1):
        band[k * 8:k * 8 + 8][:, (x + k * 4) % 8 < 5] = rgb(metal)
    number = mesh.picture(Image.fromarray(band.astype(np.uint8)))
    spots = [shell.spot(p[0], p[1], lift + 0.008) for p in line]
    mesh.sheet([q.at for q in spots], [-q.r[:, 2] for q in spots], wide, number, 0.014)
    if pull:
        spot = spots[0]
        steel = mesh.strip([metal, "f4f5fa"])
        mesh.slab(spot.on((0, -0.03, -0.012)), wide * 1.3, 0.07, 0.03, steel, 0.3)
        mesh.slab(spot.on((0, -0.10, -0.028)), wide * 0.7, 0.10, 0.014, steel, 0.3)


def cords(piece, part, shell, color, tip, x=0.12, top=-0.98, long=0.36, r=0.018, eyelet="d8dae2", lift=0.03):
    """The two strings of a hood."""
    mesh = piece.on(part)
    string, end, metal = mesh.strip([color, color]), mesh.strip([tip, tip]), mesh.strip([eyelet, "ffffff"])
    for k in (-1, 1):
        mesh.button(shell.spot(k * x, top, lift * 0.3), 0.07, metal, 0.02)
        pts = [shell.point(k * x, top, lift), shell.point(k * (x + 0.02), top - long * 0.35, lift + 0.03), shell.point(k * (x + 0.05), top - long, lift + 0.012)]
        mesh.cord(pts, r, string, 9, 6)
        mesh.tube([pts[-1], pts[-1] + np.array([0.004 * k, -0.075, -0.004])], r * 1.45, end, n=2, ring=6)


# What clothes are cut from ---------------------------------------------------------------------------------------
def top_shell(kind="loose", bottom=None, more=0.0, density=230):
    """Around the chest. From tight to loose: skin, fitted, straight, loose, wide."""
    cut = {
        "skin": [(-0.72, 0.175, 0.17, 0, 0.03, 2.1), (-0.775, 0.32, 0.20, 0, 0.03, 2.1), (-0.82, 0.52, 0.225, 0, 0.02, 2.2), (-0.92, 0.635, 0.255, 0, 0.01, 2.4), (-1.2, 0.575, 0.285, 0, 0, 2.4), (-1.45, 0.49, 0.265, 0, 0, 2.3), (-1.72, 0.44, 0.25, 0, 0, 2.2), (-1.95, 0.49, 0.27, 0, 0, 2.2), (-2.2, 0.60, 0.31, 0, 0, 2.3), (-2.5, 0.645, 0.335, 0, 0, 2.3)],
        "fitted": [(-0.72, 0.21, 0.20, 0, 0.03, 2.1), (-0.775, 0.36, 0.225, 0, 0.03, 2.1), (-0.82, 0.56, 0.25, 0, 0.02, 2.2), (-0.92, 0.665, 0.285, 0, 0.01, 2.4), (-1.2, 0.61, 0.315, 0, 0, 2.4), (-1.45, 0.53, 0.30, 0, 0, 2.4), (-1.72, 0.485, 0.285, 0, 0, 2.3), (-1.95, 0.53, 0.305, 0, 0, 2.3), (-2.2, 0.635, 0.345, 0, 0, 2.3), (-2.5, 0.685, 0.37, 0, 0, 2.3)],
        "straight": [(-0.72, 0.22, 0.21, 0, 0.03, 2.1), (-0.775, 0.40, 0.25, 0, 0.03, 2.1), (-0.82, 0.62, 0.28, 0, 0.02, 2.3), (-0.92, 0.72, 0.32, 0, 0.01, 2.6), (-1.2, 0.68, 0.355, 0, 0, 2.6), (-1.5, 0.63, 0.35, 0, 0, 2.6), (-1.75, 0.61, 0.345, 0, 0, 2.6), (-2.0, 0.63, 0.355, 0, 0, 2.6), (-2.25, 0.67, 0.375, 0, 0, 2.6), (-2.55, 0.70, 0.395, 0, 0, 2.6)],
        "loose": [(-0.72, 0.23, 0.22, 0, 0.03, 2.1), (-0.775, 0.42, 0.27, 0, 0.03, 2.2), (-0.82, 0.64, 0.30, 0, 0.02, 2.4), (-0.93, 0.74, 0.36, 0, 0.01, 2.7), (-1.2, 0.74, 0.41, 0, 0, 2.8), (-1.5, 0.735, 0.43, 0, 0, 2.8), (-1.8, 0.73, 0.435, 0, 0, 2.8), (-2.05, 0.73, 0.435, 0, 0, 2.8), (-2.25, 0.725, 0.43, 0, 0, 2.8), (-2.55, 0.72, 0.43, 0, 0, 2.8)],
        "wide": [(-0.72, 0.23, 0.22, 0, 0.03, 2.1), (-0.775, 0.43, 0.28, 0, 0.03, 2.2), (-0.82, 0.66, 0.31, 0, 0.02, 2.4), (-0.93, 0.77, 0.38, 0, 0.01, 2.6), (-1.2, 0.80, 0.45, 0, 0, 2.6), (-1.5, 0.83, 0.49, 0, 0, 2.6), (-1.8, 0.85, 0.52, 0, 0, 2.6), (-2.05, 0.86, 0.53, 0, 0, 2.6), (-2.3, 0.86, 0.54, 0, 0, 2.6), (-2.6, 0.86, 0.54, 0, 0, 2.6)],
    }[kind]
    rows = np.array(cut, float)
    grow = np.clip((-0.80 - rows[:, 0]) / 0.15, 0, 1)
    rows[:, 1] += more * grow
    rows[:, 2] += more * grow
    if bottom is not None:
        end = [np.interp(-bottom, -rows[:, 0], rows[:, i]) for i in range(6)]
        rows = np.vstack([rows[rows[:, 0] > bottom + 0.03], [end]])
        rows[-1, 0] = bottom
    return Tube(rows, density)


def sleeve_shell(upper=0.20, elbow=0.19, lower=0.20, cuff=0.125, end=-2.28, puff=0.0, top=-0.79, density=230, boxy=2.3):
    """Along the right arm. puff blouses it over the cuff."""
    rows = [(top, 0.03, 0.05, ARM - 0.19, 0.01, 2.0), (top - 0.014, 0.10, 0.12, ARM - 0.16, 0.01, 2.0), (top - 0.055, upper * 0.86, upper * 0.93, ARM - 0.09, 0.005, 2.1), (top - 0.16, upper, upper * 1.06, ARM - 0.02, 0, boxy), (-1.25, upper * 0.98, upper * 1.03, ARM, 0, boxy), (ELBOW, elbow, elbow * 1.03, ARM, 0, boxy)]
    if end < ELBOW - 0.1:
        rows += [(-1.85, lower, lower * 1.03, ARM, 0, boxy), (end + 0.20, lower * 0.97 + puff, lower * 1.0 + puff, ARM, 0, boxy), (end + 0.11, max(cuff + 0.02, lower * 0.8 + puff * 0.7), max(cuff + 0.02, lower * 0.82 + puff * 0.7), ARM, 0, boxy), (end + 0.085, cuff + 0.004, cuff + 0.008, ARM, 0, 2.2), (end, cuff, cuff + 0.004, ARM, 0, 2.2)]
    else:
        rows = [r for r in rows if r[0] > end + 0.05] + [(end, elbow, elbow * 1.03, ARM, 0, boxy)]
    return Tube(rows, density)


def leg_shell(thigh=0.325, knee=0.25, calf=0.25, hem=0.24, end=-4.38, top=-2.36, puff=0.0, density=200, boxy=2.4, inner=0.0):
    """Along the right leg. inner moves it away from the other leg."""
    x = LEG + inner
    rows = [(top, thigh * 0.72, thigh * 0.8, x - 0.02, 0, 2.2), (top - 0.10, thigh * 0.98, thigh, x, 0, boxy), (-2.75, thigh, thigh * 1.03, x, 0, boxy), (-3.05, thigh * 0.55 + knee * 0.45, thigh * 0.55 + knee * 0.47, x, 0, boxy), (KNEE, knee, knee * 1.03, x, 0, boxy)]
    if end < KNEE - 0.15:
        rows += [(-3.80, calf, calf * 1.03, x, 0.015, boxy), (end + 0.22, calf * 0.35 + hem * 0.65 + puff, calf * 0.35 + hem * 0.67 + puff, x, 0.01, boxy), (end + 0.09, hem + puff * 0.5, hem + puff * 0.5, x, 0.01, boxy), (end, hem, hem * 1.02, x, 0.01, boxy)]
    else:
        rows = [r for r in rows if r[0] > end + 0.04] + [(end, np.interp(-end, [2.75, 3.05, 3.422], [thigh, thigh * 0.55 + knee * 0.45, knee]),) * 1 + (np.interp(-end, [2.75, 3.05, 3.422], [thigh * 1.03, thigh * 0.55 + knee * 0.47, knee * 1.03]), x, 0, boxy)]
    return Tube(rows, density)


def hip_shell(top=-1.98, more=0.0, low=-2.72, density=200):
    """Around the hips, down to the crotch. It belongs to the lower torso."""
    return Tube([(top, 0.505 + more * 0.6, 0.285 + more * 0.6, 0, 0, 2.4), (-2.12, 0.565 + more, 0.32 + more, 0, 0, 2.4), (-2.3, 0.64 + more, 0.35 + more, 0, 0, 2.5), (-2.48, 0.665 + more, 0.365 + more, 0, 0, 2.6), (low + 0.10, 0.655 + more, 0.35 + more, 0, 0, 2.6), (low, 0.58 + more, 0.27 + more * 0.8, 0, 0, 2.4)], density)


def skirt_shell(top=-1.95, long=0.85, flare=0.35, wide=0.0, density=200):
    """From the waist over the hips and then outwards."""
    low = top - long
    return Tube([(top, 0.515 + wide, 0.305 + wide, 0, 0, 2.3), (top - 0.10, 0.555 + wide, 0.33 + wide, 0, 0, 2.3), (top - long * 0.42, 0.66 + wide + flare * 0.42, 0.42 + wide + flare * 0.40, 0, 0, 2.3), (low, 0.70 + wide + flare, 0.48 + wide + flare * 0.92, 0, 0, 2.2)], density)


def sock_shell(top, more=0.0, end=-4.42, density=190):
    """Close to the leg, up to any height."""
    skin = [(-2.55, 0.285), (-2.75, 0.268), (-3.05, 0.225), (-3.42, 0.177), (-3.60, 0.172), (-3.80, 0.182), (-4.05, 0.140), (-4.30, 0.106), (-4.45, 0.105)]
    y, r = -np.array([k[0] for k in skin]), np.array([k[1] for k in skin])
    rows = [(h, float(np.interp(-h, y, r)) + 0.018 + more, float(np.interp(-h, y, r)) * 1.05 + 0.018 + more, LEG, float(np.interp(-h, [3.4, 3.8, 4.2], [0, 0.025, 0.01])), 2.1) for h in [top] + [k for k, _ in skin if end + 0.05 < k < top - 0.05] + [end]]
    return Tube(rows, density)
