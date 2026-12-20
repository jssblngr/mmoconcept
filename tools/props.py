"""Workshop props from Poly Haven scans: small painterly runtime GLBs out.

The pinned list is tools/props_sources.json. Downloads go to a cache outside
the repository (PROPS_CACHE, default ~/.cache/mmoconcept-props) and are checked
against the recorded SHA-256 before use. Nothing downloaded enters Git.

  python3 tools/props.py fetch                 download and verify every pinned file
  python3 tools/props.py pin <asset id> ...    record a new Poly Haven asset (1k glTF)
  blender -b --factory-startup -P tools/props.py -- build [prop ids]
  python3 tools/props.py build [prop ids]      same, with the PyPI bpy module
  python3 tools/props.py workshop              register the props with the world workshop

build writes game/art/props/<group>/<name>.glb with its base-colour texture
beside it, and records what it built (triangles, texture size, bytes, SHA-256
of every file, footprint, changes in words) under "built" in
tools/props_sources.json. workshop then runs tools/props_workshop.gd in
Godot (godot on PATH, or GODOT=/path/to/godot): it writes a workshop scene
game/props/<group>/<name>.tscn for any prop that has none, writes source and
licence into game/props/props.json and lets the game fill in the rest.
Tested with Blender 4.5.18 (PyPI bpy), Python 3.11, NumPy 2 and Pillow 11+.
"""
import hashlib
import json
import math
import os
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "tools/props_sources.json"
OUT = ROOT / "game/art/props"
CACHE = Path(os.environ.get("PROPS_CACHE", Path.home() / ".cache/mmoconcept-props"))
API = "https://api.polyhaven.com"
AGENT = {"User-Agent": "mmoconcept-prop-shelf"}
LICENCE = "CC0 1.0"
LICENCE_URL = "https://polyhaven.com/license"


# ----------------------------------------------------------------- sources

def load_sources():
    return json.loads(SOURCES.read_text())


def save_sources(data):
    SOURCES.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n")


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60) as r:
        return json.load(r)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def download(url, dest):
    dest.parent.mkdir(parents=True, exist_ok=True)
    part = dest.with_suffix(dest.suffix + ".part")
    for attempt in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as r, open(part, "wb") as f:
                while block := r.read(1 << 20):
                    f.write(block)
            part.replace(dest)
            return
        except OSError as error:
            if attempt == 3:
                raise
            print("  retry", url, error)
            time.sleep(2 ** attempt)


def asset_dir(asset_id):
    return CACHE / asset_id


def resolve_kenney_url(slug):
    dl_id = f"assets/{slug}".encode().hex()
    headers = {"User-Agent": "Mozilla/5.0", "Referer": f"https://kenney.nl/assets/{slug}"}
    req = urllib.request.Request(f"https://kenney.nl/download-link/{dl_id}", headers=headers)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)["url"]


def fetch_asset(asset_id, asset):
    """Download every file of one asset into the cache and verify it."""
    for rel, entry in asset["files"].items():
        dest = asset_dir(asset_id) / rel
        if not dest.exists() or sha256(dest) != entry["sha256"]:
            print("  get", rel)
            url = resolve_kenney_url(asset["kenney_slug"]) if asset.get("kenney_slug") else entry["url"]
            download(url, dest)
        digest = sha256(dest)
        if digest != entry["sha256"]:
            raise SystemExit(f"{asset_id}/{rel}: SHA-256 {digest} does not match the pinned {entry['sha256']}")


def pin(asset_ids, resolution="1k"):
    data = load_sources()
    for asset_id in asset_ids:
        info = get_json(f"{API}/info/{asset_id}")
        files = get_json(f"{API}/files/{asset_id}")
        gltf = files["gltf"][resolution]["gltf"]
        entries = {Path(gltf["url"]).name: gltf}
        entries.update(gltf.get("include", {}))
        asset = {
            "name": info["name"],
            "page": f"https://polyhaven.com/a/{asset_id}",
            "authors": list(info["authors"].keys()),
            "licence": LICENCE,
            "resolution": resolution,
            "files": {},
        }
        for rel, entry in entries.items():
            dest = asset_dir(asset_id) / rel
            print(asset_id, rel, entry["size"])
            download(entry["url"], dest)
            asset["files"][rel] = {"url": entry["url"], "size": entry["size"], "sha256": sha256(dest)}
        data["assets"][asset_id] = asset
        save_sources(data)


def fetch(only=None):
    data = load_sources()
    wanted = {p["asset"] for p in data["props"] if not only or p["name"] in only}
    for asset_id in sorted(wanted):
        print(asset_id)
        fetch_asset(asset_id, data["assets"][asset_id])


# ------------------------------------------------------------------- grade
# Scans are greyer and noisier than the game. Each texture is softened, its
# luminance is normalised and pushed through a small palette ramp sampled from
# docs/art/clearing.png (warm slate, olive moss, sunlit gold, warm timber),
# then a share of the original colour is mixed back so pieces keep some life.
# Values are sRGB, NumPy only (Blender bundles NumPy; Pillow is not needed).

PRESETS = {
    # ramp: dark, mid, light for the main material; green: the same for moss,
    # lichen and leaves; keep: share of the original colour mixed back.
    # Pitched so a sunlit face lands near the meadow's brightness in Godot.
    "rock": {"ramp": ["1f1d19", "585044", "8f8471"], "green": ["26280f", "55511d", "8f8236"],
             "keep": .32, "detail": .55, "blur": 1.0, "contrast": 1.0, "green_from": -.03, "value": .86},
    "coast": {"ramp": ["1f1e1b", "58534b", "908a7d"], "green": ["212410", "484a1e", "746c33"],
              "keep": .30, "detail": .5, "blur": 1.2, "contrast": .95, "green_from": -.03, "value": .7},
    "sand": {"ramp": ["2b251c", "655745", "998968"], "green": ["282811", "514e20", "7a7139"],
             "keep": .30, "detail": .45, "blur": 1.2, "contrast": .9, "value": .85},
    "wood": {"ramp": ["1c130d", "4a3524", "7d6247"], "green": ["20220f", "45471c", "716931"],
             "keep": .40, "detail": .6, "blur": .8, "contrast": 1.0},
    "deadwood": {"ramp": ["1f1a15", "52473a", "877964"], "green": ["20230f", "48491d", "746c33"],
                 "keep": .32, "detail": .55, "blur": 1.0, "contrast": 1.0},
    "foliage": {"ramp": ["231d12", "57492b", "8c7a52"], "green": ["1d240d", "4a541b", "8c8838"],
                "keep": .2, "detail": .6, "blur": .6, "contrast": 1.0, "flowers": .75, "green_from": -.06},
    "conifer": {"ramp": ["19140e", "423525", "6c5a43"], "green": ["131a0b", "2e3513", "5c5f26"],
                "keep": .25, "detail": .6, "blur": .6, "contrast": 1.0, "green_from": -.06},
    "goods": {"ramp": ["1b140e", "4d3827", "826a51"], "green": ["20220f", "45471c", "716931"],
              "keep": .55, "detail": .7, "blur": .6, "contrast": 1.0},
    "building": {"ramp": ["211912", "5a4836", "948369"], "green": ["202510", "454c1e", "747236"],
                 "keep": .65, "detail": .75, "blur": .4, "contrast": 1.0, "value": .92},
    "marsh": {"ramp": ["1f1c14", "4e4631", "807452"], "green": ["1a220e", "3e491b", "6e7232"],
              "keep": .35, "detail": .65, "blur": .5, "contrast": 1.0, "green_from": -.05},
}


def hex_rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def blur(np, a, sigma):
    """Separable approximate Gaussian (three box passes), edge clamped."""
    if sigma <= 0:
        return a
    r = max(1, int(round(sigma * 0.85)))
    out = a.astype(np.float32)
    for axis in (0, 1):
        for _ in range(3):
            pad = [(0, 0)] * out.ndim
            pad[axis] = (r + 1, r)
            c = np.cumsum(np.pad(out, pad, mode="edge"), axis=axis)
            hi = np.take(c, range(2 * r + 1, c.shape[axis]), axis=axis)
            lo = np.take(c, range(0, c.shape[axis] - 2 * r - 1), axis=axis)
            out = (hi - lo) / (2 * r + 1)
    return out


def ramp(np, t, stops):
    s = np.array([hex_rgb(h) for h in stops], dtype=np.float32)
    t = np.clip(t, 0, 1)[..., None]
    low = s[0] + (s[1] - s[0]) * np.clip(t * 2, 0, 1)
    return np.where(t < .5, low, s[1] + (s[2] - s[1]) * np.clip(t * 2 - 1, 0, 1))


def grade(np, rgb, settings, mask=None):
    """rgb: HxWx3 sRGB floats. Returns the regraded image."""
    p = dict(PRESETS[settings.get("preset", "rock")])
    p.update({k: v for k, v in settings.items() if k != "preset"})
    scale = rgb.shape[0] / 512
    soft = blur(np, rgb, p["blur"] * scale)
    lum = soft @ np.array([.2126, .7152, .0722], dtype=np.float32)
    broad = blur(np, lum, 6 * scale)
    lum2 = broad + (lum - broad) * p["detail"]
    sample = lum2[mask > .5] if mask is not None and mask.any() else lum2
    lo, hi = np.percentile(sample, 2), np.percentile(sample, 98)
    t = (lum2 - lo) / max(hi - lo, 1e-3)
    t = .5 + (t - .5) * p["contrast"] + p.get("lift", 0)
    hue = blur(np, soft, 3 * scale)
    greenness = (hue[..., 1] - np.maximum(hue[..., 0], hue[..., 2])) / (hue.mean(-1) + .05)
    w = np.clip((greenness - p.get("green_from", .02)) / .13, 0, 1)[..., None]
    target = ramp(np, t, p["ramp"]) * (1 - w) + ramp(np, t, p["green"]) * w
    tl = target @ np.array([.2126, .7152, .0722], dtype=np.float32)
    matched = soft * (tl / np.maximum(lum, 1e-3))[..., None]
    out = target + (np.clip(matched, 0, 1) - target) * p["keep"]
    if p.get("flowers"):
        mx, mn = soft.max(-1), soft.min(-1)
        sat = (mx - mn) / np.maximum(mx, 1e-3)
        petal = np.clip((sat - .35) / .25, 0, 1) * np.clip((mx - .3) / .2, 0, 1) * (1 - w[..., 0])
        petal = blur(np, petal, scale)[..., None] * p["flowers"]
        out = out + (soft * .92 + .02 - out) * petal
    return np.clip(out * p.get("value", 1), 0, 1)


# ----------------------------------------------------------------- packing

def pack_glb(gltf_path, dest):
    """Binary GLB with the textures left beside it as .webp files.

    Godot extracts embedded images into separate files on import, which would
    store every texture twice. Referencing them instead lets Godot import each
    texture once, VRAM-compressed. Returns the texture paths written.
    """
    import shutil
    import struct
    doc = json.loads(gltf_path.read_text())
    (buffer,) = doc["buffers"]
    binary = (gltf_path.parent / buffer.pop("uri")).read_bytes()
    buffer["byteLength"] = len(binary)
    textures = []
    for image in doc.get("images", []):
        src = gltf_path.parent / image["uri"]
        target = dest.parent / src.name
        shutil.copyfile(src, target)
        image["uri"] = target.name
        textures.append(target)
    doc.get("asset", {}).pop("generator", None)
    doc["asset"]["generator"] = "mmoconcept tools/props.py (Blender glTF exporter)"
    body = json.dumps(doc, separators=(",", ":")).encode()
    body += b" " * (-len(body) % 4)
    binary += b"\0" * (-len(binary) % 4)
    total = 12 + 8 + len(body) + 8 + len(binary)
    with open(dest, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(body), b"JSON") + body)
        f.write(struct.pack("<I4s", len(binary), b"BIN\0") + binary)
    return textures


# ------------------------------------------------------------------- build
# Everything below needs Blender's bpy (either inside Blender or the PyPI module).

def build(only):
    import bpy
    import bmesh
    import numpy as np
    from mathutils import Matrix, Vector

    data = load_sources()
    build_dir = CACHE / "_build"
    build_dir.mkdir(parents=True, exist_ok=True)

    def reset():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 4
        scene.render.bake.margin = 6

    def tris_of(obj):
        return sum(len(p.vertices) - 2 for p in obj.data.polygons)

    def activate(objs, active):
        names = {o.name for o in objs}
        for o in bpy.context.scene.objects:
            o.select_set(o.name in names)
        bpy.context.view_layer.objects.active = active

    def verts(obj):
        co = np.empty(len(obj.data.vertices) * 3, dtype=np.float64)
        obj.data.vertices.foreach_get("co", co)
        return co.reshape(-1, 3)

    def image_path(img):
        return Path(bpy.path.abspath(img.filepath, library=img.library)).resolve()

    def pixels(img):
        a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
        img.pixels.foreach_get(a)
        return a.reshape(img.size[1], img.size[0], 4)

    def save_image(name, rgb, colorspace="sRGB"):
        h, w = rgb.shape[:2]
        img = bpy.data.images.new(name, w, h, alpha=False)
        img.colorspace_settings.name = colorspace
        rgba = np.concatenate([rgb, np.ones((h, w, 1), np.float32)], -1)
        img.pixels.foreach_set(rgba.astype(np.float32).ravel())
        path = build_dir / f"{name}.png"
        img.filepath_raw = str(path)
        img.file_format = "PNG"
        img.save()
        return img

    def principled(mat):
        return next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)

    def linked_image(mat, socket):
        bsdf = principled(mat)
        if not bsdf or not bsdf.inputs[socket].links:
            return None
        node = bsdf.inputs[socket].links[0].from_node
        seen = 0
        while node.type != "TEX_IMAGE" and seen < 6:
            ins = [i for i in node.inputs if i.links]
            if not ins:
                return None
            node = ins[-1].links[0].from_node if node.type != "NORMAL_MAP" else node.inputs["Color"].links[0].from_node
            seen += 1
        return node.image if node.type == "TEX_IMAGE" else None

    def arm_image(mat):
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image and "_arm" in n.image.name:
                return n.image
        return None

    def bake_ao_into_base(mat, strength):
        """Multiply the scan's ambient occlusion (ARM red) into its base colour before baking."""
        bsdf, arm = principled(mat), arm_image(mat)
        if not bsdf or not arm or not bsdf.inputs["Base Color"].links or strength <= 0:
            return False
        tree = mat.node_tree
        src = bsdf.inputs["Base Color"].links[0].from_socket
        arm_node = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and n.image == arm)
        split = tree.nodes.new("ShaderNodeSeparateColor")
        tree.links.new(arm_node.outputs["Color"], split.inputs["Color"])
        mix = tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = strength
        tree.links.new(src, mix.inputs["A"])
        tree.links.new(split.outputs["Red"], mix.inputs["B"])
        tree.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        return True

    def bake_image(low, kind, size, extrusion, colorspace):
        img = bpy.data.images.new(f"bake_{kind}", size, size, alpha=False)
        img.colorspace_settings.name = colorspace
        mat = low.data.materials[0]
        node = mat.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        mat.node_tree.nodes.active = node
        kwargs = dict(use_selected_to_active=True, cage_extrusion=extrusion, max_ray_distance=extrusion * 2.5,
                      margin=6, target="IMAGE_TEXTURES", use_clear=True)
        if kind == "base":
            bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, **kwargs)
        else:
            bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", **kwargs)
        mat.node_tree.nodes.remove(node)
        return pixels(img).copy()

    def islands(bm, faces):
        """Groups of faces joined by edges, limited to the given faces."""
        allowed = set(f.index for f in faces)
        seen, groups = set(), []
        for f in faces:
            if f.index in seen:
                continue
            stack, group = [f], []
            seen.add(f.index)
            while stack:
                g = stack.pop()
                group.append(g)
                for e in g.edges:
                    for h in e.link_faces:
                        if h.index in allowed and h.index not in seen:
                            seen.add(h.index)
                            stack.append(h)
            groups.append(group)
        return groups

    def thin(obj, settings, rng):
        """Saplings: keep a share of the needle sprigs and enlarge them into soft clumps."""
        names = [m.name for m in obj.data.materials]
        index = next(i for i, n in enumerate(names) if settings["material"] in n)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.faces.ensure_lookup_table()
        groups = islands(bm, [f for f in bm.faces if f.material_index == index])
        rng.shuffle(groups)
        groups.sort(key=len, reverse=True)
        big = groups[:int(len(groups) * settings.get("from_largest", 1.0))]
        rng.shuffle(big)
        keep = big[:max(1, int(len(groups) * settings["keep"]))]
        kept = set(f.index for g in keep for f in g)
        for g in keep:
            vs = {v for f in g for v in f.verts}
            c = sum((v.co for v in vs), Vector()) / len(vs)
            for v in vs:
                v.co = c + (v.co - c) * settings["grow"]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == index and f.index not in kept], context="FACES")
        bm.to_mesh(obj.data)
        bm.free()

    def decimate(obj, target):
        for _ in range(3):
            have = tris_of(obj)
            if have <= target * 1.04:
                break
            mod = obj.modifiers.new("decimate", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = max(target / have, 1e-4)
            mod.use_collapse_triangulate = True
            activate([obj], obj)
            bpy.ops.object.modifier_apply(modifier=mod.name)
        mod = obj.modifiers.new("tri", "TRIANGULATE")
        activate([obj], obj)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        # Imported custom split normals do not survive decimation; let Blender derive them.
        if obj.data.has_custom_normals:
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        for p in obj.data.polygons:
            p.use_smooth = True

    def footprint(co, walk_through):
        """Circles {x, z, r} in Godot metres (x right, z = -Blender y) at the base of the mesh."""
        height = co[:, 2].max()
        band = co[co[:, 2] <= max(.05, min(.45, .3 * height))][:, :2]
        if len(band) < 3:
            band = co[:, :2]
        centre = band.mean(0)
        d = band - centre
        evals, evecs = np.linalg.eigh(np.cov(d.T))
        major = evecs[:, 1]
        minor = evecs[:, 0]
        u, v = d @ major, d @ minor
        pct = 98 if walk_through else 92
        u_lo, u_hi = np.percentile(u, 100 - pct), np.percentile(u, pct)
        v_lo, v_hi = np.percentile(v, 100 - pct), np.percentile(v, pct)
        length, width = u_hi - u_lo, max(v_hi - v_lo, .02)
        n = 1 if length < 1.6 * width else min(5, int(math.ceil(length / width)))
        circles = []
        for i in range(n):
            a, b = u_lo + length * i / n, u_lo + length * (i + 1) / n
            sel = (u >= a) & (u <= b)
            if not sel.any():
                continue
            mid_u = (a + b) / 2
            mid_v = (np.percentile(v[sel], 100 - pct) + np.percentile(v[sel], pct)) / 2
            c = centre + major * mid_u + minor * mid_v
            dist = np.hypot(u[sel] - mid_u, v[sel] - mid_v)
            r = float(np.percentile(dist, pct))
            circles.append({"x": round(float(c[0]), 2), "z": round(float(-c[1]), 2), "r": round(max(r, .03), 2)})
        return circles

    def final_material(obj, base_img, normal_img, double_sided):
        mat = bpy.data.materials.new(obj.name)
        mat.use_nodes = True
        tree = mat.node_tree
        bsdf = principled(mat)
        bsdf.inputs["Roughness"].default_value = 1.0
        bsdf.inputs["Metallic"].default_value = 0.0
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = base_img
        tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if normal_img is not None:
            ntex = tree.nodes.new("ShaderNodeTexImage")
            ntex.image = normal_img
            nmap = tree.nodes.new("ShaderNodeNormalMap")
            tree.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
            tree.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
        mat.use_backface_culling = not double_sided
        obj.data.materials.clear()
        obj.data.materials.append(mat)

    def bake_self(obj, kind, size, colorspace):
        """Bake DIFFUSE color or AO directly on obj (preserving all its materials)."""
        img = bpy.data.images.new(f"bake_self_{kind}", size, size, alpha=False)
        img.colorspace_settings.name = colorspace
        added = []
        for mat in obj.data.materials:
            if mat and mat.use_nodes:
                node = mat.node_tree.nodes.new("ShaderNodeTexImage")
                node.image = img
                mat.node_tree.nodes.active = node
                added.append((mat, node))
        activate([obj], obj)
        kwargs = dict(use_selected_to_active=False, margin=6, target="IMAGE_TEXTURES", use_clear=True)
        if kind == "base":
            bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, **kwargs)
        else:
            old_samples = bpy.context.scene.cycles.samples
            bpy.context.scene.cycles.samples = 16
            bpy.ops.object.bake(type="AO", **kwargs)
            bpy.context.scene.cycles.samples = old_samples
        for mat, node in added:
            mat.node_tree.nodes.remove(node)
        return pixels(img).copy()

    def resolve_source_gltf(prop, asset):
        adir = asset_dir(prop["asset"])
        if prop.get("zip_member"):
            import zipfile
            zfile = next(adir.glob("*.zip"))
            member = prop["zip_member"]
            parent_dir = str(Path(member).parent)
            out_dir = build_dir / "_unzip" / prop["asset"]
            out_dir.mkdir(parents=True, exist_ok=True)
            extracted = out_dir / Path(member).name
            with zipfile.ZipFile(zfile) as z:
                extracted.write_bytes(z.read(member))
                tex_prefix = f"{parent_dir}/Textures/"
                for name_in_zip in z.namelist():
                    if name_in_zip.startswith(tex_prefix) and not name_in_zip.endswith("/"):
                        tex_out = out_dir / "Textures" / Path(name_in_zip).name
                        tex_out.parent.mkdir(parents=True, exist_ok=True)
                        if not tex_out.exists():
                            tex_out.write_bytes(z.read(name_in_zip))
            return extracted
        if prop.get("source_file"):
            return adir / prop["source_file"]
        return next(adir.glob("*.gltf"))

    def build_one(prop, asset):
        name, group = prop["name"], prop["group"]
        method = prop.get("method", "bake")
        rng = __import__("random").Random(prop.get("seed", 7))
        reset()
        gltf = resolve_source_gltf(prop, asset)
        bpy.ops.import_scene.gltf(filepath=str(gltf))
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        source_tris = 0
        placed = []
        layout = prop.get("layout") or [[w, 0, 0, 0, 1] for w in prop.get("objects", [])] or None
        for o in meshes:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
        if layout:
            for obj_name, x, y, turn, scale in layout:
                src = next(o for o in meshes if o.name == obj_name or o.name.startswith(obj_name))
                o = src.copy()
                o.data = src.data.copy()
                bpy.context.collection.objects.link(o)
                if prop.get("layout"):
                    o.data.transform(o.matrix_world)
                    o.matrix_world = Matrix.Identity(4)
                    co = verts(o)
                    o.data.transform(Matrix.Translation((-(co[:, 0].min() + co[:, 0].max()) / 2,
                                                         -(co[:, 1].min() + co[:, 1].max()) / 2, -co[:, 2].min())))
                    o.matrix_world = (Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
                                      @ Matrix.Scale(scale, 4))
                placed.append(o)
                source_tris += tris_of(src)
        else:
            for o in meshes:
                o2 = o.copy()
                bpy.context.collection.objects.link(o2)
                placed.append(o2)
                source_tris += tris_of(o)
        for o in list(bpy.data.objects):
            if o not in placed:
                bpy.data.objects.remove(o, do_unlink=True)
        activate(placed, placed[0])
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(placed) > 1:
            bpy.ops.object.join()
        high = bpy.context.view_layer.objects.active
        high.name = name + "_high"
        if prop.get("turn"):
            high.data.transform(Matrix.Rotation(math.radians(prop["turn"]), 4, "Z"))
        if prop.get("scale"):
            high.data.transform(Matrix.Scale(float(prop["scale"]), 4))
        co = verts(high)
        ground = prop.get("ground", float(co[:, 2].min()))
        cx, cy = (co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2
        high.data.transform(Matrix.Translation((-cx, -cy, -ground)))
        # Merge the seam-split glTF vertices so decimation does not crack the surface.
        if method != "stylized":
            bm = bmesh.new()
            bm.from_mesh(high.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            bm.to_mesh(high.data)
            bm.free()

        low = high.copy()
        low.data = high.data.copy()
        low.name = name
        bpy.context.collection.objects.link(low)
        cut = prop.get("cut", .05 if method == "bake" else None)
        if cut is not None:
            bm = bmesh.new()
            bm.from_mesh(low.data)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, -cut),
                                   plane_no=(0, 0, 1), clear_inner=True)
            bm.to_mesh(low.data)
            bm.free()
        trim = prop.get("trim", 0)
        if trim:
            # Scans of rocks and roots often carry a flat plate of scanned soil.
            # Cut it away so only what stands out of the ground is kept.
            bm = bmesh.new()
            bm.from_mesh(low.data)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, trim),
                                   plane_no=(0, 0, 1), clear_inner=True)
            bm.to_mesh(low.data)
            bm.free()
        if prop.get("thin"):
            thin(low, prop["thin"], rng)
        if method == "stylized":
            if tris_of(low) > prop["tris"]:
                decimate(low, prop["tris"])
            else:
                mod = low.modifiers.new("tri", "TRIANGULATE")
                activate([low], low)
                bpy.ops.object.modifier_apply(modifier=mod.name)
            if prop.get("flat", True):
                for p in low.data.polygons:
                    p.use_smooth = False
        else:
            decimate(low, prop["tris"])
        if method == "bake":
            # Collapse can flip a few triangles; culled, they read as holes. Match
            # each face to the nearest face of the scan (a global recalculation
            # turns open scan shells inside out).
            from mathutils.bvhtree import BVHTree
            hb = bmesh.new()
            hb.from_mesh(high.data)
            tree = BVHTree.FromBMesh(hb)
            bm = bmesh.new()
            bm.from_mesh(low.data)
            flipped = 0
            for f in bm.faces:
                hit = tree.find_nearest(f.calc_center_median())
                if hit[1] is not None and hit[1].dot(f.normal) < 0:
                    f.normal_flip()
                    flipped += 1
            hb.free()
            # Soften the scan's pits and ridges: big shapes, quiet surfaces.
            for _ in range(prop.get("smooth", 2)):
                bmesh.ops.smooth_laplacian_vert(bm, verts=bm.verts[:], lambda_factor=.6, lambda_border=0.0,
                                                use_x=True, use_y=True, use_z=True, preserve_volume=True)
            bm.to_mesh(low.data)
            bm.free()
        tex_size = prop.get("texture", 512)
        normal_size = prop.get("normal", 0)
        mods = []
        if prop.get("objects") and not prop.get("layout"):
            mods.append("kept " + ", ".join(prop["objects"]) + " from the set")
        if prop.get("layout"):
            mods.append(f"arranged {len(layout)} pieces of the set into one patch")
        if prop.get("scale"):
            mods.append(f"scaled {prop['scale']}x to world metres")
        if prop.get("thin"):
            mods.append(f"kept {int(prop['thin']['keep'] * 100)}% of the needle sprigs and enlarged them {prop['thin']['grow']}x")
        if cut is not None:
            mods.append(f"removed geometry more than {cut} m below ground")
        if trim:
            mods.append(f"cut away the scanned soil plate below {trim} m and sank the rest to the ground")
        if source_tris != tris_of(low):
            mods.append(f"decimated {source_tris:,} to {tris_of(low):,} triangles")
        else:
            mods.append(f"kept {tris_of(low):,} triangles")

        if method == "bake":
            ao_used = [bake_ao_into_base(m, prop.get("ao", .6)) for m in high.data.materials]
            while low.data.uv_layers:
                low.data.uv_layers.remove(low.data.uv_layers[0])
            low.data.uv_layers.new(name="UVMap")
            activate([low], low)
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(prop.get("uv_angle", 72)), island_margin=.006,
                                     area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
            bpy.ops.uv.pack_islands(rotate=True, margin=.004)
            bpy.ops.object.mode_set(mode="OBJECT")
            for p in low.data.polygons:
                p.use_smooth = True
            low.data.materials.clear()
            tmp = bpy.data.materials.new("bake_target")
            tmp.use_nodes = True
            low.data.materials.append(tmp)
            dims = np.ptp(verts(high), axis=0)
            extrusion = prop.get("extrusion", max(.02, .03 * float(np.linalg.norm(dims))))
            activate([high, low], low)
            baked = bake_image(low, "base", tex_size, extrusion, "sRGB")
            base, mask = baked[..., :3], baked[..., 3]
            miss = (base.max(-1) < .004) & (mask > .5)
            if miss.any():
                good = (~miss & (mask > .5)).astype(np.float32)
                fill = blur(np, base * good[..., None], 6) / np.maximum(blur(np, good, 6), 1e-3)[..., None]
                base = np.where(miss[..., None], fill, base)
                mods.append("filled unbaked texels and the gaps between UV islands from their neighbours")
            normal = bake_image(low, "normal", normal_size, extrusion, "Non-Color")[..., :3] if normal_size else None
            if prop.get("smooth", 2):
                mods.append(f"smoothed the reduced mesh ({prop.get('smooth', 2)} volume-preserving passes)")
            mods.append(f"re-unwrapped and baked base colour{' and normal' if normal_size else ''} from the full scan"
                        f" at {tex_size} px{f' / {normal_size} px' if normal_size and normal_size != tex_size else ''}")
            if any(ao_used):
                mods.append("folded the scan's ambient occlusion into the base colour")
        elif method == "stylized":
            # Stylized low-poly props: bake materials + gentle AO onto one clean atlas.
            # Keep original UVs as active_render so textured models sample correctly while
            # baking onto the new active BakeUV layer.
            for m in low.data.materials:
                if not m:
                    continue
                if not m.use_nodes:
                    m.use_nodes = True
                bsdf = principled(m)
                if bsdf:
                    for link in list(bsdf.inputs["Metallic"].links):
                        m.node_tree.links.remove(link)
                    bsdf.inputs["Metallic"].default_value = 0.0
            orig_uv_names = [u.name for u in low.data.uv_layers]
            if orig_uv_names:
                low.data.uv_layers[orig_uv_names[0]].active_render = True
            bake_uv = low.data.uv_layers.new(name="BakeUV")
            low.data.uv_layers.active = bake_uv
            activate([low], low)
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.008,
                                     area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
            bpy.ops.uv.pack_islands(rotate=True, margin=.006)
            bpy.ops.object.mode_set(mode="OBJECT")
            baked = bake_self(low, "base", tex_size, "sRGB")
            base, mask = baked[..., :3], baked[..., 3]
            ao_strength = prop.get("ao", .38)
            if ao_strength > 0:
                ao = bake_self(low, "ao", tex_size, "Non-Color")[..., :1]
                base = base * (1 - ao_strength + ao_strength * ao)
                mods.append(f"baked {len(low.data.materials)} material(s) and {int(ao_strength * 100)}% ambient occlusion onto one {tex_size} px atlas")
            else:
                mods.append(f"baked {len(low.data.materials)} material(s) onto one {tex_size} px atlas")
            for uname in orig_uv_names:
                if uname in low.data.uv_layers:
                    low.data.uv_layers.remove(low.data.uv_layers[uname])
            bake_uv = low.data.uv_layers["BakeUV"]
            bake_uv.name = "UVMap"
            bake_uv.active = True
            bake_uv.active_render = True
            normal = None
        else:
            # Foliage keeps the source UVs. Several materials are first transferred to one atlas.
            mats = list(low.data.materials)
            if len({m.name.split(".")[0] for m in mats}) > 1:
                src = low.copy()
                src.data = low.data.copy()
                bpy.context.collection.objects.link(src)
                if any([bake_ao_into_base(m, prop.get("ao", .5)) for m in src.data.materials]):
                    mods.append("folded the scan's ambient occlusion into the base colour")
                while low.data.uv_layers:
                    low.data.uv_layers.remove(low.data.uv_layers[0])
                low.data.uv_layers.new(name="UVMap")
                activate([low], low)
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002, area_weight=0.0)
                bpy.ops.uv.pack_islands(rotate=True, margin=.002)
                bpy.ops.object.mode_set(mode="OBJECT")
                low.data.materials.clear()
                tmp = bpy.data.materials.new("bake_target")
                tmp.use_nodes = True
                low.data.materials.append(tmp)
                activate([src, low], low)
                baked = bake_image(low, "base", tex_size, .002, "sRGB")
                base, mask = baked[..., :3], baked[..., 3]
                bpy.data.objects.remove(src, do_unlink=True)
                mods.append(f"transferred {len(mats)} materials onto one {tex_size} px atlas")
            else:
                img = linked_image(mats[0], "Base Color") or next(
                    n.image for n in mats[0].node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.name)
                big = pixels(img)[..., :3]
                arm = arm_image(mats[0])
                if arm is not None and prop.get("ao", .5) > 0:
                    a = pixels(arm)[..., 0:1]
                    if a.shape[:2] == big.shape[:2]:
                        big = big * (1 - prop.get("ao", .5) + prop.get("ao", .5) * a)
                        mods.append("folded the scan's ambient occlusion into the base colour")
                f = big.shape[0] // tex_size
                base = big.reshape(tex_size, f, big.shape[1] // f, f, 3).mean((1, 3)) if f > 1 else big
                mask = None
                mods.append(f"kept the source UVs; base colour reduced to {tex_size} px")
            normal = None
        base = grade(np, base, prop.get("grade", {"preset": "rock"}), mask)
        mods.append(f"softened detail and regraded toward the '{prop.get('grade', {}).get('preset', 'rock')}' palette")
        if normal is not None:
            n = normal * 2 - 1
            n[..., :2] = blur(np, n[..., :2], 1.6 * normal.shape[0] / 512) * prop.get("normal_strength", .5)
            n[..., 2] = np.sqrt(np.clip(1 - (n[..., :2] ** 2).sum(-1), 0, 1))
            normal = n * .5 + .5
            mods.append(f"normal map blurred and set to {int(prop.get('normal_strength', .5) * 100)}% strength")
        base_img = save_image(f"{name}_base", base.astype(np.float32))
        normal_img = save_image(f"{name}_normal", normal.astype(np.float32), "Non-Color") if normal is not None else None
        bpy.data.objects.remove(high, do_unlink=True)
        while len(low.data.uv_layers) > 1:
            low.data.uv_layers.remove(low.data.uv_layers[1])
        for attr in list(low.data.color_attributes):
            low.data.color_attributes.remove(attr)
        final_material(low, base_img, normal_img, prop.get("double_sided", method == "keep"))
        if trim:
            low.data.transform(Matrix.Translation((0, 0, -trim * 1.15)))
        mods.append("one material, roughness 1, no metal; origin at ground centre")

        dest = OUT / group / f"{name}.glb"
        dest.parent.mkdir(parents=True, exist_ok=True)
        activate([low], low)
        stage = build_dir / name
        stage.mkdir(exist_ok=True)
        for old_file in stage.iterdir():
            old_file.unlink()
        bpy.ops.export_scene.gltf(
            filepath=str(stage / f"{name}.gltf"), export_format="GLTF_SEPARATE", use_selection=True,
            export_apply=True, export_yup=True, export_image_format="WEBP",
            export_image_quality=prop.get("quality", 82), export_vertex_color="NONE", export_tangents=False,
            export_extras=False, export_animations=False, export_skins=False, export_morph=False,
            export_cameras=False, export_lights=False)
        textures = pack_glb(stage / f"{name}.gltf", dest)
        co = verts(low)
        built = {
            "triangles": tris_of(low),
            "texture": {"base": tex_size, **({"normal": normal_size} if normal_img else {})},
            "bytes": dest.stat().st_size + sum(t.stat().st_size for t in textures),
            "size": [round(float(np.ptp(co[:, 0])), 2), round(float(co[:, 2].max()), 2), round(float(np.ptp(co[:, 1])), 2)],
            "height": round(float(co[:, 2].max()), 2),
            "shelf_footprint": footprint(co, prop.get("walk_through", False)),
            "files": {f.name: sha256(f) for f in [dest, *textures]},
            "modifications": mods,
        }
        print(f"{name}: {built['triangles']} tris, {built['bytes']:,} bytes, footprint {built['shelf_footprint']}")
        return built

    for prop in data["props"]:
        if only and prop["name"] not in only:
            continue
        fetch_asset(prop["asset"], data["assets"][prop["asset"]])
        started = time.time()
        prop["built"] = build_one(prop, data["assets"][prop["asset"]])
        print(f"  {time.time() - started:.1f} s")
    save_sources(data)
    print("recorded the build in", SOURCES.relative_to(ROOT))
    print("next: python3 tools/props.py workshop (or open the project in Godot and press F5)")


# ---------------------------------------------------------------- workshop

def workshop():
    import shutil
    import subprocess
    godot = os.environ.get("GODOT") or shutil.which("godot")
    if not godot:
        raise SystemExit("Godot 4.7.2 is needed: put godot on PATH or set GODOT=/path/to/godot")
    subprocess.run([godot, "--headless", "-s", str(ROOT / "tools/props_workshop.gd")], cwd=ROOT / "game", check=True)

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    command = argv[0] if argv else "build"
    if command == "pin":
        pin(argv[1:])
    elif command == "fetch":
        fetch(set(argv[1:]))
    elif command == "build":
        build(set(argv[1:]))
    elif command == "workshop":
        workshop()
    else:
        raise SystemExit(__doc__)
