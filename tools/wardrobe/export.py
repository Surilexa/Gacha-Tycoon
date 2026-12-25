"""Builds every hairstyle and all clothes and packs them for Studio's 3D importer.

python3 tools/wardrobe/export.py

Writes assets/GG_Hair1.glb, assets/GG_Clothes1.glb and so on, each small enough for the importer, and src/shared/OutfitMeshes.luau, which tells
the game which meshes make up which piece and where they sit. first.luau lists the pieces of the first import. Those that were not made
again are still in use, and the others got new names for their meshes. Needs lune, numpy, scipy and Pillow."""
import glob
import os
import re
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path[:0] = [HERE, os.path.join(HERE, "..", "outfits")]
sys.dont_write_bytecode = True
import numpy as np

import build
import hair
import hair2
import kit
import rig

HAT_LINE = 0.4  # hair above this height, from the middle of the head, is a mesh of its own, because hats press it flat
MOST = 20000  # triangles that the importer takes in one mesh
STYLES = hair.ALL + hair2.ALL
ROOM = 17.5e6  # bytes in one file
CORNER = {"UpperTorso": (0, -1.4), "LowerTorso": (0, -2.4), "UpperArm": (1.5, -1.1), "LowerArm": (1.5, -1.95), "Hand": (1.5, -2.55), "UpperLeg": (0.5, -3.05), "LowerLeg": (0.5, -3.9), "Foot": (0.5, -4.6)}


def cut(mesh, keep, name):
    """The triangles of a mesh that are kept, as a mesh of their own."""
    used, f = np.unique(mesh["f"][keep], return_inverse=True)
    return dict(mesh, name=name, f=f.reshape(-1, 3), **{key: mesh[key][used] for key in ("v", "n", "uv", "shade", "chain", "pulls", "weights") if key in mesh})


def hairstyle(style):
    whole = kit.finish([style()], limit=1024)[0]
    whole["joints"], whole["pulls"], whole["weights"] = rig.bones(whole["v"], whole["tails"], whole["chain"])
    corners = whole["f"]
    still = (whole["weights"] * (whole["pulls"] == 0)).sum(1) > 0.999
    top = (whole["v"][corners][:, :, 1].mean(1) > HAT_LINE) & (whole["chain"][corners] < 0).all(1) & still[corners].all(1)
    name = whole["name"]
    parts = [cut(whole, ~top, name), cut(whole, top, name + "__Top")]
    del parts[1]["joints"]
    if len(whole["joints"]) == 1:
        del parts[0]["joints"]
    result = []
    for part in parts:  # what is too much for one mesh comes in two, front and back
        if len(part["f"]) > MOST:
            z = part["v"][part["f"]][:, :, 2].mean(1)
            behind = z > np.median(z)
            result += [cut(part, ~behind, part["name"]), cut(part, behind, part["name"] + ("" if part["name"].endswith("__Top") else "__") + "Back")]
        else:
            result.append(part)
    return result


def clothes(job):
    return build.build(*job)


def make(job):
    kind, value = job
    meshes = hairstyle(STYLES[value]) if kind == "hair" else clothes(value)
    return packed(meshes)


def packed(meshes):
    """The bytes this piece takes in a file, about, and its meshes."""
    import io
    png = io.BytesIO()
    meshes[0]["atlas"].save(png, "PNG", optimize=False)
    return len(png.getvalue()) + sum(len(m["v"]) * (52 if "joints" in m else 36) + m["f"].size * 2 for m in meshes), meshes


def marker(name, at):
    m = kit.Mesh(name)
    m.egg((0.4, 0.4, 0.4), (0, 0, 0), m.flat("808080"), n=3)
    return dict(kit.finish([m], 0)[0], at=np.array(at, float))


def vector(v):
    return "Vector3.new(%s)" % ", ".join("%g" % (round(float(x), 4) + 0.0) for x in v)


def listed(mesh):
    corners = mesh["v"][np.unique(mesh["f"])]  # the importer goes by the triangles, not by corners that none of them uses
    low, high = corners.min(0), corners.max(0)
    assert len(mesh["f"]) <= MOST, (mesh["name"], len(mesh["f"]))
    fields = ['Mesh = "%s"' % mesh["name"], "Middle = " + vector((low + high) / 2), "Size = " + vector(high - low)]
    if "__Top" in mesh["name"]:
        fields.append("Top = true")
    if mesh.get("part"):
        fields.append('Part = "%s"' % mesh["part"])
        if mesh["side"]:
            fields.append('Side = "%s"' % mesh["side"])
        if mesh.get("covers"):
            fields.append("Covers = true")
    return "\t\t{ %s },\n" % ", ".join(fields)


def main():
    with open(os.path.join(HERE, "first.luau")) as file:
        first = dict(re.findall(r"^\t(\w+) = \{\n(.*?)^\t\},\n", file.read(), re.S | re.M))
    designs = build.designs(*sorted(name[:-5] for name in map(os.path.basename, glob.glob(os.path.join(HERE, "Shelf*.luau")))))
    jobs = [("hair", index) for index in range(len(STYLES))] + [("clothes", item) for item in designs.items()]
    with Pool(4) as pool:
        pieces = pool.map(make, jobs, chunksize=1)
    lines, files = {}, []
    for (kind, _), (size, meshes) in zip(jobs, pieces):
        name = meshes[0]["name"].split("__")[0]
        if name in first:  # a new name, so that the game can tell it from the first one
            for m in meshes:
                m["name"] = name + "2" + m["name"][len(name):]
        lines[name] = "\t%s = {\n%s\t},\n" % (name, "".join(listed(m) for m in meshes))
        title = "GG_Hair" if kind == "hair" else "GG_Clothes"
        spot = next((file for file in files if file[0] == title and file[1] + size < ROOM), None)
        if not spot:
            spot = [title, 0, [], 0]
            files.append(spot)
        spot[1] += size
        spot[3] += 1
        for m in meshes:
            side = -1 if m.get("side") == "Left" else 1
            x, y = CORNER.get(m.get("part"), (0, 0))
            m["at"] = np.array([(spot[3] - 1) % 9 * 6.0 + x * side, (spot[3] - 1) // 9 * -7.0 + y, 0])
            spot[2].append(m)
    marks = [marker("GG_Middle", (-6, 0, 0)), marker("GG_Right", (-4, 0, 0)), marker("GG_Up", (-6, 2, 0))]
    for old in glob.glob(os.path.join(ROOT, "assets", "GG_Hair[0-9].glb")) + glob.glob(os.path.join(ROOT, "assets", "GG_Clothes[0-9].glb")):
        os.remove(old)
    count = {}
    for title, _, meshes, many in files:
        count[title] = count.get(title, 0) + 1
        path = os.path.join(ROOT, "assets", "%s%d.glb" % (title, count[title]))
        kit.write(path, meshes + marks)
        print(os.path.basename(path), many, "pieces,", len(meshes), "meshes, %.1f MB" % (os.path.getsize(path) / 1e6))
    for name, block in first.items():
        if name not in lines:
            lines[name] = "\t%s = {\n%s\t},\n" % (name, block)
    with open(os.path.join(ROOT, "src", "shared", "OutfitMeshes.luau"), "w") as file:
        file.write("-- Made by tools/wardrobe/export.py together with the files assets/GG_Hair1.glb and so on. Do not change it by hand.\n"
            "-- The meshes of every hairstyle and piece of clothing. Middle and Size are in studs, measured from the middle of Part, or from the spot\n"
            "-- of the slot (see OutfitModels) when there is none. One without a Side fits both. Covers means that the body part is not seen, and Top is\n"
            "-- what goes under hats.\n"
            "return {\n" + "".join(lines[name] for name in sorted(lines)) + "}\n")
    meshes = [m for file in files for m in file[2]]
    print(len(pieces), "pieces,", len(meshes), "meshes,", sum(len(m["f"]) for m in meshes), "triangles, most in one:", max(len(m["f"]) for m in meshes))


if __name__ == "__main__":
    main()
