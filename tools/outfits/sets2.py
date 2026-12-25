"""The second collection of outfits, for the slim figure. Each function builds one piece."""
from wear import *
from cloth import _oval
import figure

INK, STEEL = "17161c", "c9ccd6"


def hoodie(name, color, kind="loose", bottom=-2.36, rib=None, seed=1, art=None, sleeve=None, open_=0.0, hood_lining=None, stitch=None, force=1.0, cuffs=None, bust=0.0, arms=None, cuff_end=-2.31, puff=0.07, **more):
    """A sweatshirt with a waistband and cuffs. art(paint, shell) draws on the front, and arms(paint, shell) on a sleeve."""
    piece = Piece(name, covers=("UpperTorso", "UpperArm", "LowerArm"))
    rib = rib or (color if isinstance(color, str) else color[-1])
    shell = top_shell(kind, bottom)
    p = shell.paint(color)
    side = shell.around / 4
    p.soft(0.020 * force, 0.22, 0.16, seed, lambda y, s: 0.4 + 0.6 * smooth((-1.1 - y) / 0.6))
    p.stack(-1.75, bottom + 0.14, 0.17, 0.034 * force, seed + 1, slant=0.05)
    for k in (-1, 1):
        p.pull(k * (side - 0.06), -1.10, [(k * 0.28, -1.32), (k * 0.36, -1.52), (k * (side - 0.10), -1.75)], 0.12, 0.028 * force)
        p.pull(k * (side + 0.10), -1.10, [(k * (2 * side - 0.35), -1.35), (k * (side + 0.12), -1.72)], 0.12, 0.024 * force)
    if bust:
        p.bust(bust)
    p.gathers(bottom + 0.13, -0.16, 30, 0.020 * force, seed + 3)
    p.grain(0.022)
    if art:
        art(p, shell)
    p.band(bottom + 0.13, bottom - 0.1, rib).rib(bottom + 0.13, bottom - 0.1, 0.042, 0.010).around(bottom + 0.13, stitch)
    wrap(piece, "UpperTorso", shell, p, rows=34, cols=64, gap=(lambda y: np.full_like(y, open_)) if open_ else None, lining=hood_lining if open_ else None, top=-0.755)
    arm = sleeve_shell(end=cuff_end, puff=puff, **(sleeve or {}))
    q = arm.paint(arms_color := more.get("arm_color", color))
    q.soft(0.016 * force, 0.16, 0.14, seed + 5)
    q.stack(-1.36, -1.86, 0.15, 0.030 * force, seed + 6, slant=0.25).stack(-1.95, cuff_end + 0.10, 0.10, 0.030 * force, seed + 7)
    q.pull(-arm.around / 4, -1.05, [(0.05, -1.25), (0.1, -1.45), (-arm.around / 2 + 0.05, -1.30)], 0.09, 0.022 * force)
    q.groove([(-9, -0.985), (9, -0.985)], 0.02, 0.0)
    q.grain(0.022)
    if arms:
        arms(q, arm)
    q.band(cuff_end + 0.095, cuff_end - 0.1, cuffs or rib).rib(cuff_end + 0.095, cuff_end - 0.1, 0.036, 0.009).around(cuff_end + 0.095)
    wrap(piece, ["UpperArm", "LowerArm"], arm, q, cuts=[ELBOW], rows=40, cols=36)
    return piece, shell, arm


def hood_down(piece, colors, lining, seed=1, size=1.0, stitch=None):
    """A hood that lies behind the neck, open at the top, with a thick edge that comes together at the throat."""
    k = size
    shell = Tube([(-0.60, 0.30 * k, 0.255 * k, 0, 0.13, 2.1), (-0.635, 0.385 * k, 0.335 * k, 0, 0.14, 2.1), (-0.71, 0.475 * k, 0.415 * k, 0, 0.17, 2.1), (-0.83, 0.525 * k, 0.44 * k, 0, 0.20, 2.2), (-0.97, 0.495 * k, 0.40 * k, 0, 0.22, 2.2), (-1.10, 0.36 * k, 0.30 * k, 0, 0.23, 2.1), (-1.17, 0.16 * k, 0.17 * k, 0, 0.23, 2.0)], 230)
    p = shell.paint(colors)
    a = shell.around / 2
    p.soft(0.030, 0.30, 0.10, seed).stack(-0.72, -1.02, 0.13, 0.028, seed + 1, wave=1.4).grain(0.022)
    p.groove([(a, -0.6), (a, -1.2)], 0.025, 0.018)
    if stitch:
        p.stitches([(-a, -0.655), (a, -0.655)], stitch, 0.05, 0.010)
    def fall(v):  # in front the hood drops to the collar
        front = smooth((-v[..., 2] - 0.0) / 0.22)
        v[..., 1] -= front * 0.14
        return v
    wrap(piece, "UpperTorso", shell, p, rows=22, cols=56, warp=fall, lip=(False, False), close=(False, True))
    m = piece.on("UpperTorso")
    inner = m.flat(lining)
    ring = Tube([(-0.60, 0.30 * k, 0.255 * k, 0, 0.13, 2.1), (-0.68, 0.23 * k, 0.21 * k, 0, 0.09, 2.1), (-0.80, 0.17 * k, 0.17 * k, 0, 0.05, 2.1)], 60)
    q = ring.paint(lining)
    w = Piece("x")
    wrap(w, "a", ring, q, rows=5, cols=40, warp=fall, lip=(False, False))
    part = w.on("a")
    number = m.picture(part.pictures[0])
    for v, n, f, (uv, _) in zip(part.v, part.n, part.f, part.uv):
        m.add(v, f[:, ::-1], uv, number, -n)
    return shell


def cargo(name, color, seed=1, thigh=0.335, knee=0.275, calf=0.285, hem=0.150, end=-4.36, puff=0.05, belt=None, art=None, legs=None, pockets=None, stitch=None, force=1.0, waist=-2.0, cuff=None, denim=False, inner=0.0, stackup=0.05, **more):
    """Trousers. legs(paint, shell) draws on a leg."""
    piece = Piece(name, covers=("LowerTorso", "UpperLeg", "LowerLeg"))
    hips = hip_shell(waist, 0.012)
    p = hips.paint(color if isinstance(color, str) else color[0])
    p.soft(0.012 * force, 0.2, 0.12, seed)
    for k in (-1, 1):
        p.pull(k * 0.06, -2.56, [(k * 0.42, -2.44), (k * 0.34, -2.34), (k * 0.5, -2.58)], 0.07, 0.020 * force)
        p.seam([(k * 0.26, waist - 0.09), (k * 0.44, waist - 0.24), (k * 0.60, waist - 0.30)], stitch, True)
    p.seam([(0, waist - 0.08), (0, -2.7)], stitch)
    (p.denim(seed) if denim else p.grain(0.025))
    p.around(waist - 0.085, stitch)
    if art:
        art(p, hips)
    wrap(piece, "LowerTorso", hips, p, rows=14, cols=56, close=(False, True), top=waist)
    leg = leg_shell(thigh, knee, calf, hem, end, puff=puff, inner=inner)
    q = leg.paint(color)
    a = leg.around
    q.soft(0.014 * force, 0.18, 0.25, seed + 1)
    q.pull(a * 0.24, -2.62, [(-0.05, -2.80), (0.10, -2.95), (a * 0.25, -3.05)], 0.09, 0.024 * force)
    q.stack(-3.20, -3.72, 0.16, 0.030 * force, seed + 2, slant=0.15)
    q.stack(-3.85, end + 0.06, 0.13, stackup * force, seed + 3, wave=1.1)
    q.seam([(-a / 4, -2.3), (-a / 4, end)], stitch).seam([(a / 4, -2.3), (a / 4, end)], stitch)
    (q.denim(seed + 4) if denim else q.grain(0.025))
    if legs:
        legs(q, leg)
    if cuff:
        q.band(end + 0.10, end - 0.1, cuff).rib(end + 0.10, end - 0.1, 0.04, 0.010).around(end + 0.10)
    wrap(piece, ["UpperLeg", "LowerLeg"], leg, q, cuts=[KNEE], rows=46, cols=44)
    return piece, hips, leg


def shoe_shells(low=-4.60, sole=0.10, high=-4.05, long=0.385, wide=0.178, ankle=0.150, toe=1.0, platform=0.0, ahead=-0.125, density=260):
    """A sole and an upper."""
    top = low + sole + platform
    base = Tube([(top + 0.012, wide * 0.97, long * 0.97, LEG, ahead, 2.5), (top - 0.004, wide * 1.06, long * 1.035, LEG, ahead, 2.5), (low + (sole + platform) * 0.45, wide * 1.07, long * 1.04, LEG, ahead, 2.5), (low + 0.012, wide * 1.03, long * 1.02, LEG, ahead, 2.5), (low, wide * 0.97, long * 0.98, LEG, ahead, 2.5)], density)
    tall = high - top
    rows = [(high, ankle, ankle * 1.05, LEG, 0.02, 2.1), (high - tall * 0.12, ankle * 0.985, ankle * 1.05, LEG, 0.02, 2.1), (high - tall * 0.35, ankle * 0.98, ankle * 1.12, LEG, 0.005, 2.1), (high - tall * 0.52, wide * 0.90, long * 0.60, LEG, ahead * 0.38, 2.15), (high - tall * 0.66, wide * 0.96, long * 0.78, LEG, ahead * 0.72, 2.2), (high - tall * 0.80, wide * 1.0, long * 0.93 * toe, LEG, ahead * 0.93, 2.3), (high - tall * 0.92, wide * 1.01, long * 0.99, LEG, ahead, 2.45), (top - 0.01, wide * 0.98, long * 0.97, LEG, ahead, 2.5)]
    return base, Tube(rows, density)


def lacing(piece, part, shell, tops, wide, color, eyelet=STEEL, r=0.0125, bow=0.17, side=""):
    mesh = piece.on(part, side)
    band, metal = mesh.strip([color, color], edge=0.2), mesh.strip([eyelet, "ffffff"])
    for low, high in zip(tops[:-1], tops[1:]):
        for k in (-1, 1):
            mesh.cord([shell.point(k * wide, low, 0.008), shell.point(0, (low + high) / 2, 0.030), shell.point(-k * wide, high, 0.008)], r, band, 5, 6)
    for y in tops:
        for k in (-1, 1):
            mesh.button(shell.spot(k * wide, y, 0.0), 0.034, metal, 0.010)
    if bow:
        mesh.bow(shell.spot(0, tops[-1] + 0.01, 0.03), bow, color, color, tails=bow * 0.75, tail_width=0.10)


def sneaker(piece, colors, art=None, sole="f6f6f8", sole_art=None, sole_tall=0.125, high=-4.02, lace="ffffff", laced=True, shine=0.10, wide=0.178, long=0.385, eyelet=STEEL, tops=None, tongue=None, seed=5, side="", platform=0.0, puffy=0.0):
    """art(paint, shell) draws on the upper."""
    base, top = shoe_shells(sole=sole_tall, high=high, wide=wide, long=long, platform=platform)
    line = -4.60 + sole_tall + platform
    p = base.paint(sole)
    if sole_art:
        sole_art(p, base, line)
    wrap(piece, "Foot", base, p, side=side, rows=8, cols=52, close=(True, True), lip=(False, False))
    p = top.paint(colors)
    p.soft(0.008 + puffy, 0.12, 0.08, seed).grain(0.015)
    p.area(-0.078, 0.078, high + 0.05, line + 0.16, tongue or lace)
    if art:
        art(p, top)
    p.shine = shine
    wrap(piece, "Foot", top, p, side=side, rows=26, cols=54)
    if laced:
        tops = tops or list(np.linspace(line + 0.155, high - 0.05, 5))
        lacing(piece, "Foot", top, tops, 0.085, lace, eyelet, side=side)
    return base, top


def treads(color=None, count=44, low=-4.60, high=-4.545):
    def paint(p, t, line):
        if color:
            p.band(low + 0.045, low - 0.1, color)
        p.groove([(-9, line - 0.03), (9, line - 0.03)], 0.012, 0.008)
        for k in range(count):
            x = -t.around / 2 + k * t.around / count
            p.groove([(x, high), (x, low)], 0.010, 0.010)
    return paint


def panels(p, high, line, color, toe=None, stitch="8a8a96", heel=None):
    """The usual cuts of a sneaker."""
    p.poly([(-0.30, line + 0.03), (0.30, line + 0.03), (0.17, line + 0.165), (-0.17, line + 0.165)], toe or color)
    p.seam([(-0.33, line + 0.04), (-0.17, line + 0.165), (0.17, line + 0.165), (0.33, line + 0.04)], stitch, True)
    for k in (-1, 1):
        p.poly([(k * 0.085, high), (k * 0.13, high), (k * 0.17, line + 0.16), (k * 0.40, line), (k * 0.26, line), (k * 0.085, line + 0.15)], color)
        p.seam([(k * 0.13, high), (k * 0.17, line + 0.16), (k * 0.40, line)], stitch, True)
        if heel:
            p.poly([(k * 0.62, high), (k * 0.56, line), (k * 9, line), (k * 9, high)], heel)
            p.seam([(k * 0.62, high), (k * 0.56, line)], stitch)


def sock(piece, top, color, art=None, side="", more=0.0, stretch=0.0, seed=2, rib=0.07, end=-4.42, lip=True, cols=34, slouch=None, shine=0.0):
    """Close to the leg up to any height. slouch = (from, to, step, force) pushes it together."""
    shell = sock_shell(top, more, end)
    p = shell.paint(color)
    p.grain(0.02)
    if slouch:
        p.stack(slouch[0], slouch[1], slouch[2], slouch[3], seed, wave=0.35, broken=0.25)
    if art:
        art(p, shell)
    if rib:
        p.rib(top, top - rib, 0.032, 0.007).around(top - rib)
    p.shine = shine
    parts = ["UpperLeg", "LowerLeg"] if top > KNEE + 0.10 else ["LowerLeg"]
    wrap(piece, parts, shell, p, cuts=[KNEE] if len(parts) > 1 else [], side=side, rows=44 if len(parts) > 1 else 26, cols=cols, thick=0.018)
    piece.covers.add("LowerLeg")
    return shell


def boot(piece, top, colors, art=None, shaft=0.185, ankle=0.150, sole="16161b", sole_art=None, sole_tall=0.12, wide=0.182, long=0.385, heel=0.0, side="", seed=5, shine=0.25, loose=0.012, creases=0.018, rows=52, block=0.0, knee=None):
    """A boot in one piece from its edge to the sole, cut at the ankle. heel raises the back of the foot."""
    line = -4.60 + sole_tall
    ahead = -0.125
    lift = (lambda v: _raise(v, heel)) if heel else None
    base = Tube([(line + 0.012, wide * 0.97, long * 0.97, LEG, ahead, 2.4), (line - 0.004, wide * 1.05, long * 1.03, LEG, ahead, 2.4), (-4.60 + sole_tall * 0.45, wide * 1.06, long * 1.035, LEG, ahead, 2.4), (-4.60, wide * 0.98, long * 0.98, LEG, ahead, 2.4)], 240)
    p = base.paint(sole)
    if sole_art:
        sole_art(p, base, line)
    wrap(piece, "Foot", base, p, side=side, rows=7, cols=48, close=(True, True), lip=(False, False), warp=lift)
    leg = sock_shell(-2.7)
    r = lambda y: float(np.interp(leg.depth(y), leg.long, leg.fine[:, 1]))
    rows0 = [(top, shaft, shaft * 1.04, LEG, 0.02, 2.1)]
    for y in np.arange(top - 0.18, -4.0, -0.22):
        t = (top - y) / (top + 4.05)
        w = max(r(y) + loose + 0.012, shaft * (1 - t) + ankle * t)
        rows0.append((y, w, w * 1.05, LEG, 0.02, 2.1))
    rows0 += [(-4.05, ankle, ankle * 1.08, LEG, 0.015, 2.1), (-4.17, ankle * 1.0, ankle * 1.18, LEG, 0.0, 2.1), (-4.27, wide * 0.90, long * 0.62, LEG, ahead * 0.42, 2.1), (-4.34, wide * 0.97, long * 0.82, LEG, ahead * 0.76, 2.2), (-4.41, wide * 1.0, long * 0.95, LEG, ahead * 0.96, 2.3), (line - 0.01, wide * 0.98, long * 0.97, LEG, ahead, 2.4)]
    shell = Tube(rows0, 230)
    p = shell.paint(colors)
    p.soft(0.008, 0.12, 0.10, seed).stack(-3.92, -4.20, 0.10, creases, seed + 1, wave=0.8).grain(0.012)
    if art:
        art(p, shell)
    p.shine = shine
    parts, cuts = ["LowerLeg", "Foot"], [-4.30]
    if top > KNEE + 0.05:
        parts, cuts = ["UpperLeg", "LowerLeg", "Foot"], [KNEE, -4.30]
    wrap(piece, parts, shell, p, cuts=cuts, side=side, rows=rows, cols=44, warp=lift, thick=0.025)
    if heel:
        m = piece.on("Foot", side)
        band = m.strip([sole, sole])
        m.tube([(LEG, -4.60 + sole_tall + heel * 0.85, 0.135), (LEG, -4.60 + heel * 0.45, 0.150), (LEG, -4.60, 0.155)], lambda t: 0.105 - 0.045 * t + block, band, n=5, ring=12)
    piece.covers |= {"Foot", "LowerLeg"}
    return base, shell


def _raise(v, heel):
    v = np.array(v)
    v[..., 1] += heel * smooth((v[..., 2] + 0.16) / 0.30) * smooth((-4.02 - v[..., 1]) / 0.30)
    return v


def skirt(name, color, top=-1.95, long=0.78, flare=0.32, count=26, force=0.055, wide=0.0, art=None, waist=None, lining="2a2730", seed=3, under=True, soft=0.0, density=190, rows=16, cols=132):
    piece = Piece(name, covers=("LowerTorso",))
    shell = skirt_shell(top, long, flare, wide, density)
    p = shell.paint(color)
    if art:
        art(p, shell, top - long)
    p.pleats(count, force, top - 0.09, 0.80)
    if soft:
        p.soft(soft, 0.25, 0.3, seed)
    p.around(top - 0.085)
    if waist:
        p.band(top + 0.05, top - 0.085, waist)
    p.grain(0.02)
    wrap(piece, "LowerTorso", shell, p, rows=rows, cols=cols, lining=lining, thick=0.02)
    return piece, shell


def big_bow(m, spot, size, color, dark, tails=0.35, tail_wide=0.22, trim=None, loops=1):
    """A bow of real cloth: two puffed loops, a knot and two tails."""
    band = m.strip([dark, color, color, color], edge=0.22, streaks=0.10)
    for layer in range(loops):
        w = size * (1 - 0.25 * layer)
        for k in (-1, 1):
            for up in (0.55, -0.55):
                pts = [(0, 0, -0.01), (k * 0.20 * w, up * 0.16 * w, -0.09 * w), (k * 0.46 * w, up * 0.27 * w, -0.08 * w), (k * 0.56 * w, up * 0.12 * w, -0.03 * w)]
                m.lock(spot.points(np.array(pts) + [0, layer * 0.07 * size, -layer * 0.05 * size]), 0.36 * w, band, n=12, ring=8, thick=0.34, root=0.30, full=0.65, tip=0.72, taper=2.2, core=spot.points([(0, 0, 0.6)])[0])
    for k in (-1, 1):
        if tails:
            path = [(k * 0.02, -0.02 * size, 0.0), (k * 0.10 * size, -tails * 0.45, -0.045), (k * 0.17 * size, -tails, -0.02)]
            m.ribbon(spot.points(path), tail_wide * size, band, n=10, face=spot.r @ np.array([0, 0, -1]), roll=12, thick=0.014, narrow=0.45)
    m.egg((0.19 * size, 0.21 * size, 0.15 * size), spot.on((0, 0, -0.055 * size)), band, n=8, u=(0.3, 1), power=0.8)


def ear(m, at, fur, inner, tall=0.46, wide=0.34, lean=14, yaw=0, tip=0.0, back=None, fluff=None, deep=0.16, droop=0.0):
    """An animal ear on the head: a curved shell with a hollow, coloured inside. at is where it stands."""
    k = 1 if at[0] > 0 else -1
    outer, soft = m.strip(fur if isinstance(fur, list) else [fur, fur], streaks=0.18), m.strip(inner if isinstance(inner, list) else [inner, inner], streaks=0.12)
    spot = Place(at, turn(y=-k * yaw, z=-k * lean, x=droop))
    n, rows = 14, 9
    for face, band, hollow in ((1, outer, 0.0), (-1, soft, 1.0)):
        v, uv = [], []
        for i in range(rows + 1):
            t = i / rows
            half = wide / 2 * (1 - t) ** 0.62 * (1 + 0.55 * t * (1 - t)) * (0.84 if hollow else 1)
            y = tall * (t if not hollow else 0.03 + t * 0.90)
            for j in range(n + 1):
                a = math.pi * (j / n)
                x = -math.cos(a) * half
                depth = math.sin(a) * deep * (1 - t) ** 0.8
                z = depth * (1.0 if not hollow else 0.55) - (0.012 if hollow else 0)
                v.append((x + tip * t * t * k, y, z - 0.05 * t * t))
                uv.append((t, 0.05 + 0.9 * j / n))
        f = []
        for i in range(rows):
            for j in range(n):
                a, b = i * (n + 1) + j, i * (n + 1) + j + 1
                f += [(a, b, b + n + 1), (a, b + n + 1, a + n + 1)]
        v, f = np.array(v), np.array(f)
        nn = normals(v, f)
        want = 1 if face > 0 else -1
        if np.sum(nn[:, 2]) * want < 0:
            f, nn = f[:, ::-1], -nn
        m.add(spot.points(v), f, uv, band, nn @ spot.r.T)
        if face > 0:  # its inner side shows at the rim
            m.add(spot.points(v * [0.93, 0.97, 0.88] - [0, 0, 0.004]), f[:, ::-1], uv, outer, -nn @ spot.r.T)
    if fluff:
        hair = m.strip(fluff if isinstance(fluff, list) else [fluff, fluff], streaks=0.15)
        for j in range(7):
            x = (j - 3) / 3
            m.lock(spot.points([(x * wide * 0.34, 0.0, -0.02), (x * wide * 0.26, tall * 0.20, -0.055), (x * wide * 0.10, tall * (0.46 - abs(x) * 0.12), -0.030)]), wide * 0.26, hair, n=8, ring=6, thick=0.4, core=spot.points([(0, 0, 0.5)])[0])
    return spot


def fluffy_tail(piece, points, colors, wide, seed=1, tufts=1.0, tip=None, stripes=None):
    """A furry tail along points, as thick as wide says: a function of the way along it. The fur is in the shape of a smooth tail with
    long pointed locks that lie on it and stand off a little."""
    m = piece.on("LowerTorso")
    c = curve(points, 80)
    rng = np.random.default_rng(seed)
    long = np.linalg.norm(np.diff(c, axis=0), axis=1).sum()
    fur = m.strip([rgb(x) for x in colors], streaks=0.10, seed=seed, long=512, stripes=stripes) if stripes else m.strip([rgb(x) for x in colors], streaks=0.10, seed=seed, long=512)
    light = m.strip([np.clip(rgb(x) * 1.07 + 5, 0, 255) for x in colors], streaks=0.13, seed=seed + 1, long=512)
    dark = m.strip([np.clip(rgb(x) * 0.92, 0, 255) for x in colors], streaks=0.13, seed=seed + 2, long=512)
    tangent = unit(np.gradient(c, axis=0))
    side = unit(np.cross(tangent, [0.15, 1, 0.1]))
    up = np.cross(side, tangent)
    at = lambda t: min(80, int(t * 80))
    with m.tail(points):
        m.tube(points, lambda t: np.array([wide(x) for x in np.atleast_1d(t)]), fur, n=34, ring=16)
        big = max(wide(x) for x in np.linspace(0, 1, 20))
        step = max(0.028, big * 0.55 / long)
        k, t = 0, 0.02
        while t < 0.97:
            r = wide(t)
            ring = int(np.clip(r / 0.024, 5, 9))
            for j in range(ring):
                a = TAU * (j + 0.5 * (k % 2)) / ring + rng.uniform(-0.25, 0.25)
                t0 = min(0.985, max(0, t + rng.uniform(-0.4, 0.4) * step))
                reach = (r * rng.uniform(1.9, 2.9) + 0.05) * tufts / long
                pts = []
                for q, off in ((0, 0.80), (0.35, 0.99), (0.72, 1.05), (1.0, 1.03 + 0.28 * tufts * rng.uniform(0.6, 1.2))):
                    tt = t0 + reach * q
                    i = at(min(1, tt))
                    over = max(0, tt - 1) * long
                    pts.append(c[i] + tangent[i] * over + (side[i] * math.cos(a + q * 0.25) + up[i] * math.sin(a + q * 0.25)) * max(wide(min(1, tt)) * (1 if tt < 1 else 0.5), 0.012) * off)
                before = len(m.uv)
                i = at(t0)
                m.lock(pts, r * 0.62 + 0.012, light if (j + k) % 3 == 0 else dark if (j * 2 + k) % 5 == 0 else fur, n=5, ring=5, thick=0.16, core=lambda p, i=i: c[i], root=0.55, full=0.35, tip=0.02)
                uv, band = m.uv[before]
                m.uv[before] = (np.column_stack([t0 + (min(1.0, t0 + reach) - t0) * uv[:, 0], uv[:, 1]]), band)
            t += step
            k += 1
    return m


def star(k=5, inner=0.45, r=0.5, turned=90):
    return [(math.cos(math.radians(turned + i * 180 / k)) * r * (1 if i % 2 == 0 else inner), math.sin(math.radians(turned + i * 180 / k)) * r * (1 if i % 2 == 0 else inner)) for i in range(2 * k)]


def choker(piece, color, tall=0.055, y=-0.665, wide=0.168, trim=None, shine=0.2):
    shell = Tube([(y, wide, wide * 1.0, 0, 0.035, 2.0), (y - tall, wide + 0.004, wide + 0.004, 0, 0.035, 2.0)], 200)
    p = shell.paint(color)
    p.shine = shine
    if trim:
        p.band(y - tall * 0.8, y - 9, trim).band(y + 9, y - tall * 0.2, trim)
    wrap(piece, "UpperTorso", shell, p, rows=3, cols=30, thick=0.018)
    return shell


def collar(piece, color, tall=0.13, y=-0.79, wide=0.215, flare=0.03, gap=0.05, lining=None, shine=0.0, stitch=None, lean=0.0, art=None):
    """A collar that stands around the neck, open in front."""
    shell = Tube([(y + tall, wide + flare, wide + flare, 0, 0.045 + lean, 2.0), (y + tall * 0.5, wide + flare * 0.3, wide + flare * 0.3, 0, 0.04 + lean * 0.4, 2.0), (y - 0.02, wide + 0.02, wide + 0.01, 0, 0.035, 2.0)], 220)
    p = shell.paint(color)
    p.grain(0.02)
    p.shine = shine
    if stitch:
        p.stitches([(-shell.around / 2, y + tall - 0.02), (shell.around / 2, y + tall - 0.02)], stitch, 0.05, 0.010)
    if art:
        art(p, shell)
    wrap(piece, "UpperTorso", shell, p, rows=7, cols=40, gap=lambda k: gap + 0.10 * np.clip((k - y) / tall, 0, 1), lining=lining or (color if isinstance(color, str) else color[0]), thick=0.022)
    return shell


def glove(piece, color, art=None, fingers=True, cuff=-2.18, cuff_color=None, shine=0.15, grow=0.010):
    """On the right hand; the game mirrors it."""
    m = piece.on("Hand", "Right")
    piece.mirrored.add("Hand")
    band = m.strip([color, color], edge=0.15)
    palm = Tube([(cuff, 0.092 + grow, 0.102 + grow, ARM, 0, 2.1), (-2.28, 0.083 + grow, 0.095 + grow, ARM, 0, 2.2), (-2.38, 0.066 + grow, 0.104 + grow, ARM, -0.005, 2.5), (-2.47, 0.062 + grow, 0.116 + grow, ARM - 0.004, -0.008, 2.7), (-2.525, 0.052 + grow, 0.113 + grow, ARM - 0.009, -0.007, 2.7)], 260)
    p = palm.paint(color)
    p.soft(0.006, 0.05, 0.05, 3)
    if cuff_color:
        p.band(cuff + 0.1, cuff - 0.05, cuff_color).around(cuff - 0.05)
    if art:
        art(p, palm)
    p.shine = shine
    wrap(piece, "Hand", palm, p, side="Right", rows=12, cols=30, thick=0.012, close=(False, True))
    if fingers:
        figure.fingers_only(m, band, 0.007)
        piece.covers.add("Hand")
    else:
        for k in range(4):  # short ends around the fingers
            z = -0.083 + k * 0.053
            m.tube([(ARM - 0.008, -2.505, z), (ARM - 0.011, -2.555, z * 1.01)], 0.033, band, n=2, ring=8)
        m.tube([(ARM - 0.02, -2.38, -0.075), (ARM - 0.035, -2.44, -0.118)], 0.037, band, n=2, ring=8)
    return palm


# 30: black street wear --------------------------------------------------------------------------------------------
def outfit_chain_street():
    def art(p, t):
        p.poly([(-0.17, 0), (0.17, 0), (0.23, -3), (-0.23, -3)], "2a2a33")
        for k in (-1, 1):
            p.stitches([(k * 0.32, -1.78), (k * 0.58, -2.12)], "5a5a68", 0.05, 0.012).groove([(k * 0.32, -1.78), (k * 0.58, -2.12)], 0.02, 0.02)
        p.stamp("star", 0.42, -1.22, 0.13, "b9bcc8")
    piece, shell, arm = hoodie("Outfit_ChainStreet", ["3a3a45", "2f2f39"], seed=11, rib="24242c", art=art, cuffs="24242c")
    hood_down(piece, ["41414d", "32323d"], "1c1c23", 12)
    for k in (-1, 1):
        zipper(piece, "UpperTorso", shell, [(k * 0.185, -0.90), (k * 0.215, -1.6), (k * 0.235, -2.33)], pull=k < 0, wide=0.034)
    m = piece.on("UpperTorso")
    steel = m.strip(["8d92a0", "f2f4fa"])
    chain(m, [shell.point(-0.13, -0.86, 0.03), shell.point(-0.09, -1.08, 0.03), shell.point(0, -1.20, 0.035), shell.point(0.09, -1.08, 0.03), shell.point(0.13, -0.86, 0.03)], 0.045, steel, 0.007)
    cross = shell.spot(0, -1.27, 0.035)
    m.slab(cross, 0.028, 0.15, 0.022, steel, 0.4)
    m.slab(cross.on((0, 0.025, 0)), 0.092, 0.028, 0.022, steel, 0.4)
    side = arm.around / 4
    pocket(piece, "UpperArm", arm, -side, -1.10, 0.20, 0.26, "2b2b34", side="Right", flap=0.35, stitch="5a5a68", button=STEEL)
    u = piece.on("UpperArm", "Right")
    u.strap(arm, [(-side - 0.04, -1.20), (-side - 0.045, -1.36), (-side - 0.03, -1.47)], 0.035, u.strip(["8f2f2c", "c94a44"], edge=0.1), 0.07, 0.012, 8)
    return piece


def leg_gear(piece, leg, side, color, steel=("8d92a0", "f4f6fb"), y=-2.84, right=("Right",), stitch=None, straps=2, tall=0.30, wide=0.26, long=0.50, button=STEEL, strap=("16161b", "33333d")):
    """A cargo pocket with straps on the outside of a leg."""
    for which in right:
        k = -1 if which == "Right" else 1
        pocket(piece, "UpperLeg", leg, k * side, y, wide, tall, color, side=which, flap=0.34, stitch=stitch, button=button)
        u = piece.on("UpperLeg", which)
        band = u.strip(list(strap), edge=0.2)
        for j in range(straps):
            x = (j - (straps - 1) / 2) * 0.14
            u.strap(leg, [(k * side + x, y + 0.04), (k * side + x, y - 0.16), (k * side + x * 1.1, y - long)], 0.032, band, 0.085, 0.012, 10)
            buckle(u, leg.spot(k * side + x, y - 0.21, 0.095), 0.055, 0.055, u.strip(list(steel)), 0.012, 0.011)


def legs_chain_cargo():
    piece, hips, leg = cargo("Legs_ChainCargo", ["383842", "2d2d36"], 13, stitch="55555f", cuff="24242b", hem=0.135)
    ringband(piece, "LowerTorso", hips, -2.005, -2.095, "1b1b21", 0.014, shine=0.4)
    m = piece.on("LowerTorso")
    steel = m.strip(["8d92a0", "f4f6fb"])
    buckle(m, hips.spot(0, -2.05, 0.03), 0.15, 0.10, steel, 0.02, 0.018)
    for k in (0, 1):
        chain(m, [hips.point(0.30, -2.09, 0.03), hips.point(0.42, -2.34 - k * 0.09, 0.075), hips.point(0.66, -2.38 - k * 0.10, 0.075), hips.point(0.84, -2.10, 0.035)], 0.055, steel, 0.0085)
    leg_gear(piece, leg, leg.around / 4, "2e2e37", stitch="5a5a68")
    return piece


def feet_chain_tops():
    piece = Piece("Feet_ChainTops", covers=("Foot",))
    def art(p, t):
        panels(p, -3.9, -4.475, "3a3a46", "3a3a46", "77778a")
        for k in (-1, 1):
            p.stamp("star", k * 0.36, -4.20, 0.12, "f2f2f5")
        p.band(-3.9, -4.03, "3a3a46").around(-4.035, "77778a")
    base, top = sneaker(piece, ["30303a", "26262e"], art, sole_art=treads(), high=-3.99, tongue="f2f2f5")
    ringband(piece, "Foot", top, -4.035, -4.09, "1b1b21", 0.020, shine=0.3)
    return piece


# 12: cats and a rainbow -------------------------------------------------------------------------------------------
def cat_patch(p, s, y, size, fur, line="5b4636", blush=None, ears=True):
    """A cat's face, painted."""
    k = size
    if ears:
        for e in (-1, 1):
            p.poly([(s + e * 0.46 * k, y + 0.05 * k), (s + e * 0.40 * k, y + 0.58 * k), (s + e * 0.06 * k, y + 0.34 * k)], fur)
    p.poly(_oval(s, y, 0.50 * k, 0.40 * k), fur)
    for e in (-1, 1):
        p.dot(s + e * 0.19 * k, y + 0.02 * k, 0.052 * k, line, 1.3)
        if blush:
            p.dot(s + e * 0.33 * k, y - 0.12 * k, 0.07 * k, blush, 0.6)
        p.line([(s, y - 0.10 * k), (s + e * 0.08 * k, y - 0.17 * k), (s + e * 0.15 * k, y - 0.11 * k)], 0.028 * k, line)
    return p


def outfit_cat_nap():
    def art(p, t):
        for s, fur, tall in ((-0.21, "f3a35f", 0.24), (0.0, "fffaf2", 0.27), (0.21, "7a6478", 0.25)):  # three cats in a row
            p.poly(_oval(s, -1.50, 0.105, tall * 0.62), fur)
            cat_patch(p, s, -1.40 + tall * 0.20, 0.19, fur, "3c2c33", "f5a0a6")
        p.line([(0.30, -1.62), (0.38, -1.56), (0.36, -1.46)], 0.022, "7a6478", True)
        a = t.around / 2
        p.poly([(-0.42, -1.80), (0.42, -1.80), (0.53, -2.12), (0.53, -2.25), (-0.53, -2.25), (-0.53, -2.12)], "f4dfbf")
        p.seam([(-0.42, -1.80), (0.42, -1.80)], "c9a67c").seam([(-0.42, -1.80), (-0.54, -2.10)], "c9a67c").seam([(0.42, -1.80), (0.54, -2.10)], "c9a67c")
        p.raise_(lambda q: q.poly([(-0.42, -1.80), (0.42, -1.80), (0.53, -2.12), (0.53, -2.25), (-0.53, -2.25), (-0.53, -2.12)], "ffffff"), 0.022)
    def arms(q, t):
        for s, y, fur, size in ((-0.33, -1.22, "f3a35f", 0.17), (0.12, -1.30, "fff6e6", 0.14), (-0.24, -1.80, "fffaf2", 0.16), (0.30, -1.95, "f3a35f", 0.15), (-0.48, -2.02, "9a8296", 0.13)):
            cat_patch(q, s, y, size, fur, "4b3a40", "f5a0a6")
    piece, shell, arm = hoodie("Outfit_CatNap", ["f8e8cd", "f5e1c0"], "wide", -2.50, "f3c9ae", 21, art, dict(upper=0.225, elbow=0.215, lower=0.225), arms=arms, puff=0.05)
    hood_down(piece, ["fbeed8", "f3dfbf"], "f3c9ae", 22, 1.05, "d9b88f")
    cords(piece, "UpperTorso", shell, "f7b9b4", "e58f8f", 0.11, -0.94, 0.34)
    return piece


def legs_plum_pleats():
    def art(p, t, hem):
        p.band(hem + 0.075, hem + 0.055, "8d78b8")
        for k in range(26):
            p.stamp("star", (k / 26 - 0.5) * t.around + 0.03, hem + 0.20 + 0.10 * (k % 3), 0.045, "c9b8ec")
    return skirt("Legs_PlumPleats", ["4a3868", "3a2c56"], -2.12, 0.74, 0.30, 26, art=art, waist="332648")[0]


def feet_rainbow_kicks():
    piece = Piece("Feet_RainbowKicks", covers=("Foot",))
    colors = ["ff9ec2", "ffc58e", "fff0a0", "a9ecc6", "9fd8f7", "c3b2f2"]
    def bright(p, t):
        for k, c in enumerate(colors + colors):
            p.band(-3.02 - k * 0.105, -3.13 - k * 0.105, c)
        p.band(-2.80, -3.02, "ff9ec2")
    def pale(p, t):
        p.band(-2.80, -2.93, "d9a5e2")
    sock(piece, -2.88, "ffffff", bright, "Right")
    sock(piece, -2.88, ["e8c9f2", "c9d2fb", "b9e6f7", "cfd3fb", "f2c9ec"], pale, "Left")
    def art(p, t):
        panels(p, -4.0, -4.44, "ffb7d0", "ffe3ee", "ffffff", "c9b2f0")
        for k in (-1, 1):
            p.poly([(k * 0.40, -4.12), (k * 0.52, -4.12), (k * 0.60, -4.34), (k * 0.46, -4.34)], "a6e4ee").poly([(k * 0.28, -4.36), (k * 0.44, -4.40), (k * 0.5, -4.46), (k * 0.36, -4.46)], "ffe08a")
    def under(p, t, line):
        p.band(line - 0.05, line - 0.085, "ffb7d0")
        treads("d9c5f5", 26)(p, t, line)
    sneaker(piece, ["f2dcfa", "ecd3f7"], art, sole="fff7fb", sole_art=under, sole_tall=0.16, high=-4.05, lace="ff8fb6", tongue="fff1f7", wide=0.19, puffy=0.004)
    return piece


# 13: pastel street cat ----------------------------------------------------------------------------------------------
def head_pink_cat_cap():
    piece = Piece("Head_PinkCatCap")
    m = piece.on()
    cap(m, ["f8b8cf", "f3a5c2"], "e78db0", "fbd2e0", button="f8b8cf")
    for k in (-1, 1):
        ear(m, (k * 0.40, 0.62, 0.02), ["8f6a55", "a8806a", "c39c86"], ["f1c1b8", "f7d8cf"], 0.52, 0.36, 16, 14, 0.03, fluff=["fff4ec", "fffaf5"])
    return piece


def cap(m, colors, line, lining, button=None, brim=True, puff=0.0, turned=0.0, seams=6, band=None, stitch="ffffff"):
    """A cap over the hair, with the brim ahead."""
    shell = Tube([(0.845 + puff, 0.05, 0.05, 0, 0.03, 2), (0.835 + puff, 0.20 + puff * 0.4, 0.20 + puff * 0.4, 0, 0.03, 2), (0.77 + puff * 0.9, 0.42 + puff * 0.6, 0.43 + puff * 0.6, 0, 0.035, 2), (0.62 + puff * 0.6, 0.62 + puff, 0.64 + puff, 0, 0.04, 2), (0.42 + puff * 0.2, 0.735 + puff, 0.755 + puff, 0, 0.045, 2), (0.26, 0.755 + puff * 0.4, 0.775 + puff * 0.4, 0, 0.045, 2), (0.14, 0.75, 0.77, 0, 0.045, 2)], 190)
    p = shell.paint(colors)
    a = shell.around
    p.soft(0.010 + puff * 0.12, 0.3, 0.2, 7)
    for k in range(seams):
        s = (k / seams) * a - a / 2 + a / seams * (0.0 if seams % 2 == 0 else 0.5)
        p.seam([(s, 0.80 + puff), (s, 0.14)], stitch)
    p.grain(0.02)
    if band:
        p.band(0.26, 0.1, band)
    p.around(0.235, stitch)
    w = Piece("x")
    wrap(w, "a", shell, p, rows=18, cols=48, close=(True, False), lining=lining, thick=0.03)
    adopt(m, w.on("a"))
    if button:
        m.egg((0.13, 0.08, 0.13), (0, 0.85 + puff, 0.03), m.strip([button, button]), n=6)
    if brim:
        rows = []
        for t in np.linspace(0, 1, 6):
            row = []
            for u in np.linspace(-1, 1, 9):
                x = u * (0.62 - 0.03 * t)
                z = -0.72 * math.sqrt(max(0.0, 1 - (u * 0.80) ** 2)) - 0.02 - t * 0.40 * (1 - abs(u) ** 2.6)
                y = 0.19 - 0.055 * t - 0.115 * u * u
                row.append((x, y, z))
            rows.append(row)
        flat = Panel(rows, 170)
        flat.face = (0, 1, 0)
        q = flat.paint(colors[-1] if isinstance(colors, list) else colors)
        for k in range(4):
            q.stitches([(-flat.around / 2, -0.06 - k * 0.085), (flat.around / 2, -0.06 - k * 0.085)], stitch, 0.045, 0.009)
        q.grain(0.02)
        w = Piece("x")
        wrap(w, "a", flat, q, rows=8, cols=24, lining=lining, thick=0.035)
        adopt(m, w.on("a"))
    return shell


def adopt(mesh, other):
    """Takes over everything from another mesh."""
    for v, n, f, (uv, band), start in zip(other.v, other.n, other.f, other.uv, np.cumsum([0] + [len(x) for x in other.v[:-1]])):
        number = mesh.picture(other.pictures[-band - 1]) if band < 0 else None
        if number is None:
            mesh.strips.append(other.strips[band])
            number = len(mesh.strips) - 1
        mesh.add(v, f - start, uv, number, n)


def outfit_tie_dye():
    def art(p, t):
        for seed, c in ((31, "f7b9dc"), (32, "a9e3ee"), (33, "fbe7a6"), (34, "c8b8f4"), (35, "b7f0cf")):
            p.tone(c, 0.85 * smooth((p.noise(0.17, 0.14, seed) - 0.35) / 0.9))
        p.poly([(-0.42, -1.72), (0.42, -1.72), (0.53, -2.05), (0.53, -2.22), (-0.53, -2.22), (-0.53, -2.05)], "f6e9fb")
        p.tone("d5c6f7", 0.7 * smooth((p.noise(0.14, 0.12, 39) - 0.2) / 0.8) * p.within(-1.72, -2.22, 0.02) * (np.abs(p.s) < 0.5))
        p.seam([(-0.42, -1.72), (0.42, -1.72)], "ffffff").seam([(-0.42, -1.72), (-0.54, -2.05)], "ffffff").seam([(0.42, -1.72), (0.54, -2.05)], "ffffff")
        p.raise_(lambda q: q.poly([(-0.42, -1.72), (0.42, -1.72), (0.53, -2.05), (0.53, -2.22), (-0.53, -2.22), (-0.53, -2.05)], "ffffff"), 0.022)
    def arms(q, t):
        for seed, c in ((41, "f7b9dc"), (42, "a9e3ee"), (43, "fbe7a6"), (44, "c8b8f4"), (45, "b7f0cf")):
            q.tone(c, 0.85 * smooth((q.noise(0.15, 0.15, seed) - 0.35) / 0.9))
    piece, shell, arm = hoodie("Outfit_TieDye", "f2ecfb", "wide", -2.46, "f3bfe0", 31, art, dict(upper=0.23, elbow=0.225, lower=0.245), arms=arms, puff=0.075, cuffs="bfe4f2")
    hood_down(piece, ["f7d3ea", "d9dcfa", "c6ecf2"], "f3bfe0", 32, 1.05, "ffffff")
    cords(piece, "UpperTorso", shell, "fffafd", "f3a5cf", 0.11, -0.94, 0.38)
    return piece


def rips(q, spots, thread="e9eef6", hole="c9a48c"):
    """Holes in denim with white threads across. spots are (s, y, wide, tall)."""
    rng = np.random.default_rng(5)
    for s, y, w, t in spots:
        edge = _oval(s, y, w / 2, t / 2, 0, 22)
        rough = [(a + rng.uniform(-0.015, 0.015), b + rng.uniform(-0.012, 0.012)) for a, b in edge]
        q.poly([(s + (a - s) * 1.18, y + (b - y) * 1.35) for a, b in rough], "b8c6da")
        q.poly(rough, hole)
        q.raise_(lambda p, r=rough: p.poly(r, "ffffff"), -0.016)
        for k in range(max(3, int(t / 0.018))):
            yy = y - t / 2 + (k + 0.5) / max(3, int(t / 0.018)) * t
            half = w / 2 * math.sqrt(max(0.05, 1 - ((yy - y) / (t / 2)) ** 2))
            q.line([(s - half, yy + rng.uniform(-0.006, 0.006)), (s, yy - 0.010), (s + half, yy + rng.uniform(-0.006, 0.006))], 0.009, thread)
    return q


def jeans(name, colors, seed, stitch="d9a45e", spots=(), art=None, thigh=0.345, knee=0.305, calf=0.315, hem=0.315, end=-4.44, puff=0.0, waist=-2.0, fade="b4c8e2", metal="d8b06a", belt=True, stackup=0.045, inner=0.0):
    def front(p, t):
        for k in (-1, 1):
            p.tone(fade, 0.5 * np.exp(-((p.s - k * 0.33) / 0.15) ** 2 - ((p.y + 2.60) / 0.22) ** 2))
        a = t.around / 2
        for k in (-1, 1):
            p.poly([(a - k * 0.12, -2.20), (a - k * 0.42, -2.18), (a - k * 0.42, -2.42), (a - k * 0.27, -2.50), (a - k * 0.12, -2.42)], colors[0])
            p.seam([(a - k * 0.12, -2.20), (a - k * 0.12, -2.42), (a - k * 0.27, -2.50), (a - k * 0.42, -2.42), (a - k * 0.42, -2.18), (a - k * 0.12, -2.20)], stitch)
    def legs(q, t):
        q.tone(fade, 0.65 * np.exp(-((q.s) / 0.17) ** 2 - ((q.y + 2.95) / 0.42) ** 2))
        q.tone(fade, 0.35 * np.exp(-((q.s) / 0.20) ** 2 - ((q.y + 3.75) / 0.35) ** 2))
        rips(q, spots)
        if art:
            art(q, t)
    piece, hips, leg = cargo(name, list(colors), seed, thigh, knee, calf, hem, end, puff, stitch=stitch, art=front, legs=legs, waist=waist, denim=True, stackup=stackup, inner=inner)
    m = piece.on("LowerTorso")
    brass = m.strip([metal, "fff0cf"])
    m.button(hips.spot(0, waist - 0.045, 0.0), 0.055, brass, 0.02)
    if belt:
        loop = m.strip([colors[0], colors[0]], edge=0.3)
        for s in (-0.42, -0.2, 0.2, 0.42, hips.around / 2 - 0.02, hips.around / 2 - 0.45, -hips.around / 2 + 0.45):
            m.slab(hips.spot(s, waist - 0.045, 0.004), 0.035, 0.10, 0.018, loop, 0.2)
    return piece, hips, leg


def legs_ripped_jeans():
    return jeans("Legs_RippedJeans", ["6d8fb8", "5e80ab", "6f90b8", "587aa4"], 51, spots=[(-0.02, -2.78, 0.20, 0.11), (0.10, -3.06, 0.15, 0.07), (0.0, -3.42, 0.24, 0.13), (-0.12, -3.70, 0.12, 0.06)], thigh=0.35, knee=0.315, calf=0.325, hem=0.325, inner=0.01)[0]


def feet_rose_runners():
    piece = Piece("Feet_RoseRunners", covers=("Foot",))
    def art(p, t):
        panels(p, -4.0, -4.45, "ffffff", "fdf3f6", "f0a3b8", "ffffff")
    sneaker(piece, ["f9b6c8", "f5a6bc"], art, sole="ffffff", sole_art=treads("f7c3d0", 36), sole_tall=0.15, high=-4.06, lace="ffffff", tongue="ffe6ec", wide=0.188)
    sock(piece, -3.95, "fffafb")
    return piece


def back_alley_tail():
    piece = Piece("Back_AlleyTail")
    fluffy_tail(piece, [(0, -2.22, 0.22), (0.05, -2.55, 0.52), (0.25, -2.98, 0.74), (0.66, -3.12, 0.82), (1.02, -2.88, 0.84), (1.05, -2.52, 0.82), (0.82, -2.38, 0.80)], ["7d5a48", "9a735d", "a8806a", "c39c86", "d9b8a2"], lambda t: 0.060 + 0.055 * math.sin(min(1, t * 1.15) * math.pi * 0.72) * (1 if t < 0.94 else max(0.15, (1 - t) / 0.06)), 52, 0.55, 20)
    return piece


ALL = []
