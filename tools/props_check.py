"""Check the Poly Haven workshop props: python3 tools/props_check.py

Standard library only, so it runs anywhere without Blender or Godot. For
every prop in tools/props_sources.json it checks the model and texture in
game/art/props/<group>/ (present, imported, the recorded SHA-256, one
material, the recorded triangle count, within budget, power-of-two
textures), the workshop scene game/props/<group>/<name>.tscn (a world/prop.gd
prop holding that model, Walk Through as recorded, measured footprints drawn
where asked) and its entry in game/props/props.json (filled in by the game,
with source naming the asset, its authors and Poly Haven page, and licence
CC0 1.0). It also checks that no stray model sits in game/art/props, that
every source is pinned and CC0, and that no scene refers to the shelf
viewer. Exits non-zero on any failure.
"""
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
MODELS = GAME / "art/props"
SCENES = GAME / "props"
SOURCES = ROOT / "tools/props_sources.json"
FOLDER_BUDGET = 25 * 1024 * 1024
MAX_TRIS = 8000            # large rock faces and coast pieces
MAX_TRIS_SMALL = 3500      # anything under LARGE metres across
LARGE = 2.5
MAX_TEXTURE = 1024

errors, notes = [], []


def fail(message):
    errors.append(message)


def read_glb(path):
    data = path.read_bytes()
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2 or length != len(data):
        raise ValueError("not a glTF 2 binary")
    size, kind = struct.unpack_from("<I4s", data, 12)
    if kind != b"JSON":
        raise ValueError("first chunk is not JSON")
    return json.loads(data[20:20 + size])


def webp_size(path):
    data = path.read_bytes()[:40]
    if data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        raise ValueError("not a WebP file")
    chunk = data[12:16]
    if chunk == b"VP8 ":
        w, h = struct.unpack_from("<HH", data, 26)
        return w & 0x3FFF, h & 0x3FFF
    if chunk == b"VP8L":
        b = data[21:25]
        w = 1 + (((b[1] & 0x3F) << 8) | b[0])
        h = 1 + (((b[3] & 0x0F) << 10) | (b[2] << 2) | ((b[1] & 0xC0) >> 6))
        return w, h
    if chunk == b"VP8X":
        w = 1 + int.from_bytes(data[24:27], "little")
        h = 1 + int.from_bytes(data[27:30], "little")
        return w, h
    raise ValueError("unknown WebP chunk")


def triangles(doc):
    total = 0
    for mesh in doc.get("meshes", []):
        for prim in mesh["primitives"]:
            if prim.get("mode", 4) != 4:
                raise ValueError("non-triangle primitive")
            accessor = doc["accessors"][prim["indices"]] if "indices" in prim else doc["accessors"][prim["attributes"]["POSITION"]]
            total += accessor["count"] // 3
    return total


def check_prop(prop, assets, listed, seen_files):
    name, group = prop["name"], prop["group"]
    pid = f"{group}/{name}"
    built = prop.get("built")
    if not built:
        fail(f"{pid}: no build is recorded; run tools/props.py build {name}")
        return None
    glb = MODELS / group / f"{name}.glb"
    if not glb.exists():
        fail(f"{pid}: {glb.relative_to(ROOT)} is missing")
        return None
    for f, digest in built["files"].items():
        path = glb.parent / f
        seen_files.add(path)
        if not path.exists():
            fail(f"{pid}: {path.relative_to(ROOT)} is missing")
            continue
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            fail(f"{pid}: {f} does not match the SHA-256 recorded in tools/props_sources.json")
        if not Path(str(path) + ".import").exists():
            fail(f"{pid}: {f}.import is missing (open the project in Godot once and commit it)")
    try:
        doc = read_glb(glb)
    except (ValueError, struct.error) as error:
        fail(f"{pid}: {glb.name}: {error}")
        return None
    if len(doc.get("materials", [])) != 1:
        fail(f"{pid}: {len(doc.get('materials', []))} materials, expected one")
    tris = triangles(doc)
    if tris != built["triangles"]:
        fail(f"{pid}: GLB has {tris} triangles, tools/props_sources.json says {built['triangles']}")
    largest = max(built["size"])
    limit = MAX_TRIS if largest >= LARGE else MAX_TRIS_SMALL
    if tris > limit:
        fail(f"{pid}: {tris} triangles is over the {limit} budget for a {largest:.1f} m prop")
    total = glb.stat().st_size
    for image in doc.get("images", []):
        if "uri" not in image:
            fail(f"{pid}: an embedded image would be extracted again by Godot; keep textures beside the GLB")
            continue
        tex = glb.parent / image["uri"]
        if image["uri"] not in built["files"]:
            fail(f"{pid}: texture {image['uri']} is not recorded")
        if not tex.exists():
            continue
        try:
            w, h = webp_size(tex)
        except ValueError as error:
            fail(f"{pid}: {tex.name}: {error}")
            continue
        if max(w, h) > MAX_TEXTURE or w & (w - 1) or h & (h - 1):
            fail(f"{pid}: {tex.name} is {w}x{h}; textures must be a power of two up to {MAX_TEXTURE}")
        total += tex.stat().st_size
    if total != built["bytes"]:
        fail(f"{pid}: files total {total} bytes, tools/props_sources.json says {built['bytes']}")
    if not built.get("modifications"):
        fail(f"{pid}: modifications are not recorded")
    # The workshop scene.
    scene = SCENES / group / f"{name}.tscn"
    if not scene.exists():
        fail(f"{pid}: {scene.relative_to(ROOT)} is missing; run python3 tools/props.py workshop")
    else:
        text = scene.read_text()
        if 'path="res://world/prop.gd"' not in text:
            fail(f"{pid}: {scene.name} is not a world/prop.gd prop")
        if f'path="res://art/props/{group}/{name}.glb"' not in text:
            fail(f"{pid}: {scene.name} does not hold art/props/{group}/{name}.glb")
        if ("walk_through = true" in text) != bool(prop.get("walk_through", False)):
            fail(f"{pid}: Walk Through in {scene.name} differs from tools/props_sources.json")
        if prop.get("footprint") == "measured" and 'path="res://world/markers/footprint.tscn"' not in text:
            fail(f"{pid}: {scene.name} should draw the measured footprint")
    # Its line in the workshop's prop list.
    entry = listed.get(f"props/{group}/{name}.tscn")
    if not entry:
        fail(f"{pid}: not in game/props/props.json; run python3 tools/props.py workshop")
        return tris
    asset = assets[prop["asset"]]
    if entry.get("triangles") != tris:
        fail(f"{pid}: props.json says {entry.get('triangles')} triangles, the model has {tris}")
    if entry.get("walk_through") != bool(prop.get("walk_through", False)):
        fail(f"{pid}: props.json walk_through differs from tools/props_sources.json")
    if not entry.get("walk_through") and not entry.get("footprint"):
        fail(f"{pid}: blocks movement but has no footprint")
    if prop.get("footprint") == "measured":
        got = [(c["x"], c["z"], c["r"]) for c in entry.get("footprint", [])]
        want = [(c["x"], c["z"], c["r"]) for c in built["shelf_footprint"]]
        if got != want:
            fail(f"{pid}: props.json footprint {got} is not the measured {want}")
    for c in entry.get("footprint", []):
        if not (.02 <= c["r"] <= 6):
            fail(f"{pid}: footprint radius {c['r']} m is not plausible")
    source, licence = entry.get("source", ""), entry.get("licence", "")
    if asset["page"] not in source or not all(a in source for a in asset["authors"]):
        fail(f"{pid}: props.json source should name {asset['name']}, its authors and {asset['page']}")
    if "CC0 1.0" not in licence:
        fail(f"{pid}: props.json licence should say CC0 1.0")
    return tris


def main():
    sources = json.loads(SOURCES.read_text())
    manifest = json.loads((SCENES / "props.json").read_text())
    listed = {e.get("path"): e for e in manifest.get("props", [])}
    names = [p["name"] for p in sources["props"]]
    for dup in {n for n in names if names.count(n) > 1}:
        fail(f"duplicate prop name {dup}")
    seen = set()
    tris = [t for t in (check_prop(p, sources["assets"], listed, seen) for p in sources["props"]) if t]
    # Grown here rather than fetched (tools/flora/trees.py): no source to match.
    seen |= {MODELS / e["path"].removeprefix("props/").replace(".tscn", ".glb")
             for e in listed.values() if "tools/flora/" in e.get("source", "")}
    for path in sorted(MODELS.rglob("*")):
        if path.suffix in (".glb", ".gltf", ".webp", ".png", ".jpg") and path not in seen:
            fail(f"{path.relative_to(ROOT)} is not recorded in tools/props_sources.json")
    for path in sorted(SCENES.rglob("*")):
        if path.suffix in (".glb", ".gltf"):
            fail(f"{path.relative_to(ROOT)}: models belong in game/art/props; the workshop lists every model "
                 "under game/props as a prop of its own")
    for asset_id, asset in sources["assets"].items():
        if asset.get("licence") != "CC0 1.0":
            fail(f"source {asset_id} is not recorded as CC0 1.0")
        for rel, f in asset["files"].items():
            if not re.fullmatch(r"[0-9a-f]{64}", f.get("sha256", "")):
                fail(f"source {asset_id}/{rel} has no SHA-256")
    for p in sources["props"]:
        if p["asset"] not in sources["assets"]:
            fail(f"{p['name']}: asset {p['asset']} is not pinned")
    # The shelf is a viewer only. No game scene or script may refer to it
    # (the render script in game/tests may).
    for path in GAME.rglob("*"):
        if path.suffix in (".gd", ".tscn", ".tres", ".godot") and ".godot" not in path.parts \
                and "tests" not in path.relative_to(GAME).parts and not path.name.startswith("_shelf."):
            if "props/_shelf" in path.read_text(errors="ignore"):
                fail(f"{path.relative_to(ROOT)} refers to the prop shelf viewer")
    folder = sum(p.stat().st_size for p in MODELS.rglob("*") if p.is_file())
    if folder > FOLDER_BUDGET:
        fail(f"game/art/props is {folder / 1e6:.1f} MB, over the 25 MB budget")
    if tris:
        print(f"{len(sources['props'])} props, {min(tris)} to {max(tris)} triangles, "
              f"game/art/props {folder:,} bytes ({folder / 1024 / 1024:.1f} MiB)")
    for e in errors:
        print("FAIL", e)
    if errors:
        sys.exit(1)
    print("workshop props OK")


if __name__ == "__main__":
    main()
