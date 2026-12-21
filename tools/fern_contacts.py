"""Bake hand clearances in mm with Blender's BVH. Run from the repository root.

blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py
"""
import sys
import json
import struct
from pathlib import Path

import numpy as np
from mathutils import Quaternion
from mathutils.bvhtree import BVHTree

ART = Path("game/art/character")
PROFILES = json.loads((ART / "fern_grips.json").read_text())
DIGITS = ["Thumb", "Index", "Middle", "Ring", "Little"]
BEND = PROFILES["rotations"]
# The layered wrist guards and webbing overlap skin by design. Check these
# against both props with the exact stops used in play, without rebaking Fern.
variant = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "fern"
assert variant in ("fern", "tide", "zo", "thoom", "cairn", "ripple")
RAW = (ART / (variant + ".glb")).read_bytes()
LENGTH = struct.unpack_from("<I", RAW, 12)[0]
GLTF = json.loads(RAW[20:20 + LENGTH])


def array(index, source=GLTF, raw=RAW, length=LENGTH):
    """Read the tightly packed accessors in Fern's export."""
    a = source["accessors"][index]
    view = source["bufferViews"][a["bufferView"]]
    assert "byteStride" not in view
    start = 28 + length + view.get("byteOffset", 0) + a.get("byteOffset", 0)
    dtype = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
    size = {"VEC3": 3, "VEC4": 4, "MAT4": 16, "SCALAR": 1}[a["type"]]
    return np.frombuffer(raw, dtype, a["count"] * size, start).reshape(-1, size)


def mesh(name):
    return next(m for m in GLTF["meshes"] if m["name"] == name)["primitives"][0]


hands = mesh("Hands")
triangles = array(hands["indices"]).reshape(-1, 3)
vertices = array(hands["attributes"]["POSITION"]) * 1000
joints = array(hands["attributes"]["JOINTS_0"])
weights = array(hands["attributes"]["WEIGHTS_0"])
skin = GLTF["skins"][0]
names = [GLTF["nodes"][i]["name"] for i in skin["joints"]]
bind = array(skin["inverseBindMatrices"]).reshape(-1, 4, 4)
assert np.allclose(bind[:, :3, :3], np.eye(3))
rest = -1000 * bind[:, 3, :3]
identity = Quaternion()


def pose(amounts):
    """Forward kinematics in the wrist frame followed by four-weight skinning."""
    rotations = np.tile(np.eye(3), (len(names), 1, 1))
    origins = rest.copy()
    for side in "LR":
        for digit in DIGITS:
            parent = names.index("Hand" + side)
            for number in "123":
                name = digit + number + side
                i = names.index(name)
                x, y, z, w = BEND[name]
                q = identity.slerp(Quaternion((w, x, y, z)), amounts[digit + side])
                origins[i] = origins[parent] + rotations[parent] @ (rest[i] - rest[parent])
                rotations[i] = rotations[parent] @ np.array(q.to_matrix())
                parent = i
    relative = vertices[:, None, :] - rest[joints]
    posed = origins[joints] + np.einsum("vnij,vnj->vni", rotations[joints], relative)
    return (weights[:, :, None] * posed).sum(axis=1)


def tree(points, faces):
    return BVHTree.FromPolygons(points.tolist(), faces.tolist(), all_triangles=True)


def partition(side):
    # A triangle shared by two fingers constrains both.
    result = {}
    for group in DIGITS + ["Hand"]:
        indices = [i for i, name in enumerate(names) if name.startswith(group) and name.endswith(side)]
        mask = np.isin(joints[:, 0], indices)
        result[group] = triangles[mask[triangles].any(axis=1)]
    return result


def distances(points, faces, profile):
    centre = np.array(profile["centre_mm"])
    local = points - rest[names.index("Hand" + profile["side"])] - centre
    bvh = tree(local, faces)
    if profile["shape"] == "handle":
        # Sample along the actual leather between guard and pommel.
        start, stop = profile["span_mm"]
        return min(bvh.find_nearest((0, 0, z))[3] for z in range(start, stop + 1)), 1000
    radius, angle = profile["band_mm"], profile["tilt"]
    band = [(radius * np.sin(t), -radius * np.cos(t) * np.sin(angle),
             radius * np.cos(t) * np.cos(angle)) for t in np.linspace(0, 2 * np.pi, 97)]
    return bvh.find_nearest((0, 0, 0))[3], min(bvh.find_nearest(p)[3] for p in band)


def bake():
    output = {}
    groups = {side: partition(side) for side in "LR"}
    for item, spec in PROFILES["items"].items():
        output[item] = {key: [] for key in groups[spec["side"]]}
    for step in range(12, 101):
        points = pose({digit + side: step / 100 for digit in DIGITS for side in "LR"})
        full = tree(points, triangles)
        for i, j in full.overlap(full):
            if i < j and not set(triangles[i]).intersection(triangles[j]):
                raise ValueError(f"Hand self-intersection at {step}% between triangles {i}, {j}")
        for item, spec in PROFILES["items"].items():
            for digit, faces in groups[spec["side"]].items():
                gap, band = distances(points, faces, spec)
                output[item][digit].append([round(gap, 3), round(band, 3)])
    verify(output)
    (ART / "fern_contacts.json").write_text(json.dumps(output, separators=(",", ":")) + "\n")


def verify(output):
    """Validate the combined, independently stopped pose against the final props."""
    stops, show = {}, {}
    for name, groups in output.items():
        spec = PROFILES["items"][name]
        show[name] = 12
        for digit, samples in groups.items():
            valid = [i + 12 for i, (r, band) in enumerate(samples)
                     if r >= spec["radius_mm"] + spec["margin_mm"]
                     and band >= spec.get("wire_mm", 0) + spec["margin_mm"]]
            if not valid or (digit == "Hand" and valid[-1] != 100):
                raise ValueError(f"{name} has no safe fit for {digit}")
            end = start = valid[-1]
            while start - 1 in valid:
                start -= 1
            show[name] = max(show[name], start)
            stops[digit + spec["side"]] = end
        print(f"{name} appears at {show[name]}% curl")
    # Tide uses Fern’s sword and skeleton in the wardrobe.
    if variant == "tide":
        # The two human hand meshes must coincide in the same wrist frames.
        raw = (ART / "fern.glb").read_bytes()
        length = struct.unpack_from("<I", raw, 12)[0]
        source = json.loads(raw[20:20 + length])
        assert np.allclose(array(skin["inverseBindMatrices"]),
                           array(source["skins"][0]["inverseBindMatrices"], source, raw, length))
        sword = next(m for m in source["meshes"] if m["name"] == "Sword")["primitives"][0]
    else:
        raw, length, source = RAW, LENGTH, GLTF
        sword = mesh("Sword")
    blade = tree(array(sword["attributes"]["POSITION"], source, raw, length) * 1000,
                 array(sword["indices"], source, raw, length).reshape(-1, 3))
    orb = PROFILES["items"]["Moonstone"]
    for step in range(12, 101):
        points = pose({key: min(step, stop) / 100 for key, stop in stops.items()})
        hand = tree(points, triangles)
        for i, j in hand.overlap(hand) if variant == "fern" else ():
            if i < j and not set(triangles[i]).intersection(triangles[j]):
                raise ValueError(f"Fingers intersect at {step}%")
        if step >= show["Sword"] and hand.overlap(blade):
            raise ValueError(f"Sword cuts through the hand at {step}%")
        if step >= show["Moonstone"]:
            stone, band = distances(points, triangles, orb)
            if stone < orb["radius_mm"] or band < orb["wire_mm"]:
                raise ValueError(f"Moonstone cuts through the hand at {step}%")
    print(f"Checked 89 {variant} poses against both props")


if variant == "fern":
    bake()
else:
    verify(json.loads((ART / "fern_contacts.json").read_text()))
