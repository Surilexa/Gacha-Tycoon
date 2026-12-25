"""Turns the blocky designs in the shelves (Tailor.luau and Shelf*.luau) into meshes. Cloth gets round edges and folds that are in its
shape. Every detail is a shape with its own flat colours and light edges, so it stays sharp from any distance."""
import json, math, os, subprocess, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "outfits"))
import rig
from kit import normals, unit
from wear import Brush, smooth

DENSE = 150  # pixels for each stud of cloth
CELL = 12  # pixels for each flat colour
WIDE = 1024
SIZES = dict(UpperTorso=(2, 1.6, 1), LowerTorso=(2, 0.4, 1), UpperArm=(1, 1.17, 1), LowerArm=(1, 1.05, 1), Hand=(1, 0.3, 1), UpperLeg=(1, 1.2, 1), LowerLeg=(1, 1.2, 1), Foot=(1, 0.3, 1), Head=(1.2, 1.2, 1.2))


class Mesh:
    """The shapes on one body part. Colours are numbers in the palette of the whole piece, and cloth has pictures of its own."""

    def __init__(self, palette, pictures):
        self.palette, self.pictures = palette, pictures
        self.v, self.n, self.f, self.uv, self.count = [], [], [], [], 0
        self.chain, self.worn = [], False

    def add(self, v, n, f, uv, chain=-1):
        self.v.append(v); self.n.append(n); self.f.append(np.asarray(f) + self.count); self.uv.append(uv)
        self.chain.append(np.full(len(v), chain))
        self.count += len(v)

    def flat(self, color, count):
        """Corners that all have this colour."""
        key = tuple(int(round(np.clip(c, 0, 1) * 255)) for c in color)
        index = self.palette.setdefault(key, len(self.palette))
        return np.tile([-1.0, index], (count, 1))


def shades(color):
    c = np.asarray(color, float)
    return c, c + (1 - c) * 0.20 + 0.015, c * 0.84


# Boxes with a small bevel. The corners of every side come first, and then the same ones again for the bevel, in a lighter colour.
_axes = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]
_side, _edge, _tip = [], [], []
_where = {}
for _k, (_a, _s) in enumerate(_axes):
    _b, _c = [x for x in range(3) if x != _a]
    for _sb in (-1, 1):
        for _sc in (-1, 1):
            _sign = [0, 0, 0]
            _sign[_a], _sign[_b], _sign[_c] = _s, _sb, _sc
            _where[(_k, tuple(_sign))] = len(_where)
_corner = np.zeros((24, 3)); _face = np.zeros(24, int)
for (_k, _sign), _i in _where.items():
    _corner[_i], _face[_i] = _sign, _k
_normal = np.zeros((24, 3))
for _i in range(24):
    _normal[_i][_axes[_face[_i]][0]] = _axes[_face[_i]][1]


def _turned(tri):
    p = _corner[tri] * (1 + 0.0) + _normal[tri] * 0.2
    n = np.cross(p[1] - p[0], p[2] - p[0])
    return tri if n @ (_corner[tri].sum(0) + _normal[tri].sum(0)) > 0 else [tri[0], tri[2], tri[1]]


for _k in range(6):
    q = [i for i in range(24) if _face[i] == _k]
    _side.append([_turned([q[0], q[1], q[3]]), _turned([q[0], q[3], q[2]])])
for _i in range(6):
    for _j in range(_i + 1, 6):
        if _axes[_i][0] != _axes[_j][0]:
            pairs = [(a, b) for a in range(24) for b in range(24) if _face[a] == _i and _face[b] == _j and (_corner[a] == _corner[b]).all()]
            (a, b), (c, d) = pairs
            _edge.append((_i, _j, [_turned([a, b, d]), _turned([a, d, c])]))
for sign in np.unique(_corner, axis=0):
    three = [i for i in range(24) if (_corner[i] == sign).all()]
    _tip.append((_face[three], _turned(three)))


def spot(at):
    return np.array(at[3:12], float).reshape(3, 3), np.array(at[:3], float)


def box(mesh, piece, inside, chain):
    half, (r, p) = np.array(piece["size"]) / 2, spot(piece["at"])
    base, high, low = shades(piece["color"])
    if piece.get("shine"):
        high, low = np.minimum(base * 0.4 + 0.66, 1), base * 0.72
    small = half.max() < 0.05 or half.min() < 0.008
    bevel = 0.0 if small else min(half.min() * 0.62, 0.030 + max(0, half.min() - 0.05) * 0.35, 0.075)
    at = _corner * half - (_corner - _normal) * bevel
    v, n = at @ r.T + p, _normal @ r.T
    under = inside(v)  # corners that something else hides
    faces = [np.array(t) for k, t in enumerate(_side) if not under[_face == k].all()]
    if not faces:
        return
    uv = mesh.flat(base, 24)
    uv[n[:, 1] < -0.6] = mesh.flat(low, 1)
    mesh.add(v, n, np.concatenate(faces), uv, chain)
    if bevel:
        faces = [np.array(t) for _, _, t in _edge if not under[np.array(t)].all()] + [np.array([t]) for _, t in _tip if not under[t].all()]
        if faces:
            faces = np.concatenate(faces)
            up = n[faces][:, :, 1].mean(1)
            for part, color in ((up > 0.2, high), ((up <= 0.2) & (up > -0.2), base + (high - base) * 0.55), (up <= -0.2, low)):
                if part.any():
                    used, index = np.unique(faces[part], return_inverse=True)
                    mesh.add(v[used], n[used], index.reshape(-1, 3), mesh.flat(color, len(used)), chain)


def wedge(mesh, piece, inside, chain):
    """A Roblox wedge: its slope runs from the bottom in front to the top behind."""
    x, y, z = np.array(piece["size"]) / 2
    r, p = spot(piece["at"])
    c = np.array([(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (x, y, z), (-x, y, z)])
    base, high, low = shades(piece["color"])
    for quad in ([0, 1, 2, 3], [3, 2, 4, 5], [0, 5, 4, 1], [0, 3, 5], [1, 4, 2]):
        q = c[quad]
        n = unit(np.cross(q[1] - q[0], q[2] - q[0]))
        middle = q.mean(0)
        if n @ (middle - c.mean(0)) < 0:
            q, n = q[::-1], -n
        if inside((middle @ r.T + p)[None])[0]:
            continue
        f = [[0, 1, 2]] + ([[0, 2, 3]] if len(q) == 4 else [])
        mesh.add(q @ r.T + p, np.tile(r @ n, (len(q), 1)), f, mesh.flat(base, len(q)), chain)


def ball(mesh, piece, inside, chain):
    half, (r, p) = np.array(piece["size"]) / 2, spot(piece["at"])
    rows, cols = (5, 8) if half.max() < 0.07 else (8, 14) if half.max() < 0.3 else (12, 20)
    a, b = np.meshgrid(np.linspace(-math.pi / 2, math.pi / 2, rows + 1), np.linspace(0, 2 * math.pi, cols + 1), indexing="ij")
    n = np.stack([np.cos(a) * np.sin(b), np.sin(a), np.cos(a) * np.cos(b)], -1).reshape(-1, 3)
    f = grid(rows, cols)
    base, high, low = shades(piece["color"])
    mesh.add((n * half) @ r.T + p, unit(n / half) @ r.T, f, mesh.flat(base, len(n)), chain)


def grid(rows, cols):
    i, j = np.meshgrid(np.arange(rows), np.arange(cols), indexing="ij")
    a = (i * (cols + 1) + j).reshape(-1)
    return np.concatenate([np.column_stack([a, a + 1, a + cols + 2]), np.column_stack([a, a + cols + 2, a + cols + 1])])


def cylinder(mesh, piece, inside, chain):
    x, y, z = np.array(piece["size"]) / 2
    r, p = spot(piece["at"])
    count = 10 if y < 0.06 else 12 if y < 0.11 else 16 if y < 0.3 else 28
    a = np.linspace(0, 2 * math.pi, count + 1)
    ring = np.stack([np.zeros(count + 1), np.cos(a), np.sin(a)], -1)
    bevel = 0 if y < 0.03 else min(x * 0.6, y * 0.25, 0.03)
    base, high, low = shades(piece["color"])
    if piece.get("shine"):
        high = np.minimum(base * 0.4 + 0.66, 1)
    def band(x0, r0, x1, r1, n0, n1, color):
        v = np.concatenate([ring * [1, y * r0, z * r0] + [x0, 0, 0], ring * [1, y * r1, z * r1] + [x1, 0, 0]])
        n = np.concatenate([unit(ring + [n0, 0, 0]), unit(ring + [n1, 0, 0])])
        f = grid(1, count)
        t = v[f]
        if np.sum(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * n[f[:, 0]]) < 0:
            f = f[:, ::-1]
        mesh.add(v @ r.T + p, n @ r.T, f, mesh.flat(color, len(v)), chain)
    k = 1 - bevel / max(y, 1e-6)
    band(-x + bevel, 1, x - bevel, 1, 0, 0, base)
    for side in (-1, 1):
        if inside((np.array([side * x, 0, 0]) @ r.T + p)[None])[0]:
            continue
        if x < 0.06 and y < 0.3 and mesh.worn and r[:, 0] * [1, 0, 1] @ p * side < -0.6 * np.hypot(p[0], p[2]):  # it lies on something
            continue
        if bevel:
            band(side * (x - bevel), 1, side * x, k, 0, side * 6, high)
        v = np.concatenate([[[side * x, 0, 0]], ring * [1, y * k, z * k] + [side * x, 0, 0]])
        f = np.column_stack([np.zeros(count, int), np.arange(1, count + 1), np.arange(2, count + 2)])
        if side < 0:
            f = f[:, ::-1]
        mesh.add(v @ r.T + p, np.tile(r @ np.array([side, 0, 0.0]), (len(v), 1)), f, mesh.flat(base, len(v)), chain)


class Sheet:
    """What Brush needs to know about a cloth: how far it is around and how tall."""

    def __init__(self, around, top, bottom):
        self.around, self.tall = around, top - bottom
        self.long, self.fine = np.array([0, top - bottom]), np.array([[top, 0], [bottom, 0]])


def outline(hx, hz, corner, step):
    """A box with round corners seen from above, once around from the middle of the back. Returns places, normals and the way so far."""
    corner = min(corner, hx * 0.98, hz * 0.98)
    pts = []
    def edge(a, b):
        n = max(1, int(round(np.linalg.norm(np.subtract(b, a)) / step)))
        pts.extend([np.array(a) + (np.array(b) - np.array(a)) * i / n for i in range(n)])
    x, z = hx - corner, hz - corner
    def turn(cx, cz, start):
        n = 4
        pts.extend([np.array([cx + math.sin(math.radians(start + 90 * i / n)) * corner, cz - math.cos(math.radians(start + 90 * i / n)) * corner]) for i in range(n)])
    edge((0, hz), (-x, hz)); turn(-x, z, 180); edge((-hx, z), (-hx, -z)); turn(-x, -z, 270)
    edge((-x, -hz), (x, -hz)); turn(x, -z, 0); edge((hx, -z), (hx, z)); turn(x, z, 90); edge((x, hz), (0, hz))
    pts.append(np.array([0.0, hz]))
    pts = np.array(pts)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    ahead = np.vstack([pts[1:], pts[1:2]]) - np.vstack([pts[-2:-1], pts[:-1]])
    n = unit(np.column_stack([ahead[:, 1], -ahead[:, 0]]))
    if np.sum(n * pts) < 0:
        n = -n
    return pts, n, long


def creases(brush, top, bottom, step, force, seed):
    """Single folds of different lengths that lean both ways, about one for each step of height on every side."""
    luck = np.random.default_rng(int(seed * 17) + 5)
    around = brush.shell.around
    count = max(3, int(round((top - bottom) / step * around / 1.5)))
    for k in range(count):
        y0 = bottom + (top - bottom) * (k + 0.5 + luck.uniform(-0.3, 0.3)) / count
        s0 = (k * 0.382 + luck.uniform(-0.07, 0.07)) % 1 * around - around / 2
        long, wide = luck.uniform(0.55, 1.15), luck.uniform(0.045, 0.08) * min(1.3, max(0.7, step / 0.16))
        lean, bend = luck.uniform(0.10, 0.42) * (1 if k % 2 else -1), luck.uniform(-0.25, 0.25)
        s = np.mod(brush.s - s0 + around / 2, around) - around / 2
        d = brush.y - y0 - lean * s - bend * s * s
        ends = np.exp(-np.abs(s / (long / 2)) ** 3)
        w = wide * (0.6 + 0.4 * ends)
        brush.relief = brush.relief + force * luck.uniform(0.55, 1.05) * ends * (np.exp(-(d / w) ** 2) - 0.75 * np.exp(-((d + 1.5 * w) / (0.85 * w)) ** 2))


def cloth(mesh, piece, others, hidden):
    x, tall, z = piece["size"]
    bottom, top = piece["at"][1] - tall / 2, piece["at"][1] + tall / 2
    lift, low, belly = piece["lift"], piece.get("low"), piece.get("belly") or 0
    low = lift if low is None else low
    corner = piece.get("round") or 0.17
    ribs = piece.get("ribs")
    waves, deep = piece.get("waves"), piece.get("deep") or 0.05
    hung = waves is not None
    step = 0.05 if ribs else 0.17
    if waves:
        step = min(step, (x + z) * 2 / waves / (6 if not piece.get("pleats") else 8))
    p2, n2, long = outline(x / 2, z / 2, corner, step)
    around = long[-1]
    sheet = Sheet(around, top, bottom)
    color = np.array(piece["color"]) * 255
    below = piece.get("below")
    brush = Brush(sheet, color, list(np.array(below) * 255) if below else None, DENSE * (1.5 if piece.get("pattern") else 1))
    seed = int(abs(bottom * 97 + top * 31 + lift * 1000)) + 3
    if tall > 0.22 and not ribs:
        brush.soft(0.013, 0.22, 0.20, seed)
    for b, t, step, force, s, way in piece.get("folds") or []:
        if way == "around":
            creases(brush, t, b, step, force, s)
        elif way == "down":
            brush.flow(step, force, t, b, s)
        elif way == "gather":
            brush.gathers(t, b, step, force, s)
        elif way == "soft":
            brush.soft(force, step, step, s)
    if ribs:
        count = int(round(ribs * around / 2 / 4)) * 4
        brush.relief += 0.012 * np.cos(brush.s / around * count * 2 * math.pi)
    pattern = piece.get("pattern")
    if pattern:
        PATTERNS[pattern[0]](brush, *pattern[1:])
    def wave(s, t):
        """How far free cloth swings out: s is the way around and t goes from 0 at the top to 1 at the hem."""
        if not waves:
            return 0
        a = s / around * waves
        if piece.get("pleats"):
            u = np.mod(a, 1)
            shape = np.where(u < 0.82, u / 0.82, (1 - u) / 0.18) - 0.5
        else:
            shape = np.sin(2 * math.pi * a) * 0.5 + 0.12 * np.sin(2 * math.pi * a * 0.5 + 1)
        return shape * deep * 2 * ((piece.get("start") or 0) + (1 - (piece.get("start") or 0)) * t)
    if waves:
        brush.relief = brush.relief + wave(np.asarray(brush.s, float) + around / 2, (top - brush.y) / tall if np.mean(brush.y) <= top else brush.y / tall) * 0.6
    brush.grain(0.018)
    # Soft shadows where something lies on it, and the cloth is flat below it.
    small = (max(8, brush.w // 3), max(6, brush.h // 3))
    s = np.linspace(0, around, small[0])
    px, pz = np.interp(s, long, p2[:, 0]), np.interp(s, long, p2[:, 1])
    y = np.linspace(top, bottom, small[1])
    spots = np.stack([np.tile(px, (small[1], 1)), np.repeat(y[:, None], small[0], 1), np.tile(pz, (small[1], 1))], -1).reshape(-1, 3)
    shadow, press = np.zeros(len(spots)), np.zeros(len(spots))
    for other in others:
        half, (r, c) = np.array(other["size"]) / 2, spot(other["at"])
        if other.get("special") == "shape":
            q2 = np.array(other["data"]["points"]).reshape(-1, 2)
            half = np.array([np.ptp(q2[:, 0]) / 2, np.ptp(q2[:, 1]) / 2, (other["data"].get("deep") or 0.05) / 2])
            c = c + r @ np.array([*(q2.max(0) + q2.min(0)) / 2, 0])
        elif other.get("special"):
            continue
        if other is piece or half.max() < 0.045 or other.get("open") or other.get("gap"):
            continue
        if other.get("cloth") and other["lift"] <= lift:  # that one is below
            continue
        q = np.abs((spots - c) @ r) - half
        if other.get("shape") == "Cylinder":
            local = (spots - c) @ r
            q = np.column_stack([q[:, 0], np.linalg.norm(local[:, 1:], axis=1) - half[1]])
        away = np.linalg.norm(np.maximum(q, 0), axis=1)
        if other.get("special") == "shape":  # its real outline
            local, flat2 = (spots - c) @ r + np.array([*(q2.max(0) + q2.min(0)) / 2, 0]), np.full(len(spots), 9.0)
            close = away < 0.3
            pt, inner2, best = local[close][:, :2], np.zeros(close.sum(), bool), np.full(close.sum(), 9.0)
            for a1, b1 in zip(q2, np.roll(q2, -1, 0)):
                e = b1 - a1
                u = np.clip((pt - a1) @ e / max(e @ e, 1e-9), 0, 1)
                best = np.minimum(best, np.linalg.norm(pt - a1 - u[:, None] * e, axis=1))
                cut = (a1[1] > pt[:, 1]) != (b1[1] > pt[:, 1])
                inner2 ^= cut & (pt[:, 0] < e[0] * (pt[:, 1] - a1[1]) / (e[1] if e[1] else 1e-9) + a1[0])
            flat2[close] = np.where(inner2, 0, best)
            away = np.hypot(flat2, np.maximum(q[:, 2], 0))
        deep = 0.05 if other.get("cloth") else 0.035 + min(0.03, half.min())
        shadow = np.maximum(shadow, np.where(away > 0, np.exp(-(away / deep) ** 1.3), 1) * (0.42 if half.max() > 0.12 else 0.26))
        if (not other.get("cloth") or other["size"][1] < 0.2 or other["lift"] - lift < 0.09) and half.max() > 0.05:
            press = np.maximum(press, np.clip(1.25 - away / 0.07, 0, 1))
    wide = lambda grey: np.asarray(Image.fromarray((grey.reshape(small[1], small[0]) * 255).astype(np.uint8)).resize((brush.w, brush.h), Image.Resampling.BICUBIC), float) / 255
    brush.relief = brush.relief * (1 - 0.94 * wide(press))
    # Its vertical shape: rounded in at both ends.
    rim = min(piece.get("rim") or 0.045, tall * 0.45)
    count = max(2, int(round(tall / (0.10 if piece.get("folds") else 0.16))))
    ends = [0, 0.3] if rim < 0.06 else [0, 0.06, 0.2, 0.42, 0.7]
    bend = lambda e: rim * (1 - math.sqrt(1 - (1 - e) ** 2)) if rim >= 0.06 else rim * [1, 0.3][e > 0]
    heights = [(top - rim * e, bend(e)) for e in ends] + [(h, 0) for h in np.linspace(top - rim, bottom + rim, count)] + [(bottom + rim * e, bend(e)) for e in ends[::-1]]
    v, n, uv = [], [], []
    relief = brush.relief
    if hung:
        relief = relief * 0
        heights = [(h, 0) for h in np.linspace(top, bottom, max(4, int(tall / 0.13)))]
    point, spikes = piece.get("points") or 0, piece.get("spikes") or waves
    def hang(h, more=0.0, limit=1.0):
        """One row of free cloth: 0 at the top and 1 at the hem, where the hem can end in points."""
        t = (top - h) / tall
        off = lift + (low - lift) * (t ** (piece.get("curve") or 1.0)) + belly * math.sin(math.pi * t) - lift + more
        out = p2 + n2 * (off + wave(long, t))[:, None] if waves else p2 + n2 * off
        down = point * t * (0.5 - 0.5 * np.cos(2 * math.pi * long / around * spikes)) if point else 0
        rise = (piece.get("rise") or 0) * t ** 2 * smooth((-p2[:, 1] / (z / 2) + 1) / 2)  # shorter in front
        x2 = out[:, 0]
        if piece.get("inner"):  # flat where the other leg is
            leg, room = piece["inner"]
            x2 = np.maximum(x2 * leg, -x / 2 - room) * leg
        return np.column_stack([x2, h - down + rise, out[:, 1]])
    for h, inset in heights:
        if hung:
            v.append(hang(h))
            uv.append(np.column_stack([long / around, np.full(len(p2), (top - h) / tall)]))
            continue
        t = np.clip((h - bottom) / tall, 0, 1)
        off = low + (lift - low) * smooth(t) + belly * math.sin(math.pi * t) - lift - inset
        row = int(np.clip((top - h) / tall * (brush.h - 1), 0, brush.h - 1))
        bump = relief[row][np.clip((long / around * (brush.w - 1)).astype(int), 0, brush.w - 1)]
        bump = bump * (1 - inset / rim) if rim else bump
        bump[-1] = bump[0]
        out = p2 + n2 * (off + bump)[:, None]
        v.append(np.column_stack([out[:, 0], np.full(len(out), h), out[:, 1]]))
        uv.append(np.column_stack([long / around, np.full(len(out), (top - h) / tall)]))
    rows, cols = len(heights) - 1, len(p2) - 1
    v, uv = np.concatenate(v), np.concatenate(uv)
    shift = np.array(piece.get("shift") or [0, 0, 0], float)
    v = v + shift
    f = grid(rows, cols)
    out = np.tile(np.column_stack([n2[:, 0], np.zeros(len(n2)), n2[:, 1]]), (rows + 1, 1))
    def facing(f):
        t = v[f]
        c = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        return f if np.sum(c * out[f[:, 0]]) > 0 else f[:, ::-1]
    f = facing(f)
    nn = normals(v, f)
    first, last = np.arange(0, len(v), cols + 1), np.arange(cols, len(v), cols + 1)
    nn[first] = nn[last] = unit(nn[first] + nn[last])
    gap = piece.get("gap")
    column = np.arange(len(f)) % cols  # which part of the way around a triangle is on
    middle2 = (p2[:-1] + p2[1:])[column] / 2
    if gap:  # open in front
        middle = v[f].mean(1)
        f = f[~((np.abs(middle2[:, 0]) < gap / 2) & (middle2[:, 1] < 0))]
    behind = piece.get("behind")
    if behind:  # a cape: nothing in front of this
        f = f[middle2[:, 1] > behind] if not gap else f
    only = piece.get("only")
    if only:  # just a part of the front, like an apron
        middle = v[f].mean(1)
        f = f[(np.abs(middle2[:, 0]) < only / 2) & (middle2[:, 1] < 0)]
    image = brush.finish()
    veil = wide(shadow)[..., None]
    image = Image.fromarray(np.clip(np.asarray(image, float) * (1 - veil * [0.95, 1.0, 0.9]), 0, 255).astype(np.uint8))
    mesh.pictures.append(image)
    number = len(mesh.pictures)
    marked = np.column_stack([uv[:, 0] + 2 * number, uv[:, 1]])  # which picture, and where on it
    if hidden is None or True:
        mesh.add(v, nn, f, marked)
        if piece.get("open") or gap and (piece.get("lining") is not None or tall > 0.4):
            mesh.add(v - nn * 0.018, -nn, f[:, ::-1], mesh.flat(piece.get("lining") or np.array(piece["color"]) * 0.7, len(v)))
    for start, high, paint in piece.get("bands") or []:
        rows2 = max(1, int(high / 0.09))
        w = np.concatenate([hang(h, 0.014) for h in np.linspace(bottom + start + high, bottom + start, rows2 + 1)])
        if not hung:  # an edge above and below, back to the cloth
            w = np.concatenate([hang(bottom + start + high + 0.012, -0.004), w, hang(bottom + start - 0.012, -0.004)])
            rows2 += 2
        g = grid(rows2, cols)
        g = g if (np.sum(np.cross(w[g[:, 1]] - w[g[:, 0]], w[g[:, 2]] - w[g[:, 0]]) * out[g[:, 0]]) > 0) else g[:, ::-1]
        if gap:
            middle = ((p2[:-1] + p2[1:]) / 2)[np.arange(len(g)) % cols]
            g = g[~((np.abs(middle[:, 0]) < gap / 2) & (middle[:, 1] < 0))]
        if behind:
            g = g[((p2[:-1] + p2[1:]) / 2)[np.arange(len(g)) % cols][:, 1] > behind]
        if piece.get("only"):
            middle = ((p2[:-1] + p2[1:]) / 2)[np.arange(len(g)) % cols]
            g = g[(np.abs(middle[:, 0]) < piece["only"] / 2) & (middle[:, 1] < 0)]
        mesh.add(w, normals(w, g), g, mesh.flat(paint, len(w)))
    if not gap and not piece.get("open"):
        for row, up in ((0, 1), (rows, -1)):
            ring = v[row * (cols + 1): (row + 1) * (cols + 1)]
            h = ring[0, 1]
            if rim < 0.06 and hidden(np.array([[0, h + up * 0.01, 0]]))[0] and hidden(np.array([[x / 2 - 0.02, h + up * 0.01, 0]]))[0]:
                continue
            points = np.vstack([[shift[0], h, shift[2]], ring])
            t = np.column_stack([np.zeros(cols, int), np.arange(1, cols + 1), np.arange(2, cols + 2)])
            if np.cross(points[1] - points[0], points[cols // 3] - points[0])[1] * up < 0:
                t = t[:, ::-1]
            mesh.add(points, np.tile([0, up, 0.0], (len(points), 1)), t, mesh.flat(np.array(piece["color"]) * (0.97 if up > 0 else 0.7), len(points)))


def loft(mesh, rings, color, chain=-1, ends=True, colors=None):
    """A skin over rings of points, all with the same count and closed. colors: one for each band between two rings."""
    rings = np.asarray(rings, float)
    rows, cols = len(rings) - 1, rings.shape[1]
    v = np.concatenate([rings, rings[:, :1]], 1).reshape(-1, 3)
    f = grid(rows, cols)
    middle = np.repeat(rings.mean(1), cols + 1, 0)
    t = v[f]
    if np.sum(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * (t.mean(1) - middle[f].mean(1))) < 0:
        f = f[:, ::-1]
    n = normals(v, f)
    first, last = np.arange(0, len(v), cols + 1), np.arange(cols, len(v), cols + 1)
    n[first] = n[last] = unit(n[first] + n[last])
    if colors is None:
        mesh.add(v, n, f, mesh.flat(color, len(v)), chain)
    else:
        band = np.tile(np.repeat(np.arange(rows), cols), 2)
        keys = [tuple(np.round(c, 4)) for c in colors]
        for key in dict.fromkeys(keys):
            on = np.isin(band, [k for k, c in enumerate(keys) if c == key])
            used, index = np.unique(f[on], return_inverse=True)
            mesh.add(v[used], n[used], index.reshape(-1, 3), mesh.flat(key, len(used)), chain)
    if ends:
        for ring, k, away in ((rings[0], 0, rings[0].mean(0) - rings[1].mean(0)), (rings[-1], -1, rings[-1].mean(0) - rings[-2].mean(0))):
            if np.ptp(ring, 0).max() < 0.01:
                continue
            points = np.vstack([ring.mean(0), ring, ring[:1]])
            g = np.column_stack([np.zeros(cols, int), np.arange(1, cols + 1), np.arange(2, cols + 2)])
            if np.cross(points[1] - points[0], points[1 + cols // 4] - points[0]) @ away < 0:
                g = g[:, ::-1]
            shade = color if colors is None else colors[k]
            mesh.add(points, np.tile(unit(away), (len(points), 1)), g, mesh.flat(shade, len(points)), chain)


def curve(points, steps):
    """A soft line through points (rows of any width)."""
    p = np.asarray(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, steps + 1)[:, None]
    q = np.vstack([p[:1], p, p[-1:]])
    result = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(steps) / steps:
            result.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(result + [p[-1]])


def tube(mesh, piece, inside, chain):
    d = piece["data"]
    points = np.array(d["points"], float)
    wide = np.interp(np.linspace(0, 1, len(points)), np.linspace(0, 1, len(d["wide"])), d["wide"])
    fur, flat, sides = d.get("fur"), d.get("flat") or 1, int(d.get("sides") or (12 if max(wide) > 0.14 else 7))
    line = curve(np.column_stack([points, wide]), int(d.get("steps") or (6 if max(wide) > 0.14 else 4)))
    paints = None
    if d.get("colors"):
        spots2 = np.linspace(0, 1, len(d["colors"]))
        paints = np.array(d["colors"])
    ahead = unit(np.gradient(line[:, :3], axis=0) + 1e-9)
    up = np.array([0, 1.0, 0]) if abs(ahead[0][1]) < 0.9 else np.array([0, 0, 1.0])
    rings = []
    a = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    for k, (row, t) in enumerate(zip(line, ahead)):
        right = unit(np.cross(up, t)); up = unit(np.cross(t, right))
        radius = np.full(sides, row[3] / 2)
        rings.append(row[:3] + (right[None] * np.cos(a)[:, None] + up[None] * np.sin(a)[:, None] * flat) * radius[:, None])
    colors = None
    if paints is not None:
        spots3 = (np.arange(len(rings) - 1) + 0.5) / (len(rings) - 1)
        if d.get("hard"):
            colors = [paints[min(len(paints) - 1, int(s * len(paints)))] for s in spots3]
        else:
            colors = [np.round(np.array([np.interp(s, spots2, paints[:, i]) for i in range(3)]) * 24) / 24 for s in spots3]
    r, p = spot(piece["at"])
    if fur:  # pointed tufts that lie on it like roof tiles and show where the fur runs
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line[:, :3], axis=0), axis=1))])
        luck = np.random.default_rng(4)
        rows = max(3, int(long[-1] / (fur * 0.62)))
        for i in range(rows):
            place = long[-1] * (i + 0.2) / rows
            k = min(len(rings) - 2, int(np.searchsorted(long, place, side="right")) - 1)
            u = (place - long[k]) / max(1e-6, long[k + 1] - long[k])
            middle, thick2, t = line[k, :3] * (1 - u) + line[k + 1, :3] * u, (line[k, 3] * (1 - u) + line[k + 1, 3] * u) / 2, ahead[k]
            across = unit(rings[k][0] - line[k, :3]); other2 = np.cross(t, across)
            count = 5 if thick2 < 0.12 else 7
            for j in range(count):
                turned = (j + 0.5 * (i % 2) + luck.uniform(-0.15, 0.15)) / count * 2 * math.pi
                out = across * math.cos(turned) + other2 * math.sin(turned) * flat
                side = unit(np.cross(t, out))
                size = fur * luck.uniform(0.8, 1.25)
                w = thick2 * 0.52
                root = middle + out * thick2 * 0.90
                tip = middle + t * size * 1.25 + out * (thick2 * 1.10 + size * 0.10)
                hump = middle + t * size * 0.35 + out * thick2 * 1.13
                v = np.array([root + side * w * 0.8, hump, root - side * w * 0.8, tip, middle + t * size * 0.45 + side * w + out * thick2 * 0.98, middle + t * size * 0.45 - side * w + out * thick2 * 0.98])
                f = np.array([[0, 4, 1], [4, 3, 1], [1, 3, 5], [1, 5, 2], [0, 1, 2]])
                v = v @ r.T + p
                if np.sum(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) @ (r @ out)) < 0:
                    f = f[:, ::-1]
                c = np.array(piece["color"]) if colors is None else colors[min(k, len(colors) - 1)]
                c = np.clip(c * luck.choice([0.90, 0.97, 1.05, 1.12]), 0, 1)
                mesh.add(v, normals(v, f), f, mesh.flat(np.round(c * 40) / 40, 6), chain)
    # A round end instead of a cut one.
    if d.get("tip") != "cut" and line[-1, 3] > 0.03:
        last, t, w = line[-1, :3], ahead[-1], line[-1, 3] / 2
        for share in (0.5, 0.85, 1.0):
            rings.append(last + t * w * share * 0.9 + (rings[len(line) - 1] - last) * math.sqrt(max(0, 1 - share ** 2)) * 1.0)
            if colors is not None:
                colors.append(colors[-1])
    loft(mesh, np.array(rings) @ r.T + p, np.array(piece["color"]), chain, colors=colors)


def bow(mesh, piece, inside, chain):
    """Two soft loops, a knot with two creases, and ribbon ends with a notch."""
    d = piece["data"]
    size, (r, p) = d["size"], spot(piece["at"])
    base, high, low = shades(piece["color"])
    a = np.linspace(0, 2 * math.pi, 16, endpoint=False)
    square = np.sign(np.stack([np.cos(a), np.sin(a)])) * np.abs(np.stack([np.cos(a), np.sin(a)])) ** 0.72
    for side in (-1, 1):
        rings = []
        for u in (0.0, 0.10, 0.25, 0.45, 0.65, 0.82, 0.93, 1.0):
            tall = 0.10 + 0.21 * math.sin(math.pi * min(1, u * 0.62 + 0.02)) ** 0.9
            deep = 0.05 + 0.085 * math.sin(math.pi * min(1, u * 0.75)) ** 0.8
            if u > 0.9:
                tall, deep = tall * (0.93 if u < 1 else 0.70), deep * (0.75 if u < 1 else 0.2)
            crease = 1 - 0.32 * (1 - u) * np.exp(-(square[0] / 0.35) ** 2)  # a fold runs out of the knot
            rings.append(np.column_stack([np.full(16, side * (0.05 + u * 0.47)), square[0] * tall + 0.05 * u, square[1] * deep * crease - 0.05]))
        loft(mesh, np.array(rings) * size @ r.T + p, base, chain)
        for s2 in (-1, 1):  # a lighter fold line on each loop
            box(mesh, dict(size=[0.22 * size, 0.022 * size, 0.02 * size], at=list(p + r @ (np.array([side * 0.20, s2 * 0.055, -0.125]) * size)) + list((r @ turn(0, 0, side * s2 * 16)).reshape(-1)), color=low), inside, chain)
        if d.get("tails") is not False:
            long = (d.get("tails") or 0.5)
            for k, (w0, w1) in enumerate(((0.07, 0.17),)):
                q = np.array([[side * 0.05, -0.04, -0.06], [side * (0.12 + long * 0.32), -long * 0.98, -0.10], [side * (0.12 + long * 0.32) + side * 0.17, -long * 0.90, -0.08], [side * 0.13, 0.0, -0.06]])
                tip = (q[1] + q[2]) / 2 * [1, 0.86, 1]
                front = np.array([q[0], q[1], tip, q[2], q[3]]) * size
                back = front + np.array([0, 0, 0.035]) * size
                v = np.vstack([front, back]) @ r.T + p
                f = np.array([[0, 1, 2], [0, 2, 4], [2, 3, 4]])
                if (np.cross(v[1] - v[0], v[2] - v[0]) @ (r @ np.array([0, 0, -1.0]))) < 0:
                    f = f[:, ::-1]
                mesh.add(v[:5], np.tile(r @ np.array([0, 0, -1.0]), (5, 1)), f, mesh.flat(base * 0.95, 5), chain)
                mesh.add(v[5:], np.tile(r @ np.array([0, 0, 1.0]), (5, 1)), f[:, ::-1], mesh.flat(low, 5), chain)
                rim = []
                for i in range(5):
                    j = (i + 1) % 5
                    n = unit(np.cross(v[j] - v[i], v[i + 5] - v[i]))
                    if n @ (v[i] - v[:5].mean(0)) < 0:
                        n = -n
                    w = np.array([v[i], v[j], v[j + 5], v[i + 5]])
                    g = np.array([[0, 1, 2], [0, 2, 3]])
                    if np.cross(w[1] - w[0], w[2] - w[0]) @ n < 0:
                        g = g[:, ::-1]
                    mesh.add(w, np.tile(n, (4, 1)), g, mesh.flat(high, 4), chain)
    knot = np.array(d["knot"])
    rings = []
    for y, s2 in ((-0.115, 0.55), (-0.09, 0.9), (-0.03, 1.0), (0.05, 1.0), (0.11, 0.9), (0.135, 0.55)):
        rings.append(np.column_stack([square[0] * 0.095 * s2, np.full(16, y), square[1] * 0.10 * s2 - 0.09]))
    loft(mesh, np.array(rings) * size @ r.T + p, knot, chain)


def turn(x, y, z):
    x, y, z = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return rx @ ry @ rz


def hood(mesh, piece, inside, chain):
    """A hood that lies down: a thick roll around the neck that hangs down the back in a soft point."""
    d = piece["data"]
    how = d.get("how") or {}
    long, thick, high2 = how.get("long") or 0.78, how.get("wide") or 0.27, how.get("high") or 0.0
    front = how.get("front") or 0.32
    half = np.array([(front, 0.70, -0.57), (0.52, 0.82, -0.42), (0.66, 0.88, -0.12), (0.68, 0.90, 0.18), (0.56, 0.90, 0.44), (0.32, 0.88, 0.60), (0.0, 0.87, 0.66)])
    path = curve(np.vstack([half * [-1, 1, 1], half[-2::-1]]), 5)
    count = len(path)
    out = unit(path * [1, 0, 1.2])
    share = 1 - np.abs(np.linspace(-1, 1, count))  # 0 in front, 1 in the middle of the back
    base, light2, low = shades(piece["color"])
    rings = []
    for at, o, s in zip(path, out, share):
        drop = 0.16 + (long - 0.16) * smooth((s - 0.42) / 0.58) ** 1.4
        w = thick * (0.55 + 0.45 * smooth(s / 0.6)) * (1.12 if s > 0.6 else 1)
        rise = 0.05 + 0.05 * s + high2 * s
        shape = np.array([(0.0, rise * 0.4), (0.10, rise), (0.38, rise * 1.35), (0.72, rise * 0.9), (0.97, -0.10 * drop), (1.06, -0.36 * drop), (0.96, -0.66 * drop), (0.66, -0.92 * drop), (0.30, -1.0 * drop), (0.02, -0.92 * drop), (-0.14, -0.6 * drop), (-0.10, -0.2 * drop)])
        rings.append(at + o * (shape[:, :1] * w) + np.array([0, 1.0, 0]) * shape[:, 1:])
    loft(mesh, rings, base, chain)
    rings = np.array(rings)
    # The rim, a round cord along the opening, and the dark inside.
    rim = rings[:, 1] + np.array([0, 0.012, 0])
    piece2 = dict(at=[0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], color=d["rim"], data=dict(points=rim[::3], wide=[0.055, 0.055], steps=3))
    tube(mesh, piece2, inside, chain)
    inner = rings[:, 1] * [0.80, 1, 0.80] + np.array([0, -0.10, 0])
    v = np.concatenate([rings[:, 1], inner]); f = grid(1, count - 1)
    f = np.concatenate([f, f[:, ::-1]])
    mesh.add(v, np.tile([0, 1.0, 0], (len(v), 1)), f, mesh.flat(d["inside"], len(v)), chain)
    # Seams: one down the middle of the back and one on each side of it.
    middle = count // 2
    for k in (middle,):
        line = rings[k][3:9] + out[k] * 0.012
        tube(mesh, dict(at=piece2["at"], color=low, data=dict(points=line, wide=[0.022, 0.022], sides=5, steps=2)), inside, chain)


def ear(mesh, piece, inside, chain):
    """An animal ear: a curved shell with a darker inside and tufts of fur at its foot."""
    d = piece["data"]
    tall, wide, (r, p) = d["tall"], d["wide"], spot(piece["at"])
    bend, slim = d.get("bend") or 0.12, d.get("slim") or 0.85
    base = np.array(piece["color"])
    a = np.linspace(-1, 1, 11)
    outer, inner = [], []
    for u in np.linspace(0, 1, 9):
        w = wide / 2 * (1 - u ** (1.5 / slim)) ** 0.8 * (1 + 0.18 * math.sin(math.pi * min(1, u * 1.6)))
        w = max(w, 0.004)
        x, y = a * w, np.full(11, u * tall) + (1 - a * a) * 0.03 * tall
        cup = (a * a) * w * 0.75  # the sides come forward
        back = np.column_stack([x, y, 0.10 * wide - cup + bend * tall * u * u])
        front = np.column_stack([x[::-1] * 0.98, y[::-1], 0.10 * wide - cup[::-1] + bend * tall * u * u - 0.05 * wide - 0.012])
        outer.append(np.vstack([back, front]))
        k = 0.74
        inner.append(np.column_stack([a * w * k, np.full(11, u * tall * 0.84 + tall * 0.03), 0.10 * wide - (a * a) * w * 0.75 * k * k + bend * tall * (u * 0.84) ** 2 - 0.05 * wide - 0.03]))
    loft(mesh, np.array(outer) @ r.T + p, base, chain)
    v = np.array(inner).reshape(-1, 3) @ r.T + p
    f = grid(8, 10)
    t = v[f]
    if np.sum(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) @ (r @ np.array([0, 0, -1.0]))) < 0:
        f = f[:, ::-1]
    mesh.add(v, normals(v, f), f, mesh.flat(d["inner"], len(v)), chain)
    if d.get("tuft"):
        for k, (x, lean, long) in enumerate(((-0.30, 16, 0.50), (0.30, -16, 0.50), (-0.13, 7, 0.62), (0.13, -7, 0.62), (0.0, 0, 0.44))):
            q = np.array([[x * wide - 0.07 * wide, 0.02 * tall, 0], [x * wide + 0.07 * wide, 0.02 * tall, 0], [x * wide + math.sin(math.radians(-lean)) * long * tall, long * tall, 0]])
            q[:, 2] = -0.03 * wide - 0.035 - 0.012 * k
            q[2, 2] += 0.05 * wide
            v = q @ r.T + p
            f = [[0, 1, 2]] if np.cross(v[1] - v[0], v[2] - v[0]) @ (r @ np.array([0, 0, -1.0])) > 0 else [[0, 2, 1]]
            mesh.add(v, np.tile(r @ np.array([0, 0, -1.0]), (3, 1)), f, mesh.flat(np.array(d["tuft"]) * (1 if k % 2 else 0.95), 3), chain)


def dome(mesh, piece, inside, chain):
    """A round cap in six parts, with a seam between them and stitches beside every seam."""
    d = piece["data"]
    across, tall, (r, p) = d["across"], d["tall"], spot(piece["at"])
    band, power = d.get("band") or 0.0, d.get("power") or 2.3
    a = np.linspace(0, 2 * math.pi, 36, endpoint=False)
    base = np.array(piece["color"])
    rings = []
    seam = 1 - 0.018 * np.exp(-(np.abs(np.mod(a / (math.pi / 3) + 0.5, 1) - 0.5) / 0.07) ** 2) if d.get("parts") is not False else np.ones(36)
    for u in np.linspace(0, 1, 11):
        w = (1 - u ** power) ** (1 / power) * across / 2
        rings.append(np.column_stack([np.sin(a) * w * seam, np.full(36, band + u * (tall - band)), -np.cos(a) * w * seam]))
    if band:
        rings.insert(0, rings[0] * [1, 0, 1])
    colors = None
    if d.get("colors"):
        colors = [d["colors"][min(len(d["colors"]) - 1, int(k / (len(rings) - 1) * len(d["colors"])))] for k in range(len(rings) - 1)]
    loft(mesh, np.array(rings) @ r.T + p, base, chain, colors=colors)
    line = d.get("line")
    if line is not None:
        for k in range(6):
            for off in (-0.045, 0.045):
                b = k * math.pi / 3 + off
                us = np.linspace(0.02, 0.93, 12)
                for u in us:
                    w, w2 = [(1 - x ** power) ** (1 / power) * across / 2 + 0.004 for x in (u, u + 0.035)]
                    p1 = np.array([math.sin(b) * w, band + u * (tall - band), -math.cos(b) * w]); p2 = np.array([math.sin(b) * w2, band + (u + 0.035) * (tall - band), -math.cos(b) * w2])
                    up = unit(p2 - p1); out = unit(np.array([math.sin(b), 0.4 + u, -math.cos(b)])); side = unit(np.cross(up, out)); out = np.cross(side, up)
                    m = np.column_stack([side, up, -out])
                    if np.linalg.det(m) < 0:
                        m[:, 0] *= -1
                    box(mesh, dict(size=[0.016, np.linalg.norm(p2 - p1), 0.012], at=list(r @ ((p1 + p2) / 2) + p) + list((r @ m).reshape(-1)), color=line), inside, chain)


def brim(mesh, piece, inside, chain):
    """The brim of a cap: curved down at the sides, with an edge and rows of stitches."""
    d = piece["data"]
    long, wide, (r, p) = d["long"], d["wide"], spot(piece["at"])
    droop = d.get("droop") or 0.12
    def at(u, v2, h=0.0):  # u from side to side, v2 from the cap to the edge
        x = u * wide / 2 * (1 - 0.10 * v2 * abs(u) ** 2)
        near = -math.sqrt(max(0.0, 1 - (u * 0.92) ** 2)) * wide * 0.5
        z = near * (1 - v2) + v2 * (-wide * 0.21 - (long + wide * 0.13) * max(0, 1 - abs(u) ** 2.4) ** 0.6)
        return np.array([x, h - droop * abs(u) ** 1.7 * (0.6 + 0.2 * v2) - 0.10 * v2 * long, z])
    us, vs = np.linspace(-1, 1, 19), np.linspace(0, 1, 6)
    top = np.array([[at(u, v2, 0.028) for u in us] for v2 in vs]).reshape(-1, 3) @ r.T + p
    low = np.array([[at(u, v2, -0.028) for u in us] for v2 in vs]).reshape(-1, 3) @ r.T + p
    f = grid(5, 18)
    if np.sum(np.cross(top[f[:, 1]] - top[f[:, 0]], top[f[:, 2]] - top[f[:, 0]]) @ (r @ np.array([0, 1.0, 0]))) < 0:
        f = f[:, ::-1]
    mesh.add(top, normals(top, f), f, mesh.flat(piece["color"], len(top)), chain)
    mesh.add(low, normals(low, f[:, ::-1]), f[:, ::-1], mesh.flat(d.get("under") or np.array(piece["color"]) * 0.85, len(low)), chain)
    edge = [at(u, 1) for u in us]
    tube(mesh, dict(at=piece["at"], color=d.get("edge") or np.array(piece["color"]) * 0.9, data=dict(points=edge, wide=[0.03, 0.075, 0.075, 0.075, 0.075, 0.03], steps=1, sides=8)), inside, chain)
    for v2 in d.get("rows") or (0.35, 0.55, 0.75):
        for u0 in np.arange(-0.86, 0.86, 0.085):
            a2, b2 = at(u0, v2, 0.034), at(u0 + 0.05, v2, 0.034)
            side = unit(b2 - a2); up = np.array([0, 1.0, 0]); f2 = unit(np.cross(side, up)); up = np.cross(f2, side)
            box(mesh, dict(size=[np.linalg.norm(b2 - a2), 0.01, 0.016], at=list(r @ ((a2 + b2) / 2) + p) + list((r @ np.column_stack([side, up, -f2])).reshape(-1)), color=d.get("line") or np.array(piece["color"]) * 0.85), inside, chain)


def collar(mesh, piece, inside, chain):
    """A collar: one that stands up, or folded over with points in front."""
    d = piece["data"]
    rise, drop, wide, flare = d.get("rise") or 0.12, d.get("drop") or 0, d.get("wide") or 0.2, d.get("flare") or 0.05
    front, lift, low, point = d.get("front") or 0.10, d.get("lift") or 0.1, d.get("low") or 0.70, d.get("point") or 0.0
    half = np.array([(front, low, -0.52 - lift), (max(front + 0.12, 0.36), (low + 0.82) / 2 + 0.03, -0.50 - lift * 0.9), (0.60, 0.82, -0.32), (0.66, 0.82, 0.0), (0.60, 0.82, 0.32), (0.34, 0.82, 0.55), (0.0, 0.82, 0.62)])
    path = curve(np.vstack([half * [-1, 1, 1], half[-2::-1]]), 5)
    out = unit(path * [1, 0, 1.2])
    share = 1 - np.abs(np.linspace(-1, 1, len(path)))
    rings, edge = [], []
    for at, o, s in zip(path, out, share):
        near = max(0.0, 1 - s / 0.30)  # close to the front ends
        if drop:
            fall = drop + point * near ** 1.5
            shape = np.array([(0, -0.02), (0.015, rise * 0.8), (0.05, rise), (0.09, rise * 0.9), (wide * 0.6, -fall * 0.38), (wide, -fall), (wide - 0.035, -fall - 0.012), (wide * 0.42, -fall * 0.40), (0.05, rise * 0.45)])
        else:
            shape = np.array([(0, -0.03), (flare, rise * (1 - 0.35 * near)), (flare + 0.055, rise * (1 - 0.35 * near) - 0.005), (0.06, -0.03)])
        ring = at + o * shape[:, :1] + np.array([0, 1.0, 0]) * shape[:, 1:]
        rings.append(ring)
        edge.append(ring[5] if drop else (ring[1] + ring[2]) / 2)
    r, p = spot(piece["at"])
    loft(mesh, np.array(rings) @ r.T + p, np.array(piece["color"]), chain)
    if d.get("trim"):
        if drop:
            edge = [rings[0][3]] + edge + [rings[-1][3]]
        tube(mesh, dict(at=piece["at"], color=d["trim"], data=dict(points=edge, wide=[d.get("trimWide") or 0.04] * 2, steps=1, sides=6)), inside, chain)


def triangles(points):
    """Splits a flat outline, also one with inner corners, into triangles."""
    index, result = list(range(len(points))), []
    area = np.sum(points[:, 0] * np.roll(points[:, 1], -1) - np.roll(points[:, 0], -1) * points[:, 1])
    if area < 0:
        index.reverse()
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    guard = 0
    while len(index) > 3 and guard < 4000:
        guard += 1
        for k in range(len(index)):
            i, j, l = index[k - 1], index[k], index[(k + 1) % len(index)]
            a, b, c = points[i], points[j], points[l]
            if cross(a, b, c) <= 1e-12:
                continue
            if any(cross(a, b, points[m]) >= 0 and cross(b, c, points[m]) >= 0 and cross(c, a, points[m]) >= 0 for m in index if m not in (i, j, l)):
                continue
            result.append([i, j, l]); del index[k]
            break
        else:
            break
    if len(index) >= 3:
        result += [[index[0], index[k], index[k + 1]] for k in range(1, len(index) - 1)]
    return np.array(result)


def shape(mesh, piece, inside, chain):
    """A flat piece with any outline, with a lighter edge. Its front looks along -Z."""
    d = piece["data"]
    q = np.array(d["points"], float).reshape(-1, 2)
    deep, (r, p) = d.get("deep") or 0.05, spot(piece["at"])
    if np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]) < 0:
        q = q[::-1]
    base, high, low = shades(piece["color"])
    if d.get("edge"):
        high = low = np.array(d["edge"])
    a, b = unit(q - np.roll(q, 1, 0)), unit(np.roll(q, -1, 0) - q)
    n1, n2 = np.column_stack([a[:, 1], -a[:, 0]]), np.column_stack([b[:, 1], -b[:, 0]])
    out = n1 + n2
    out = out / np.maximum(0.45, np.sum(out * n1, 1))[:, None]
    bevel = d.get("bevel") or min(0.016, deep * 0.5)
    inner = q - out * bevel
    f = triangles(q)
    def place(points, z):
        return np.column_stack([points, np.full(len(points), z)]) @ r.T + p
    front, side0, side1 = place(inner, -deep / 2), place(q, -deep / 2 + min(bevel, deep * 0.6)), place(q, deep / 2)
    count = len(q)
    ring = np.arange(count); after = (ring + 1) % count
    t = np.cross(front[f[0][1]] - front[f[0][0]], front[f[0][2]] - front[f[0][0]]) @ (r @ np.array([0, 0, -1.0]))
    g = f if t > 0 else f[:, ::-1]
    mesh.add(front, np.tile(r @ np.array([0, 0, -1.0]), (count, 1)), g, mesh.flat(base, count), chain)
    for first, second, tilt, up, down in ((front, side0, 1.0, high, low if not d.get("edge") else low), (side0, side1, 0.0, base * 0.93, low)):
        for k in range(count):
            m = after[k]
            normal = unit(np.array([n2[k][0], n2[k][1], -tilt])) @ r.T
            v = np.array([first[k], first[m], second[m], second[k]])
            h = np.array([[0, 1, 2], [0, 2, 3]])
            if np.cross(v[1] - v[0], v[2] - v[0]) @ normal < 0:
                h = h[:, ::-1]
            mesh.add(v, np.tile(normal, (4, 1)), h, mesh.flat(up if normal[1] > -0.25 else down, 4), chain)
    if d.get("back"):
        mesh.add(side1, np.tile(r @ np.array([0, 0, 1.0]), (count, 1)), g[:, ::-1], mesh.flat(d.get("lining") or base * 0.84, count), chain)


def ruffle(mesh, piece, inside, chain):
    """A gathered strip of cloth along a line. across says which way it reaches out, up which way it waves."""
    d, (r, p) = piece["data"], spot(piece["at"])
    path = curve(np.array(d["points"], float), 10)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    waves = max(2, int(round(long[-1] / (d.get("step") or 0.13))))
    s = np.linspace(0, 1, waves * 6 + 1)
    base = np.column_stack([np.interp(s * long[-1], long, path[:, i]) for i in range(3)])
    ahead = unit(np.gradient(base, axis=0))
    up = np.array(d["up"], float) * np.ones((len(s), 3))
    if d.get("round"):  # away from the middle, for rings
        up = unit(base * [1, 0, 1])
    across = unit(np.array(d["across"], float)) * np.ones((len(s), 3)) if d.get("across") else unit(np.cross(ahead, up)) * (d.get("side") or 1)
    if d.get("round"):
        across = unit(across + up * (d.get("lean") or 0.4)); up = unit(up - np.sum(up * across, 1)[:, None] * across)
    wide, deep = d["wide"], d.get("deep") or d["wide"] * 0.28
    swing = np.sin(s * waves * 2 * math.pi)[:, None]
    reach = wide * (1 + 0.06 * np.cos(s * waves * 4 * math.pi))[:, None]
    rows = [base - up * 0.01, base + across * reach * 0.30 + up * (deep * 0.25 * swing + deep * 0.5), base + across * reach * 0.80 + up * (deep * swing + deep * 0.4), base + across * reach + up * (deep * 1.15 * swing + deep * 0.2)]
    color, count = np.array(piece["color"]), len(s)
    v = np.concatenate(rows) @ r.T + p
    f = grid(3, count - 1)
    want = np.tile(up @ r.T, (4, 1))
    if np.sum(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * want[f[:, 0]]) < 0:
        f = f[:, ::-1]
    n = normals(v, f)
    last = np.arange(len(f)) % ((count - 1) * 3) >= (count - 1) * 2
    trim = d.get("trim")
    for part, paint in ((~last, color), (last, np.array(trim) if trim else color + (1 - color) * 0.35)):
        used, index = np.unique(f[part], return_inverse=True)
        mesh.add(v[used], n[used], index.reshape(-1, 3), mesh.flat(paint, len(used)), chain)
    mesh.add(v - n * 0.012, -n, f[:, ::-1], mesh.flat(color * 0.78, len(v)), chain)


def cowl(mesh, piece, inside, chain):
    """A hood that is up: a shell around the head with an open front, a thick rim and a lining."""
    d, (r, p) = piece["data"], spot(piece["at"])
    wide, tall, low = d.get("wide") or 0.88, d.get("tall") or 0.94, d.get("low") or -0.78
    front, back = d.get("front") or -0.60, d.get("back") or 0.86
    a = np.radians(np.linspace(-90, 90, 23))
    side = lambda v: np.sign(v) * np.abs(v) ** 0.78
    arch = np.column_stack([side(np.sin(a)), side(np.cos(a))])
    legs = np.array([[-0.80, -1.0], [-0.93, -0.66], [-0.99, -0.33]])  # the sides below, a little narrower at the neck
    rows = []
    for t, s in ((0, 0.93), (0.06, 0.98), (0.2, 1.0), (0.42, 1.0), (0.62, 0.97), (0.78, 0.88), (0.89, 0.70), (0.96, 0.44), (1.0, 0.0)):
        z = front + (back - front) * t
        up = 0.04 + arch[:, 1] * tall * s * (1 - 0.05 * (1 - t))
        top = np.column_stack([arch[:, 0] * wide * s, up, np.full(23, z)])
        drop = 0.04 + legs[:, 1] * (0.04 - low)
        left = np.column_stack([legs[:, 0] * wide * s, drop, np.full(3, z)])
        right = np.column_stack([-legs[::-1, 0] * wide * s, drop[::-1], np.full(3, z)])
        rows.append(np.vstack([left, top, right]))
    rows = np.array(rows)
    count = rows.shape[1]
    bump = 0.02 * np.sin(np.arange(count) * 1.3)[None] * np.linspace(0.3, 1, len(rows))[:, None]
    rows[:, :, 1] += bump * 0.6
    v = rows.reshape(-1, 3) @ r.T + p
    f = grid(len(rows) - 1, count - 1)
    out = (rows - np.array([0, 0.05, 0.1])).reshape(-1, 3) @ r.T
    if np.sum(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * out[f[:, 0]]) < 0:
        f = f[:, ::-1]
    n = normals(v, f)
    mesh.add(v, n, f, mesh.flat(piece["color"], len(v)), chain)
    mesh.add(v - n * 0.05, -n, f[:, ::-1], mesh.flat(d["inside"], len(v)), chain)
    tube(mesh, dict(at=piece["at"], color=d.get("rim") or piece["color"], data=dict(points=rows[0], wide=[d.get("rimWide") or 0.13] * 2, steps=1, sides=9)), inside, chain)
    seam = rows[1:-1, count // 2] + [0, 0.012, 0]
    tube(mesh, dict(at=piece["at"], color=np.array(piece["color"]) * 0.82, data=dict(points=seam, wide=[0.028, 0.028], steps=2, sides=5)), inside, chain)


def helmet(mesh, piece, inside, chain):
    """A box with round corners. A flat one is only round when seen from the front, like a screen."""
    d = piece["data"]
    half, (r, p), curve_ = np.array(d["size"], float) / 2, spot(piece["at"]), d["round"]
    if d.get("flat"):
        a = np.linspace(0, math.pi / 2, 7)
        corner = np.column_stack([np.cos(a), np.sin(a)]) * curve_
        x, y = half[0] - curve_, half[1] - curve_
        turns = [(corner, (x, y)), (np.column_stack([-corner[:, 1], corner[:, 0]]), (-x, y)), (-corner, (-x, -y)), (np.column_stack([corner[:, 1], -corner[:, 0]]), (x, -y))]
        line = np.vstack([c + np.array(at) for c, at in turns])
        soft = min(0.018, half[2] * 0.6)
        small = line * (1 - soft / half[:2])
        color = np.array(piece["color"])
        def ring(points, z):
            return np.column_stack([points, np.full(len(points), z)])
        loft(mesh, np.array([ring(small, half[2]), ring(line, half[2] - soft), ring(line, soft - half[2]), ring(small, -half[2])]) @ r.T + p, color, chain)
        return
    steps = np.sin(np.linspace(0, math.pi / 2, 7))
    grids = []
    for axis in range(3):
        inner = half[axis] - curve_
        far = inner + curve_ * np.tan(np.linspace(0, math.pi / 4, 6))
        grids.append(np.concatenate([-far[::-1], far]))
    for axis in range(3):
        b, c = [k for k in range(3) if k != axis]
        u, w = np.meshgrid(grids[b], grids[c], indexing="ij")
        for sign in (-1, 1):
            q = np.zeros(u.shape + (3,))
            q[..., axis], q[..., b], q[..., c] = sign * half[axis], u, w
            q = q.reshape(-1, 3)
            core = np.clip(q, curve_ - half, half - curve_)
            n = unit(q - core)
            v = core + n * curve_
            f = grid(len(grids[b]) - 1, len(grids[c]) - 1)
            if np.sum(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])[:, axis]) * sign < 0:
                f = f[:, ::-1]
            mesh.add(v @ r.T + p, n @ r.T, f, mesh.flat(piece["color"], len(v)), chain)


SPECIALS = dict(helmet=helmet, cowl=cowl, ruffle=ruffle, tube=tube, bow=bow, hood=hood, ear=ear, dome=dome, brim=brim, collar=collar, shape=shape)


def _plaid(brush, step, *lines):
    """lines are { place in the step, how wide, colour }: across and down."""
    for at, wide, color in lines:
        color = np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)], float)
        for t in (brush.s / step, brush.y / step):
            on = np.clip(1.5 - np.abs(np.mod(t - at + 0.5, 1) - 0.5) * step / (wide / 2) * 1.0, 0, 1) if False else (np.abs(np.mod(t - at + 0.5, 1) - 0.5) * step < wide / 2).astype(float)
            brush.tone("%02x%02x%02x" % tuple(int(c) for c in color), 0.62 * np.broadcast_to(on, (brush.h, brush.w)))


def _pins(brush, step, wide, color):
    brush.tone(color, np.broadcast_to((np.abs(np.mod(brush.s / step, 1) - 0.5) * step < wide / 2).astype(float), (brush.h, brush.w)))


def _rings(brush, step, share, color):
    brush.tone(color, np.broadcast_to((np.mod(brush.y / step, 1) < share).astype(float), (brush.h, brush.w)))


def _argyle(brush, step, *colors):
    a, b = brush.s / step, brush.y / (step * 1.4)
    near = np.abs(np.mod(a, 1) - 0.5) + np.abs(np.mod(b, 1) - 0.5)
    odd = (np.floor(a) % 2) == 0
    brush.tone(colors[0], ((near < 0.5) & odd).astype(float))
    brush.tone(colors[1], ((near < 0.5) & ~odd).astype(float))
    if len(colors) > 2:
        near = np.minimum(np.abs(np.mod(a + b, 1) - 0.5), np.abs(np.mod(a - b, 1) - 0.5))
        brush.tone(colors[2], (np.abs(np.mod(a + b + 0.25, 0.5) - 0.25) < 0.02).astype(float) + (np.abs(np.mod(a - b + 0.25, 0.5) - 0.25) < 0.02).astype(float))


def _checks(brush, step, color):
    brush.tone(color, ((np.floor(brush.s / step) + np.floor(brush.y / step)) % 2 == 0).astype(float))


def _denim(brush, worn=0.18):
    brush.denim(3, worn)


def _cable(brush, *places):
    for s in places:
        brush.cable(s)


def _knit(brush, size=0.07):
    """Rows of small stitches, like a V each."""
    s, y = brush.s / size, brush.y / (size * 0.8)
    v = np.abs(np.mod(s, 1) - 0.5)
    brush.relief += 0.010 * np.cos((y + v * 1.2) * 2 * math.pi) * np.clip(1 - np.abs(v - 0.25) * 3, 0, 1)


def _fleece(brush, size=0.05, force=0.008):
    """Small soft curls, like teddy fur."""
    brush.relief += force * brush.noise(size, size, 5)


def _pinstripes(brush, step, color, wide=0.02):
    _pins(brush, step, wide, color)


def _clouds(brush, *colors):
    for k, color in enumerate(colors):
        brush.tone(color, 0.9 * smooth((brush.noise(0.20, 0.16, 31 + k) - 0.25) / 0.9))


PATTERNS = dict(plaid=_plaid, pins=_pins, rings=_rings, argyle=_argyle, checks=_checks, denim=_denim, cable=_cable, knit=_knit, clouds=_clouds, fleece=_fleece, pinstripes=_pinstripes)


def build(name, design):
    """The finished meshes of a piece, measured from the middle of their body part."""
    palette, pictures, meshes = {}, [], []
    for entry in design["parts"]:
        if not entry["list"]:
            continue
        mesh = Mesh(palette, pictures)
        mesh.worn = entry["part"] not in ("Head", "Hand") and not name.startswith(("Hand_", "Neck_", "Back_"))
        half = np.array(SIZES[entry["part"]]) / 2
        solid = [(half - 0.004, np.eye(3), np.zeros(3))] if entry["part"] != "Head" and not name.startswith(("Hand_", "Neck_")) else []
        for piece in entry["list"]:
            if piece.get("cloth") and not piece.get("gap") and not piece.get("open"):
                grow = min(piece["lift"], piece["low"] if piece.get("low") is not None else 9)
                h = np.array([half[0] + grow, piece["size"][1] / 2, half[2] + grow]) - 0.02
                solid.append((h, np.eye(3), np.array(piece["at"][:3])))
        def inside(points, skip=None):
            result = np.zeros(len(points), bool)
            for h, r, c in solid:
                result |= (np.abs((points - c) @ r) < h).all(1)
            return result
        chain = 0 if entry["part"] in (design.get("swing") or {}) else -1
        for piece in entry["list"]:
            if piece.get("cloth"):
                cloth(mesh, piece, entry["list"], inside)
            else:
                SPECIALS[piece["special"]](mesh, piece, inside, chain) if piece.get("special") else dict(Block=box, Wedge=wedge, Ball=ball, Cylinder=cylinder)[piece.get("shape") or "Block"](mesh, piece, inside, chain)
        meshes.append((entry, mesh))
    # One picture for the whole piece: the flat colours first, then the cloth.
    per = WIDE // CELL
    y = (len(palette) // per + 1) * CELL
    places, shelf, x = [], 0, 0
    for k in sorted(range(len(pictures)), key=lambda k: -pictures[k].height):
        im = pictures[k]
        if im.width > WIDE - 4:
            im = pictures[k] = im.resize((WIDE - 4, im.height), Image.Resampling.LANCZOS)
        if x + im.width + 4 > WIDE:
            x, y, shelf = 0, y + shelf, 0
        places.append((k, x + 2, y + 2))
        x += im.width + 4
        shelf = max(shelf, im.height + 4)
    tall = 64
    while tall < y + shelf:
        tall *= 2
    atlas = np.zeros((tall, WIDE, 3), np.uint8)
    for color, index in palette.items():
        cx, cy = index % per * CELL, index // per * CELL
        atlas[cy:cy + CELL, cx:cx + CELL] = color
    where = {}
    for k, px, py in places:
        im = np.asarray(pictures[k])
        atlas[py - 2:py + im.shape[0] + 2, px - 2:px + im.shape[1] + 2] = np.pad(im, ((2, 2), (2, 2), (0, 0)), mode="edge")
        where[k + 1] = (px + 0.5, py + 0.5, im.shape[1] - 1, im.shape[0] - 1)
    image = Image.fromarray(atlas)
    results = []
    for entry, mesh in meshes:
        v, n, f, uv, chain = np.concatenate(mesh.v), np.concatenate(mesh.n), np.concatenate(mesh.f), np.concatenate(mesh.uv).copy(), np.concatenate(mesh.chain)
        flat = uv[:, 0] < 0
        index = uv[flat, 1].astype(int)
        uv[flat] = np.column_stack([(index % per + 0.5) * CELL / WIDE, (index // per + 0.5) * CELL / tall])
        number = np.floor(uv[:, 0] / 2 + 1e-9).astype(int)
        for k, (px, py, w, h) in where.items():
            on = ~flat & (number == k)
            uv[on] = np.column_stack([(px + (uv[on, 0] - 2 * k) * w) / WIDE, (py + uv[on, 1] * h) / tall])
        side = {1: "Right", -1: "Left", 0: ""}[entry["side"]]
        r = dict(name=name + "__" + side + entry["part"], part=entry["part"], side=side, v=v, n=n, f=f, uv=uv, shade=np.ones(len(v)), atlas=image)
        if entry["part"] == "Head" or name.startswith(("Hand_", "Neck_")):
            r["name"], r["part"] = name, ""
        if entry["part"] in (design.get("covers") or []):
            r["covers"] = True
        path = (design.get("swing") or {}).get(entry["part"])
        if path:
            r["joints"], r["pulls"], r["weights"] = rig.bones(v, [(np.array(p, float), 0) for p in path], chain, -99)
        results.append(r)
    return results


def designs(*shelves):
    out = "/tmp/wardrobe_%d.json" % os.getpid()
    lune = next((p for p in ("/tmp/tools/bin/lune",) if os.path.exists(p)), "lune")
    subprocess.run([lune, "run", os.path.join(HERE, "dump.luau"), HERE, out, *shelves], check=True, cwd="/tmp")
    with open(out) as file:
        result = json.load(file)
    os.remove(out)
    return result
