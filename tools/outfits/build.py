"""Builds the hairstyles and outfit sets of the first import. tools/wardrobe/export.py makes the ones that came later.

python3 tools/outfits/build.py

Writes assets/GG_Hair.glb and assets/GG_Sets.glb, which are imported into the place with Studio's 3D importer, and tools/wardrobe/first.luau,
which lists the meshes that make up each piece and where they sit. export.py takes the pieces from there that were not made again.
Needs numpy, scipy and Pillow."""
import os
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(__file__))
sys.dont_write_bytecode = True
import numpy as np

import hair
import kit
import sets

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
HAT_LINE = 0.4  # hair above this height, from the middle of the head, is a mesh of its own, because hats cover it
MOST = 20000  # triangles that the importer takes in one mesh
# How big each body part usually is, and where it is from the middle of the head. Used to lay the pieces out in the file.
PARTS = {
    "UpperTorso": ((2, 1.6, 1), (0, -1.4, 0)), "LowerTorso": ((2, 0.4, 1), (0, -2.4, 0)), "UpperArm": ((1, 1.17, 1), (1.5, -1.1, 0)),
    "LowerArm": ((1, 1.05, 1), (1.5, -1.95, 0)), "Hand": ((1, 0.3, 1), (1.5, -2.55, 0)), "UpperLeg": ((1, 1.2, 1), (0.5, -3.05, 0)),
    "LowerLeg": ((1, 1.2, 1), (0.5, -3.9, 0)), "Foot": ((1, 0.3, 1), (0.5, -4.6, 0)),
}


def cut(mesh, keep, name):
    """The triangles of a mesh that are kept, as a mesh of their own."""
    f = mesh["f"][keep]
    used, f = np.unique(f, return_inverse=True)
    return dict(mesh, name=name, f=f.reshape(-1, 3), **{key: mesh[key][used] for key in ("v", "n", "uv", "shade")})


def build(name):
    if hasattr(sets, name):
        return kit.finish(getattr(sets, name)())
    whole = kit.finish([getattr(hair, name)()])[0]
    top = whole["v"][whole["f"]][:, :, 1].mean(1) > HAT_LINE
    return [cut(whole, ~top, whole["name"]), cut(whole, top, whole["name"] + "__Top")]


def marker(name, at):
    m = kit.Mesh(name)
    m.egg((0.4, 0.4, 0.4), (0, 0, 0), m.flat("808080"), n=3)
    return dict(kit.finish([m], 0)[0], at=np.array(at, float))


def vector(v):
    return "Vector3.new(%s)" % ", ".join("%g" % round(float(x), 4) for x in v)


def main():
    names = [f.__name__ for f in sets.ALL + hair.ALL]
    with Pool(4) as pool:
        pieces = pool.map(build, names, chunksize=1)
    lines, meshes = [], []
    for index, piece in enumerate(pieces):
        # Hair stands in rows of its own.
        place = index - len(sets.ALL) if index >= len(sets.ALL) else index
        entries = []
        for mesh in piece:
            low, high = mesh["v"].min(0), mesh["v"].max(0)
            assert len(mesh["f"]) <= MOST, (mesh["name"], len(mesh["f"]))
            part = mesh["name"].partition("__")[2]
            fields = ['Mesh = "%s"' % mesh["name"], "Middle = " + vector((low + high) / 2), "Size = " + vector(high - low)]
            if part == "Top":
                fields.append("Top = true")
            elif part:
                size = PARTS[part][0]
                fields.append('Part = "%s"' % part)
                # A body part inside a closed shell is not shown, so that it cannot poke through.
                if part != "UpperLeg" and low[1] < -size[1] / 2 + 0.06 and high[1] > size[1] / 2 - 0.06:
                    fields.append("Covers = true")
            entries.append("\t\t{ %s },\n" % ", ".join(fields))
            mesh["at"] = np.array([place % 11 * 6.0, place // 11 * -7.0, 0]) + PARTS.get(part, (0, (0, 0, 0)))[1]
            meshes.append(mesh)
        lines.append("\t%s = {\n%s\t},\n" % (piece[0]["name"].split("__")[0], "".join(entries)))
    marks = [marker("GG_Middle", (-6, 0, 0)), marker("GG_Right", (-4, 0, 0)), marker("GG_Up", (-6, 2, 0))]
    for file, own in (("GG_Hair.glb", True), ("GG_Sets.glb", False)):
        kit.write(os.path.join(ROOT, "assets", file), [m for m in meshes if m["name"].startswith("Hair_") == own] + marks)
    with open(os.path.join(ROOT, "tools", "wardrobe", "first.luau"), "w") as file:
        file.write("-- Made by tools/outfits/build.py together with assets/GG_Hair.glb and assets/GG_Sets.glb. Do not change it by hand.\n"
            "-- The meshes of every hairstyle and set piece. Middle and Size are in studs, measured from the middle of Part, or from the spot\n"
            "-- of the slot (see OutfitModels) when there is none. Covers means that the body part is not seen, and Top is what goes under hats.\n"
            "return {\n" + "".join(lines) + "}\n")
    print(len(pieces), "pieces,", len(meshes), "meshes,", sum(len(m["f"]) for m in meshes), "triangles, most in one:", max(len(m["f"]) for m in meshes))


if __name__ == "__main__":
    main()
