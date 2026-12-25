import math
import numpy as np
import kit
import rig
import wear


def sides(mesh):
    """Which sides of the body a mesh is worn on: 1 for the right and -1 for the left."""
    part = mesh.get("part")
    if not part or not wear.AXIS[part]:
        return [1]
    own = mesh["name"].partition("__")[2]
    return [1] if own.startswith("Right") else [-1] if own.startswith("Left") else [1, -1]


def finish(piece):
    """The meshes of a piece, each measured from the middle of its body part as far as height goes, and from the middle of the limb."""
    if not isinstance(piece, wear.Piece):
        return [dict(m, part="") for m in kit.finish([piece] if not isinstance(piece, list) else piece, limit=None)]
    results = []
    groups = kit.share(list(piece.meshes.values()))
    for group in groups:
        for m, r in zip(group, kit.finish(group)):
            part = m.part
            r["part"] = part
            if part in piece.covers:
                r["covers"] = [part]
            if part:
                r["v"] = r["v"] - np.array([wear.AXIS[part], wear.CENTER[part][1], 0])
            if getattr(piece, "plain", False):
                r["atlas"] = None
            if part in piece.swing or r["tails"]:
                shift = np.array([0, wear.CENTER[part][1], 0]) if part else np.zeros(3)
                r["joints"], r["pulls"], r["weights"] = rig.bones(r["v"], [(p - shift, 0) for p, _ in r["tails"]], r["chain"], piece.swing.get(part, -99) - shift[1])
            results.append(r)
            if part in piece.mirrored and m.name.partition("__")[2].startswith("Right"):
                other = dict(r, name=r["name"].replace("__Right", "__Left"), v=r["v"] * [-1, 1, 1], n=r["n"] * [-1, 1, 1], f=r["f"][:, ::-1])
                results.append(other)
    return results
