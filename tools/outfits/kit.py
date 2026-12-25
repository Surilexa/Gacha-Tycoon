"""Shapes, textures and the .glb writer for the outfit models.

Everything is measured in studs, faces -Z as characters do in Roblox, with +X on the wearer's right. A Mesh collects triangles
with texture coordinates into its own atlas: long strips (hair, ribbons, petals) and painted pictures (cloth)."""
import contextlib, io, json, math, struct
import numpy as np
from PIL import Image, ImageFilter

TAU = 2 * math.pi
PAD = 8


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], float)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def curve(points, count):
    """count + 1 evenly spaced places on the smooth curve through the points."""
    p = np.asarray(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, count + 1)[:, None]
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    knots = np.concatenate([[0], np.cumsum(np.maximum(np.linalg.norm(np.diff(p, axis=0), axis=1), 1e-6) ** 0.5)])
    fine = []
    for i in range(1, len(p) - 2):
        t = np.linspace(knots[i], knots[i + 1], 24, endpoint=i == len(p) - 3)[:, None]
        t0, t1, t2, t3 = knots[i - 1:i + 3]
        a, b, c, d = p[i - 1:i + 3]
        a1 = (t1 - t) / (t1 - t0) * a + (t - t0) / (t1 - t0) * b
        a2 = (t2 - t) / (t2 - t1) * b + (t - t1) / (t2 - t1) * c
        a3 = (t3 - t) / (t3 - t2) * c + (t - t2) / (t3 - t2) * d
        b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
        b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
        fine.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    fine = np.vstack(fine)
    along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))])
    want = np.linspace(0, along[-1], count + 1)
    return np.stack([np.interp(want, along, fine[:, i]) for i in range(3)], 1)


def bends(points, most, step=25):
    """Places on the curve that lie closer together where it bends, and how far along each one is."""
    fine = curve(points, 160)
    way = unit(np.diff(fine, axis=0))
    angle = np.degrees(np.arccos(np.clip(np.sum(way[1:] * way[:-1], 1), -1, 1)))
    angle = np.convolve(np.concatenate([[0], angle]), np.ones(9) / 9, "same")
    count = int(np.clip(angle.sum() / step + 4, 5, most))
    cost = np.concatenate([[0], np.cumsum(angle + max(angle.sum(), 40) / 160 * 0.7)])
    at = np.interp(np.linspace(0, cost[-1], count + 1), cost, np.arange(161))
    return np.stack([np.interp(at, np.arange(161), fine[:, i]) for i in range(3)], 1), at / 160


def mix(stops, share):
    """Colours at shares of the way through a list of colours."""
    stops = np.array([rgb(s) if isinstance(s, str) else s for s in stops])
    at = np.linspace(0, 1, len(stops)) if len(stops) > 1 else np.array([0.0])
    return np.stack([np.interp(share, at, stops[:, i]) for i in range(3)], -1)


def turn(x=0, y=0, z=0):
    """A rotation in degrees: around Z first, then X, then Y."""
    x, y, z = map(math.radians, (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


class Place:
    """A spot with a direction, like a CFrame."""
    def __init__(self, at=(0, 0, 0), r=None):
        self.at, self.r = np.asarray(at, float), np.eye(3) if r is None else r

    def on(self, at=(0, 0, 0), x=0, y=0, z=0):
        return Place(self.at + self.r @ np.asarray(at, float), self.r @ turn(x, y, z))

    def points(self, p):
        return np.asarray(p, float) @ self.r.T + self.at


class Mesh:
    WIDTH = 1024 # of a texture, in pixels
    BAND = 1024 # of one band of colour in it

    def __init__(self, name):
        self.name, self.v, self.n, self.uv, self.f = name, [], [], [], []
        self.strips, self.count, self.shade = [], 0, []
        self.pictures = []  # (image, slot) added below the strips
        self.chain, self.chains, self.tails = -1, [], []  # what swings as a strand of its own, see rig.py

    # -- texture ------------------------------------------------------------------------------------
    def strip(self, colors, streaks=0.0, gloss=0.0, edge=0.0, seed=0, tall=40, long=None):
        """A band of the atlas: colours from one end to the other, with fine lines along it. Returns its number."""
        rng = np.random.default_rng(seed + 11)
        long = (long or self.BAND) - 2 * PAD
        u = np.linspace(0, 1, long)
        row = np.repeat(mix(colors, u)[None], tall, 0)
        across = np.linspace(-1, 1, tall)[:, None]
        light = np.ones((tall, long))
        if streaks:
            lines = np.zeros((tall, long))
            for _ in range(26):
                middle, wide, wave = rng.uniform(-1, 1), rng.uniform(0.02, 0.09), rng.uniform(0, 0.10)
                y = middle + wave * np.sin(u * rng.uniform(2, 7) + rng.uniform(0, TAU))
                start, end = sorted(rng.uniform(-0.2, 1.2, 2))
                fade = np.clip((u - start) * 6, 0, 1) * np.clip((end - u) * 6, 0, 1)
                lines += rng.choice([-1.2, 1]) * np.exp(-((across - y) / wide) ** 2) * fade
            light += streaks * np.clip(lines, -1.6, 1.6)
        light *= 1 - edge * np.abs(across) ** 3
        row = row * light[..., None]
        if gloss:
            jag = 0.03 * np.sin(across[:, 0] * 9 + seed) + 0.02 * np.sin(across[:, 0] * 23 + seed * 2)
            for at, wide, force in ((0.24, 0.05, 1), (0.36, 0.018, 0.5)):
                band = np.exp(-((u[None] - at - jag[:, None]) / wide) ** 2) * (1 - across ** 2)
                row += (255 - row) * (gloss * force * band)[..., None]
        # Its edges go on a little, so that neighbours do not shine through from afar.
        self.strips.append(np.pad(np.clip(row, 0, 255).astype(np.uint8), ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge"))
        return len(self.strips) - 1

    def flat(self, color, to=None):
        """A plain colour, or one that changes to another."""
        return self.strip([color, to or color], edge=0.0, long=self.BAND if to else 64)

    def picture(self, image):
        self.pictures.append(image.convert("RGB"))
        return -len(self.pictures)

    # -- geometry -----------------------------------------------------------------------------------
    def add(self, v, f, uv, band, n=None):
        """uv is within the band or picture, 0 to 1."""
        v, f = np.asarray(v, float), np.asarray(f, int)
        if n is None:
            n = normals(v, f)
        self.v.append(v); self.n.append(n); self.f.append(f + self.count)
        self.uv.append((np.asarray(uv, float), band))
        self.chains.append(np.full(len(v), self.chain))
        self.count += len(v)

    @contextlib.contextmanager
    def tail(self, points):
        """Everything added inside swings as one strand along the points."""
        self.tails.append((np.asarray(points, float), 0))
        self.chain = len(self.tails) - 1
        yield
        self.chain = -1

    def lock(self, points, width, band, n=16, ring=8, thick=0.4, root=0.55, tip=0.0, full=0.35, core=None, taper=1.7, roll=0.0):
        """One lock of hair along the points: flat, rounded on the outside and pointed at the end. core is what it lies
        around, a point or a function of the height."""
        c, t = bends(points, n * 2)
        n = len(c) - 1
        step = np.diff(c, axis=0)
        long = np.maximum(np.linalg.norm(step, axis=1, keepdims=True), 1e-6)
        way = step / long  # each corner looks between its two sides
        tangent = unit(np.vstack([way[:1], way[:-1] + way[1:], way[-1:]]))
        middle = np.array([core(p) if callable(core) else (core if core is not None else (0, min(p[1], 0.1), 0.06)) for p in c])
        out = c - middle
        out -= tangent * np.sum(out * tangent, 1, keepdims=True)
        out = unit(out)
        for _ in range(3):  # no sudden twists
            out = np.vstack([out[:1], (out[:-2] + out[1:-1] * 2 + out[2:]) / 4, out[-1:]])
            out = unit(out - tangent * np.sum(out * tangent, 1, keepdims=True))
        side = np.cross(tangent, out)
        if roll:
            a = (np.radians(roll) * t)[:, None]
            out, side = out * np.cos(a) + side * np.sin(a), side * np.cos(a) - out * np.sin(a)
        wide = np.where(t < full, root + (1 - root) * np.sin(t / full * math.pi / 2), tip + (1 - tip) * (1 - np.clip((t - full) / (1 - full), 0, 1) ** taper)) * width
        wide = np.maximum(wide, 0.004)
        # Most corners are on the outside, one is underneath.
        ring = 4 if ring < 6 else ring - 1 if ring < 8 else 6
        angle = np.append(np.linspace(0, TAU / 2, ring - 1), TAU * 0.75)
        x, y = np.cos(angle), np.sin(angle)
        y = np.where(y > 0, np.abs(y) ** 1.15, -0.45 * np.abs(y))
        v = c[:, None] + side[:, None] * (x[None, :, None] * wide[:, None, None] / 2) + out[:, None] * (y[None, :, None] * wide[:, None, None] * thick / 1)
        uv = np.stack([np.repeat(t[:, None], ring, 1), np.repeat((x[None] * 0.46 + 0.5), n + 1, 0)], -1)
        f = []
        for i in range(n):
            for j in range(ring):
                a, b = i * ring + j, i * ring + (j + 1) % ring
                f += [(a, b, b + ring), (a, b + ring, a + ring)]
        for j in range(1, ring - 1):
            f.append((0, j + 1, j))
        self.add(v.reshape(-1, 3), outward(v.reshape(-1, 3), f, np.repeat(c, ring, 0)), uv.reshape(-1, 2), band)

    def ribbon(self, points, width, band, up=None, n=14, notch=True, thick=0.03, face=(0, 0, 1), roll=0.0, narrow=1.0):
        """A band of cloth along the points, with a notch at its end. face is the way it looks."""
        c = curve(points, n)
        t = np.linspace(0, 1, n + 1)
        tangent = unit(np.gradient(c, axis=0))
        out = np.asarray(face, float)[None] - tangent * (tangent @ np.asarray(face, float))[:, None]
        out = unit(out)
        side = np.cross(tangent, out)
        a = (np.radians(roll) * np.sin(t * TAU * 0.8))[:, None]
        out, side = out * np.cos(a) + side * np.sin(a), side * np.cos(a) - out * np.sin(a)
        wide = width * (narrow + (1 - narrow) * np.clip(t * 3, 0, 1))
        rows = []
        for s in (-1, 0, 1):
            tail = c.copy()
            if notch and s:
                tail[-1] = tail[-1] + tangent[-1] * width * 0.45
            rows.append(tail + side * (s * wide / 2)[:, None])
        sheet = np.stack(rows, 1)  # n+1, 3, 3
        uv = np.stack([np.repeat(t[:, None], 3, 1), np.repeat([[0.06, 0.5, 0.94]], n + 1, 0)], -1)
        for way in (1, -1):
            v = (sheet + out[:, None] * thick / 2 * way).reshape(-1, 3)
            f = []
            for i in range(n):
                for j in range(2):
                    k = i * 3 + j
                    quad = [(k, k + 1, k + 4), (k, k + 4, k + 3)]
                    f += quad if way < 0 else [(q[0], q[2], q[1]) for q in quad]
            f = np.array(f)
            face_n = np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])
            if face_n @ (out[0] * way) < 0:
                f = f[:, ::-1]
            self.add(v, f, uv.reshape(-1, 2), band)

    def egg(self, size, place, band, n=10, u=(0, 1), power=1.0, flat=None):
        """A stretched ball. power below 1 makes it boxier. The colour runs from its bottom to its top."""
        place = place if isinstance(place, Place) else Place(place)
        rows, cols = n, n * 2
        v, uv = [], []
        for i in range(rows + 1):
            e = math.pi * (i / rows - 0.5)
            for j in range(cols):
                a = TAU * j / cols
                p = np.array([math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a)])
                p = np.sign(p) * np.abs(p) ** power
                v.append(p * np.asarray(size) / 2)
                uv.append((u[0] + (u[1] - u[0]) * i / rows, 0.5))
        f = []
        for i in range(rows):
            for j in range(cols):
                a, b = i * cols + j, i * cols + (j + 1) % cols
                f += [(a, a + cols, b + cols), (a, b + cols, b)]
        v = np.array(v)
        nn = unit(np.sign(v) * np.abs(v / (np.asarray(size) / 2)) ** (2 / power - 1) / np.asarray(size))
        f = np.array(f)
        area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
        self.add(place.points(v), f[area > 1e-9], uv, band, nn @ place.r.T)

    def tube(self, points, radius, band, n=12, ring=8, squash=1.0, closed=False, u=(0, 1)):
        c = curve(points, n)
        tangent = unit(np.gradient(c, axis=0))
        side = unit(np.cross(tangent, np.where(np.abs(tangent[:, 1:2]) > 0.9, [[1.0, 0, 0]], [[0, 1.0, 0]])))
        for i in range(1, len(side)):  # carried along, so it does not twist
            s = side[i - 1] - tangent[i] * (side[i - 1] @ tangent[i])
            side[i] = unit(s)
        up = np.cross(side, tangent)
        r = np.broadcast_to(np.asarray(radius(np.linspace(0, 1, n + 1)) if callable(radius) else radius, float), (n + 1,))
        a = np.arange(ring) / ring * TAU
        v = c[:, None] + (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] * squash) * r[:, None, None]
        f = []
        for i in range(n):
            for j in range(ring):
                p, q = i * ring + j, i * ring + (j + 1) % ring
                f += [(p, q, q + ring), (p, q + ring, p + ring)]
        for j in range(1, ring - 1):
            f += [(0, j + 1, j), (n * ring, n * ring + j, n * ring + j + 1)]
        uv = np.stack([np.repeat(np.linspace(u[0], u[1], n + 1)[:, None], ring, 1), np.full((n + 1, ring), 0.5)], -1)
        v = v.reshape(-1, 3)
        self.add(v, outward(v, f, np.repeat(c, ring, 0)), uv.reshape(-1, 2), band)

    def solid(self, outline, deep, place, band, bevel=0.0, u=None, domed=0.0):
        """A flat outline (x, y), counted around, given depth. It faces -Z and may bulge towards its middle."""
        o = np.asarray(outline, float)
        middle = o.mean(0)
        n = len(o)
        inner = middle + (o - middle) * (1 - bevel)
        rows = [(o, 0.0), (o, -deep * (0.55 if bevel else 1)), (inner, -deep)]
        if u is None:
            low, high = o[:, 1].min(), o[:, 1].max()
            u = lambda p: (p[:, 1] - low) / max(high - low, 1e-6)
        v = np.vstack([np.column_stack([p, np.full(n, z)]) for p, z in rows] + [[(*middle, -deep - domed)], [(*middle, 0)]])
        # Sharp edges need their own corners.
        parts = []
        for a in range(2):
            for i in range(n):
                j = (i + 1) % n
                parts.append([(a * n + i), (a * n + j), (a + 1) * n + j, (a + 1) * n + i])
        faces, verts, norm = [], [], []
        def put(poly):
            pts = v[list(poly)]
            base = len(verts)
            verts.extend(pts)
            for k in range(1, len(poly) - 1):
                faces.append((base, base + k, base + k + 1))
        for quad in parts:
            put(quad)
        for i in range(n):
            put((2 * n + i, 2 * n + (i + 1) % n, 3 * n))
            put((i, 3 * n + 1, (i + 1) % n))
        verts = np.array(verts)
        faces = np.array(faces)
        area = np.linalg.norm(np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]]), axis=1)
        faces = faces[area > 1e-8]
        # Outwards: compare the volume's sign.
        volume = np.sum(verts[faces[:, 0]] * np.cross(verts[faces[:, 1]], verts[faces[:, 2]]))
        if volume < 0:
            faces = faces[:, ::-1]
        uv = np.column_stack([np.clip(u(verts), 0, 1), np.full(len(verts), 0.5)])
        self.add(place.points(verts), faces, uv, band, normals(verts, faces) @ place.r.T)



def finish(meshes, occlusion=0.45, limit=1024):
    """The finished meshes of one piece. They share a texture: pictures and bands stand in it side by side, the tallest first."""
    tiles, seen = [], {}
    for k, m in enumerate(meshes):
        for i, image in enumerate(m.pictures):  # the same picture may be on several meshes
            seen.setdefault(id(image), []).append((k, -i - 1))
            if len(seen[id(image)]) == 1:
                tiles.append((seen[id(image)], image, 0))
        tiles += [([(k, i)], Image.fromarray(strip), PAD) for i, strip in enumerate(m.strips)]
    tiles.sort(key=lambda tile: (-tile[1].height, -tile[1].width))
    while True:
        placed, shelves, y = {}, [], 0
        for keys, image, pad in tiles:
            shelf = next((s for s in shelves if s[0] + image.width <= Mesh.WIDTH and s[2] >= image.height), None)
            if not shelf:
                shelf = [0, y, image.height]
                shelves.append(shelf)
                y += image.height
            for key in keys:
                placed[key] = (shelf[0], shelf[1], image, pad)
            shelf[0] += image.width
        if y <= Mesh.WIDTH or limit is None:
            break
        big = [not (pad or min(image.size) < 90) for _, image, pad in tiles]
        if any(big):
            tiles = [(keys, image.resize((max(1, int(image.width * 0.93)), max(1, int(image.height * 0.93))), Image.Resampling.LANCZOS) if large else image, pad) for (keys, image, pad), large in zip(tiles, big)]
        else:  # only strips: all of them get a little narrower
            tiles = [(keys, image.resize((image.width, max(2 * pad + 6, int(image.height * 0.95))), Image.Resampling.LANCZOS), pad) for keys, image, pad in tiles]
    full = 64
    while full < y:
        full *= 2
    atlas = Image.new("RGB", (Mesh.WIDTH, full))
    for px, py, image, _ in placed.values():
        atlas.paste(image, (px, py))
    results = []
    for k, m in enumerate(meshes):
        out = []
        for uv, band in m.uv:
            px, py, image, pad = placed[(k, band)]
            low, size = np.array([px + pad + 1, py + pad + 1]), np.array([image.width - 2 * pad - 2, image.height - 2 * pad - 2])
            out.append((low + np.clip(uv, 0, 1) * size) / (Mesh.WIDTH, full))
        v, n, f = np.vstack(m.v), unit(np.vstack(m.n)), np.vstack(m.f)
        results.append(dict(name=m.name, v=v, n=n, f=f, uv=np.vstack(out), atlas=atlas, chain=np.concatenate(m.chains), tails=m.tails, shade=shading(v, n, f, occlusion)))
    return results


def share(meshes, limit=1024):
    """Meshes in groups that share a texture: those with the same picture must, and others do while there is room."""
    groups = []
    for m in meshes:
        own = {id(p): p.width * p.height for p in m.pictures}
        with_it = [g for g in groups if any(k in g[1] for k in own)]
        group = [[m], own]
        for g in with_it:
            groups.remove(g)
            group = [g[0] + group[0], {**g[1], **group[1]}]
        groups.append(group)
    groups.sort(key=lambda g: -sum(g[1].values()))
    packed = []
    for g in groups:
        size = sum(g[1].values()) + 40000
        spot = next((p for p in packed if p[1] + size < limit * limit * 0.80), None)
        if spot:
            spot[0] += g[0]
            spot[1] += size
        else:
            packed.append([list(g[0]), size])
    return [p[0] for p in packed]


def normals(v, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    face = np.cross(b - a, c - a)
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, f[:, i], face)
    return unit(n)


def outward(v, f, core):
    """Turns the triangles so that they look away from the middle of the tube they belong to."""
    f = np.asarray(f)
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    face = np.cross(b - a, c - a)
    away = (a + b + c) / 3 - (core[f[:, 0]] + core[f[:, 1]] + core[f[:, 2]]) / 3
    if np.sum(face * away) < 0:
        f = f[:, ::-1]
    return f


def shading(v, n, f, force):
    """How dark each corner is from what stands around it, estimated on a grid."""
    if not force:
        return np.ones(len(v))
    from scipy.ndimage import gaussian_filter, map_coordinates
    cell = 0.05
    low = v.min(0) - 0.6
    size = np.ceil((v.max(0) + 0.6 - low) / cell).astype(int)
    grid = np.zeros(size)
    tri = v[f]
    rng = np.random.default_rng(1)
    area = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
    count = int(np.clip(area.sum() / cell ** 2 * 6, 1000, 400000))
    pick = rng.choice(len(tri), count, p=area / area.sum())
    a, b = rng.random((2, count))
    flip = a + b > 1
    a[flip], b[flip] = 1 - a[flip], 1 - b[flip]
    at = tri[pick, 0] + (tri[pick, 1] - tri[pick, 0]) * a[:, None] + (tri[pick, 2] - tri[pick, 0]) * b[:, None]
    np.maximum.at(grid, tuple(((at - low) / cell).astype(int).T), 1)
    dark = np.zeros(len(v))
    for reach, blur, share in ((0.10, 0.8, 0.45), (0.22, 1.8, 0.35), (0.45, 3.5, 0.3)):
        soft = gaussian_filter(grid, blur)
        dark += share * np.clip(map_coordinates(soft, ((v + n * reach - low) / cell - 0.5).T, order=1) * 2.2, 0, 1)
    return 1 - force * np.clip(dark, 0, 1)


def write(path, results):
    """All meshes into one .glb file, each with its own picture."""
    binary, views, access = bytearray(), [], []
    def view(data, target=None):
        while len(binary) % 4:
            binary.append(0)
        views.append(dict(buffer=0, byteOffset=len(binary), byteLength=len(data), **({"target": target} if target else {})))
        binary.extend(data)
        return len(views) - 1
    def accessor(array, kind, component, target):
        entry = dict(bufferView=view(array.tobytes(), target), componentType=component, count=len(array), type=kind)
        if kind == "VEC3" and component == 5126:
            entry["min"], entry["max"] = array.min(0).tolist(), array.max(0).tolist()
        access.append(entry)
        return len(access) - 1
    nodes, meshes, materials, textures, images, used, top, skins = [], [], [], [], [], {}, [], []
    for index, r in enumerate(results):
        at = np.asarray(r.get("at", np.zeros(3)), float)
        if r["atlas"] is None:  # coloured by the game
            material = len(materials)
            materials.append(dict(name=r["name"], pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=0.8)))
        else:
            if id(r["atlas"]) not in used:  # meshes of the same piece share theirs
                used[id(r["atlas"])] = len(materials)
                png = io.BytesIO()
                r["atlas"].save(png, "PNG")
                name = r["name"].split("__")[0]
                images.append(dict(bufferView=view(png.getvalue()), mimeType="image/png", name=name))
                textures.append(dict(source=len(images) - 1, sampler=0))
                materials.append(dict(name=name, pbrMetallicRoughness=dict(baseColorTexture=dict(index=len(textures) - 1), metallicFactor=0, roughnessFactor=0.8)))
            material = used[id(r["atlas"])]
        shade = np.clip(r["shade"], 0, 1)
        color = np.column_stack([shade * 255, shade * 255, shade * 255, np.full(len(shade), 255)]).astype(np.uint8)
        joints = r.get("joints")
        attributes = dict(
            POSITION=accessor((r["v"] + (0 if joints else at)).astype("<f4"), "VEC3", 5126, 34962), NORMAL=accessor(r["n"].astype("<f4"), "VEC3", 5126, 34962),
            TEXCOORD_0=accessor(r["uv"].astype("<f4"), "VEC2", 5126, 34962))
        if shade.min() < 1:
            attributes["COLOR_0"] = accessor(color, "VEC4", 5121, 34962)
            access[-1]["normalized"] = True
        node = dict(name=r["name"], mesh=len(meshes))
        if joints:
            attributes["JOINTS_0"] = accessor(r["pulls"].astype(np.uint8), "VEC4", 5121, 34962)
            attributes["WEIGHTS_0"] = accessor(r["weights"].astype("<f4"), "VEC4", 5126, 34962)
            first = len(nodes) + 1
            node["skin"] = len(skins)
            inverse = np.tile(np.eye(4), (len(joints), 1, 1))
            for k, (_, _, place) in enumerate(joints):
                inverse[k, 3, :3] = -place  # by columns, as glTF wants it
            skins.append(dict(name=r["name"], skeleton=first, joints=list(range(first, first + len(joints))), inverseBindMatrices=accessor(inverse.astype("<f4").reshape(-1, 16), "MAT4", 5126, None)))
        meshes.append(dict(name=r["name"], primitives=[dict(attributes=attributes, indices=accessor(r["f"].reshape(-1).astype("<u2" if len(r["v"]) < 65535 else "<u4"), "SCALAR", 5123 if len(r["v"]) < 65535 else 5125, 34963), material=material)]))
        nodes.append(node)
        if joints:
            for k, (name, parent, place) in enumerate(joints):
                bone = dict(name="%s_%s" % (r["name"], name), translation=(place - joints[parent][2] if parent >= 0 else place).tolist())
                children = [first + j for j, other in enumerate(joints) if other[1] == k]
                if children:
                    bone["children"] = children
                nodes.append(bone)
            nodes.append(dict(name=r["name"] + "_Rig", translation=at.tolist(), children=[first - 1, first]))
        top.append(len(nodes) - 1)
    doc = dict(asset=dict(version="2.0", generator="GachaGrind outfits"), scene=0, scenes=[dict(nodes=top)], nodes=nodes, meshes=meshes, materials=materials,
        textures=textures, images=images, samplers=[dict(magFilter=9729, minFilter=9987, wrapS=33071, wrapT=33071)], accessors=access, bufferViews=views, buffers=[dict(byteLength=len(binary))])
    if skins:
        doc["skins"] = skins
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    while len(binary) % 4:
        binary.append(0)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(binary), b"BIN\0") + bytes(binary))
