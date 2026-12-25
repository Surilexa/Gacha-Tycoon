"""Bones for hair, so that the game can let it hang and swing. Everything above the ears stays with the head. What falls lower is
divided into strands around the head, and tails and braids that were made inside of `with hair.tail(points)` are strands of
their own. Each strand is a row of bones from top to bottom."""
import numpy as np
from kit import curve

START = -0.02  # hair above this height does not move
STEP = 0.55  # studs between two bones
SECTORS = 8


def _bend(share):
    """Which two bones of a row move a spot, and how much. share counts bones: 1.5 is the middle of the second one."""
    at = np.maximum(share - 0.5, -1)
    low = np.floor(at).astype(int)
    return low, low + 1, at - low


def bones(v, tails, chain, start=START, sectors=SECTORS):
    """Rows of bones for the corners v. chain says which tail each corner belongs to, or -1. Returns the bones as
    (name, parent, place) and for each corner its four bones and their weights. Bone 0 does not move."""
    joints = [("Root", -1, np.zeros(3))]
    columns = []

    def row(points, letter):
        first = len(joints)
        for k, p in enumerate(points):
            joints.append(("%s%d" % (letter, k + 1), 0 if k == 0 else first + k - 1, np.array(p, float)))
            columns.append(np.zeros(len(v)))
        return first

    def give(first, count, share, mask, weight):
        low, high, t = _bend(share)
        for which, w in ((low, 1 - t), (high, t)):
            which = np.minimum(which, count - 2)  # the last one only marks the end
            use = mask & (which >= 0)
            for k in range(count - 1):
                columns[first - 1 + k][use & (which == k)] += (w * weight)[use & (which == k)]

    free = chain < 0
    angle = np.degrees(np.arctan2(v[:, 0], -v[:, 2]))
    rows = []
    for k in range(sectors):
        middle = k * 360 / sectors + 180 / sectors
        off = np.abs((angle - middle + 180) % 360 - 180)
        own = free & (off < 180 / sectors) & (v[:, 1] < start + 0.15)
        low = np.percentile(v[own, 1], 3) if own.sum() > 30 else 0
        if low > start - 0.30:
            rows.append(None)
            continue
        count = max(2, int(round((start - low) / STEP)) + 1)
        points = []
        for y in np.linspace(start, low, count):
            near = own & (np.abs(v[:, 1] - y) < 0.16)
            x, _, z = v[near].mean(0) if near.any() else points[-1] if points else v[own].mean(0)
            points.append(np.array([x, y, z]))
        rows.append((row(points, "S%d_" % (k + 1)), count, low, middle))
    for k, sector in enumerate(rows):
        if sector:
            first, count, low, middle = sector
            off = np.abs((angle - middle + 180) % 360 - 180) / (360 / sectors)
            weight = np.clip(1 - off, 0, 1)
            give(first, count, (start - v[:, 1]) / max(start - low, 1e-6) * (count - 1), free, weight)
    for k, (points, reach) in enumerate(tails):
        long = np.linalg.norm(np.diff(curve(points, 60), axis=0), axis=1).sum()
        count = max(3, int(round(long / STEP)) + 1)
        line = curve(points, (count - 1) * 8)
        first = row(line[::8], "T%d_" % (k + 1))
        own = np.nonzero(chain == k)[0]
        near = np.argmin(np.linalg.norm(v[own][:, None] - line[None], axis=2), axis=1) / 8 if len(own) else np.zeros(0)
        share = np.zeros(len(v))
        share[own] = near
        give(first, count, share, chain == k, np.ones(len(v)))
    pull = np.column_stack([np.zeros(len(v))] + columns) if columns else np.zeros((len(v), 1))
    pull[:, 0] = np.clip(1 - pull[:, 1:].sum(1), 0, 1)
    best = np.argsort(-pull, axis=1)[:, :4]
    if best.shape[1] < 4:
        best = np.pad(best, ((0, 0), (0, 4 - best.shape[1])))
        weights = np.take_along_axis(pull, best, 1) * (np.arange(4) < pull.shape[1])
    else:
        weights = np.take_along_axis(pull, best, 1)
    weights = weights / weights.sum(1, keepdims=True)
    best[weights < 1e-6] = 0
    return joints, best, weights
