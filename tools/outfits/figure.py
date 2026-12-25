"""The slim figure that wears the clothes: smooth skin for every body part, coloured by the game like the player's own skin, and
a plain top and shorts for what no piece covers."""
import math
import numpy as np
from kit import *
from wear import *


def skin_mesh(mesh, shell, cuts, index, rows=18, cols=28, close=(False, False), bumps=None):
    """Part of a shell between two heights, with round ends inside the neighbours."""
    y = np.linspace(cuts[0], cuts[1], rows + 1)
    d = shell.depth(y)
    shrink = np.ones(rows + 1)
    reach = 0.55 * float(np.interp(d[-1], shell.long, shell.fine[:, 1]))
    if close[0]:
        k = np.array([1.0, 0.8, 0.5])
        d, shrink = np.append(d[0] - k * reach, d), np.append(np.sqrt(1 - (k * 0.93) ** 2) * 0.985, shrink)
    if close[1]:
        k = np.array([0.5, 0.8, 1.0])
        d, shrink = np.append(d, d[-1] + k * reach), np.append(shrink, np.sqrt(1 - (k * 0.93) ** 2) * 0.985)
    s = (np.linspace(0, 1, cols + 1) - 0.5) * shell.around
    grid_d, grid_s = np.repeat(d[:, None], cols + 1, 1), np.repeat(s[None], len(d), 0)
    v, middle = shell.rings(grid_s, grid_d)
    v = middle + (v - middle) * shrink[:, None, None]
    if bumps:
        v = v + unit((v - middle) * [1, 0, 1]) * bumps(grid_s, v[..., 1])[..., None]
    n0, m0 = v.shape[:2]
    f = np.array([q for i in range(n0 - 1) for j in range(m0 - 1) for q in ((i * m0 + j, i * m0 + j + 1, (i + 1) * m0 + j + 1), (i * m0 + j, (i + 1) * m0 + j + 1, (i + 1) * m0 + j))])
    p = v.reshape(-1, 3)
    f = outward(p, f, middle.reshape(-1, 3))
    n = normals(p, f).reshape(v.shape)
    join = unit(n[:, 0] + n[:, -1])
    n[:, 0], n[:, -1] = join, join
    mesh.add(p, f, np.full((len(p), 2), 0.5), mesh.flat("ffffff"), n.reshape(-1, 3))


TORSO = Tube([(-0.50, 0.145, 0.145, 0, 0.035, 2.0), (-0.66, 0.145, 0.145, 0, 0.035, 2.0), (-0.715, 0.168, 0.155, 0, 0.03, 2.0), (-0.755, 0.26, 0.175, 0, 0.03, 2.0), (-0.80, 0.42, 0.192, 0, 0.02, 2.0), (-0.86, 0.565, 0.212, 0, 0.015, 2.1), (-0.95, 0.615, 0.232, 0, 0.01, 2.2), (-1.2, 0.545, 0.260, 0, 0, 2.3), (-1.45, 0.462, 0.243, 0, 0, 2.2), (-1.72, 0.410, 0.226, 0, 0, 2.1), (-1.95, 0.465, 0.25, 0, 0, 2.1), (-2.2, 0.578, 0.29, 0, 0, 2.2), (-2.42, 0.625, 0.315, 0, 0, 2.2), (-2.60, 0.56, 0.27, 0, 0, 2.2)])
ARMS = Tube([(-0.808, 0.03, 0.04, ARM - 0.17, 0.01, 2), (-0.822, 0.085, 0.09, ARM - 0.145, 0.01, 2), (-0.86, 0.140, 0.140, ARM - 0.085, 0.005, 2), (-0.95, 0.160, 0.162, ARM - 0.025, 0, 2), (-1.15, 0.142, 0.148, ARM, 0, 2), (-1.40, 0.122, 0.128, ARM, 0, 2), (ELBOW, 0.112, 0.120, ARM, 0, 2), (-1.75, 0.119, 0.124, ARM, 0, 2), (-2.05, 0.098, 0.102, ARM, 0, 2), (-2.28, 0.076, 0.086, ARM, 0, 2), (-2.40, 0.072, 0.086, ARM, 0, 2)])
LEGS = Tube([(-2.30, 0.20, 0.22, LEG + 0.02, 0, 2.1), (-2.42, 0.270, 0.285, LEG, 0, 2.1), (-2.60, 0.284, 0.295, LEG, 0, 2.1), (-2.80, 0.260, 0.270, LEG, 0, 2.1), (-3.05, 0.222, 0.230, LEG, 0, 2.0), (-3.30, 0.180, 0.190, LEG, 0, 2.0), (KNEE, 0.170, 0.182, LEG, -0.004, 2.0), (-3.60, 0.162, 0.175, LEG, 0.010, 2.0), (-3.80, 0.166, 0.188, LEG, 0.028, 2.0), (-4.05, 0.130, 0.145, LEG, 0.018, 2.0), (-4.28, 0.096, 0.106, LEG, 0.006, 2.0), (-4.42, 0.096, 0.115, LEG, 0.0, 2.0)])


def chest(s, y):
    return sum(0.045 * np.exp(-((s - k * 0.19) / 0.16) ** 2 - ((y + 1.20) / 0.14) ** 2) for k in (-1, 1))


def fingers(mesh, band, grow=0.0, x=ARM, tips=True):
    """A relaxed right hand. The thumb points ahead, and the palm looks at the thigh."""
    palm = Tube([(-2.30, 0.070 + grow, 0.083 + grow, x, 0, 2.2), (-2.38, 0.062 + grow, 0.100 + grow, x, -0.005, 2.5), (-2.47, 0.058 + grow, 0.112 + grow, x - 0.004, -0.008, 2.7), (-2.53, 0.046 + grow, 0.108 + grow, x - 0.010, -0.006, 2.7)])
    skin_mesh(mesh, palm, (-2.27, -2.53), 0, 7, 20, (True, True))
    if not tips:
        return
    fingers_only(mesh, band, grow, x)


def fingers_only(mesh, band, grow=0.0, x=ARM):
    for k in range(4):
        z = -0.083 + k * 0.053
        long = (0.150, 0.168, 0.158, 0.125)[k]
        pts = [(x - 0.008, -2.50, z), (x - 0.012, -2.50 - long * 0.5, z * 1.02), (x - 0.045, -2.50 - long, z * 0.95)]
        mesh.tube(pts, lambda t, k=k: (0.0265 - 0.004 * t - (k == 3) * 0.003 + grow * 0.6) * np.where(t > 0.97, 0.55, 1), band, n=7, ring=8)
    mesh.tube([(x - 0.02, -2.38, -0.075), (x - 0.040, -2.45, -0.130), (x - 0.055, -2.54, -0.150)], lambda t: (0.031 - 0.006 * t + grow * 0.6) * np.where(t > 0.97, 0.6, 1), band, n=7, ring=8)


FOOT = [(-4.30, 0.094, 0.104, LEG, 0.004, 2.0), (-4.40, 0.098, 0.150, LEG, -0.03, 2.1), (-4.48, 0.112, 0.235, LEG + 0.004, -0.10, 2.2), (-4.54, 0.124, 0.300, LEG + 0.008, -0.145, 2.3), (-4.585, 0.126, 0.315, LEG + 0.008, -0.15, 2.4), (-4.60, 0.118, 0.300, LEG + 0.008, -0.15, 2.4)]


def body():
    p = Piece("Body")
    m = p.on("UpperTorso")
    skin_mesh(m, TORSO, (-0.50, -2.24), 0, 30, 40, (False, True), chest)
    skin_mesh(p.on("LowerTorso"), TORSO, (-2.16, -2.56), 0, 8, 40, (True, True))
    skin_mesh(p.on("UpperArm"), ARMS, (-0.808, ELBOW), 0, 16, 22, (False, True))
    skin_mesh(p.on("LowerArm"), ARMS, (ELBOW, -2.33), 0, 12, 22, (True, True))
    hand = p.on("Hand", "Right")
    fingers(hand, hand.flat("ffffff"))
    skin_mesh(p.on("UpperLeg"), LEGS, (-2.30, KNEE), 0, 16, 26, (False, True))
    skin_mesh(p.on("LowerLeg"), LEGS, (KNEE, -4.36), 0, 16, 26, (True, True))
    skin_mesh(p.on("Foot"), Tube(FOOT), (-4.30, -4.60), 0, 9, 28, (True, True))
    p.mirrored.add("Hand")
    p.plain = True
    return p


def base():
    """What the figure wears where nothing else is."""
    p = Piece("Base")
    top = top_shell("skin", density=60)
    q = top.paint("ffffff", density=60)
    q.bust(0.045)
    wrap(p, "UpperTorso", top, q, top=lambda s: -0.80 - 0.11 * math.exp(-(s / 0.19) ** 2), bottom=-2.30, rows=20, cols=44, thick=0.015)
    hips = Tube([(-2.05, 0.535, 0.292, 0, 0, 2.2), (-2.2, 0.605, 0.315, 0, 0, 2.2), (-2.42, 0.652, 0.340, 0, 0, 2.2), (-2.62, 0.585, 0.29, 0, 0, 2.2)])
    wrap(p, "LowerTorso", hips, hips.paint("ffffff", density=60), rows=8, cols=44, close=(False, True), thick=0.015)
    leg = leg_shell(0.305, 0.25, end=-2.92, density=60)
    wrap(p, "UpperLeg", leg, leg.paint("ffffff", density=60), rows=8, cols=28, thick=0.015)
    p.plain = True
    return p


ALL = [body, base]
