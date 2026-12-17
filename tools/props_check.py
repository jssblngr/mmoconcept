"""Check the prop shelf: python3 tools/props_check.py

Standard library only, so it runs anywhere without Blender or Godot. Verifies
that game/props/props.json and the files agree, that every GLB holds one
material and the recorded triangle count, that textures stay within budget,
that footprints are sane, that provenance is recorded, and that no game scene
refers to the shelf. Exits non-zero on any failure.
"""
import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROPS = ROOT / "game/props"
SOURCES = ROOT / "tools/props_sources.json"
FOLDER_BUDGET = 25 * 1024 * 1024
MAX_TRIS = 8000            # trees and large rock faces
MAX_TRIS_SMALL = 3500      # anything under LARGE metres across
LARGE = 2.5
MAX_TEXTURE = 1024

errors, notes = [], []


def fail(message):
    errors.append(message)


def res(path):
    assert path.startswith("res://")
    return ROOT / "game" / path[len("res://"):]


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


def check_entry(entry, seen_files):
    pid = entry.get("id", "?")
    for key in ("id", "path", "category", "footprint", "walk_through", "triangles", "texture", "bytes",
                "source", "authors", "licence", "modifications", "size"):
        if key not in entry:
            fail(f"{pid}: manifest entry lacks '{key}'")
            return
    glb = res(entry["path"])
    if not glb.exists():
        fail(f"{pid}: {entry['path']} is missing")
        return
    seen_files.add(glb)
    if glb.parent.name != entry["category"]:
        fail(f"{pid}: file is not in the '{entry['category']}' folder")
    if not Path(str(glb) + ".import").exists():
        fail(f"{pid}: {glb.name}.import is missing (open the project in Godot once and commit it)")
    try:
        doc = read_glb(glb)
    except (ValueError, struct.error) as error:
        fail(f"{pid}: {glb.name}: {error}")
        return
    if len(doc.get("materials", [])) != 1:
        fail(f"{pid}: {len(doc.get('materials', []))} materials, expected one")
    tris = triangles(doc)
    if tris != entry["triangles"]:
        fail(f"{pid}: GLB has {tris} triangles, manifest says {entry['triangles']}")
    largest = max(entry["size"])
    limit = MAX_TRIS if largest >= LARGE else MAX_TRIS_SMALL
    if tris > limit:
        fail(f"{pid}: {tris} triangles is over the {limit} budget for a {largest:.1f} m prop")
    total = glb.stat().st_size
    listed = {res(t) for t in entry.get("textures", [])}
    for image in doc.get("images", []):
        if "uri" not in image:
            fail(f"{pid}: an embedded image would be extracted again by Godot; keep textures beside the GLB")
            continue
        tex = glb.parent / image["uri"]
        if not tex.exists():
            fail(f"{pid}: texture {image['uri']} is missing")
            continue
        seen_files.add(tex)
        if tex not in listed:
            fail(f"{pid}: texture {tex.name} is not listed in the manifest")
        if not Path(str(tex) + ".import").exists():
            fail(f"{pid}: {tex.name}.import is missing")
        try:
            w, h = webp_size(tex)
        except ValueError as error:
            fail(f"{pid}: {tex.name}: {error}")
            continue
        if max(w, h) > MAX_TEXTURE or w & (w - 1) or h & (h - 1):
            fail(f"{pid}: {tex.name} is {w}x{h}; textures must be a power of two up to {MAX_TEXTURE}")
        total += tex.stat().st_size
    if total != entry["bytes"]:
        fail(f"{pid}: files total {total} bytes, manifest says {entry['bytes']}")
    circles = entry["footprint"]
    if not circles:
        fail(f"{pid}: empty footprint")
    half_x, half_z = entry["size"][0] / 2, entry["size"][2] / 2
    for c in circles:
        if not (.02 <= c["r"] <= 6):
            fail(f"{pid}: footprint radius {c['r']} m is not plausible")
        if abs(c["x"]) > half_x + .05 or abs(c["z"]) > half_z + .05:
            fail(f"{pid}: footprint circle at ({c['x']}, {c['z']}) lies outside the prop")
    if not isinstance(entry["walk_through"], bool):
        fail(f"{pid}: walk_through must be true or false")
    if entry["licence"] != "CC0 1.0":
        fail(f"{pid}: licence is '{entry['licence']}', the shelf takes CC0 1.0 only")
    if not entry["source"].startswith("https://polyhaven.com/a/") or not entry["authors"]:
        fail(f"{pid}: source URL or authors missing")
    if not entry["modifications"]:
        fail(f"{pid}: modifications are not recorded")
    return tris


def main():
    manifest = json.loads((PROPS / "props.json").read_text())
    sources = json.loads(SOURCES.read_text())
    entries = manifest["props"]
    ids = [e.get("id") for e in entries]
    for dup in {i for i in ids if ids.count(i) > 1}:
        fail(f"duplicate id {dup}")
    seen = set()
    tris = [t for t in (check_entry(e, seen) for e in entries) if t]
    for path in sorted(PROPS.rglob("*")):
        if path.suffix in (".glb", ".webp") and path not in seen:
            fail(f"{path.relative_to(ROOT)} is not in the manifest")
    names = [p["name"] for p in sources["props"]]
    if sorted(names) != sorted(ids):
        fail("tools/props_sources.json and game/props/props.json list different props")
    for asset_id, asset in sources["assets"].items():
        if asset.get("licence") != "CC0 1.0":
            fail(f"source {asset_id} is not recorded as CC0 1.0")
        for rel, f in asset["files"].items():
            if not re.fullmatch(r"[0-9a-f]{64}", f.get("sha256", "")):
                fail(f"source {asset_id}/{rel} has no SHA-256")
    for p in sources["props"]:
        if p["asset"] not in sources["assets"]:
            fail(f"{p['name']}: asset {p['asset']} is not pinned")
    # The shelf is a viewer only. No game scene or script may refer to it.
    for path in (ROOT / "game").rglob("*"):
        if path.suffix in (".gd", ".tscn", ".tres", ".godot") and PROPS not in path.parents:
            if "props/shelf" in path.read_text(errors="ignore"):
                fail(f"{path.relative_to(ROOT)} refers to the prop shelf")
    folder = sum(p.stat().st_size for p in PROPS.rglob("*") if p.is_file())
    if folder > FOLDER_BUDGET:
        fail(f"game/props is {folder / 1e6:.1f} MB, over the 25 MB budget")
    if tris:
        print(f"{len(entries)} props, {min(tris)} to {max(tris)} triangles, "
              f"game/props {folder:,} bytes ({folder / 1024 / 1024:.1f} MiB)")
    for e in errors:
        print("FAIL", e)
    if errors:
        sys.exit(1)
    print("prop shelf OK")


if __name__ == "__main__":
    main()
