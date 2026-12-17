"""Build the painted surface library in game/art/textures from CC0 scans.

Usage, from the repository root:

    python3 tools/textures.py --record   # query Poly Haven, download, store hashes
    python3 tools/textures.py            # download if needed, verify, rebuild
    python3 tools/textures.py --only mud,sand

Inputs and their SHA-256 hashes live in tools/textures_sources.json. Downloads
are cached outside the repository in ~/.cache/mmoconcept/textures (override
with MMO_CACHE). Only the 1K JPG maps are fetched; nothing at 2K or above.

Each surface is reduced to what a painted ground needs at play zoom:

1. Colour. Fine detail is damped against a soft blur, a small Kuwahara pass
   turns pores and grit into brush-like patches, saturation drops, and the
   colour is pulled toward a three-stop palette (cool shade, olive base,
   sunlit gold) drawn from docs/art/clearing.png. Shadows lean cool and
   highlights warm, as in daylight.gd. Written as 1024 px JPEG.
2. Normal (OpenGL, Y up, as Godot expects). Blurred, flattened and written as
   512 px PNG.
3. Roughness, only where the source varies usefully (wet stone, mud). 512 px.

Every filter wraps around the edges (FFT convolution and np.roll), so a
tileable source stays tileable. The seam check compares the jump across each
wrapped edge with the average step between neighbouring interior pixels and
fails the build if any map exceeds SEAM_LIMIT.

Needs Python 3.10+, NumPy and Pillow.
"""

import argparse
import hashlib
import json
import os
import pathlib
import sys
import urllib.request

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES = ROOT / "tools" / "textures_sources.json"
OUT = ROOT / "game" / "art" / "textures"
API = "https://api.polyhaven.com"
AGENT = {"User-Agent": "mmoconcept-texture-tool"}
COLOR_SIZE = 1024
DETAIL_SIZE = 512
SEAM_LIMIT = 1.8
SOFTEN_M = 0.025  # detail finer than about 2.5 cm is damped
MIN_SPAN = 0.35
EXPOSURE = 0.9  # matches the painted causeway's value range under daylight.gd
# VRAM compression and mipmaps for 3D use; normals compressed as normal maps.
IMPORT = {"compress/mode": 2, "mipmaps/generate": "true", "compress/normal_map": 2}
IMPORT_NORMAL = {"compress/mode": 2, "mipmaps/generate": "true", "compress/normal_map": 1}
MAPS = {"color": "Diffuse", "normal": "nor_gl", "roughness": "Rough"}


def ensure_import(asset: pathlib.Path, params: dict):
    """Create or update the Godot .import beside an asset with our settings.

    An existing file keeps its uid and generated paths; only the listed
    parameters change. A missing one is written minimally and Godot fills in
    the rest on the next import.
    """
    path = asset.with_name(asset.name + ".import")
    if not path.exists():
        lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", ""]
        lines += [f"{k}={v}" for k, v in params.items()]
        path.write_text("\n".join(lines) + "\n")
        return
    text = path.read_text().splitlines()
    for key, value in params.items():
        for i, line in enumerate(text):
            if line.startswith(key + "="):
                text[i] = f"{key}={value}"
                break
        else:
            text.append(f"{key}={value}")
    path.write_text("\n".join(text) + "\n")


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60) as r:
        return json.load(r)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def download(url, path):
    if path.exists():
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".part")
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as r, open(tmp, "wb") as f:
        f.write(r.read())
    tmp.rename(path)


def record(entry):
    """Fill provenance and file hashes for one entry from the Poly Haven API."""
    asset = entry["asset"]
    info = get_json(f"{API}/info/{asset}")
    files = get_json(f"{API}/files/{asset}")
    entry["source"] = "polyhaven"
    entry["name"] = info["name"]
    entry["page"] = f"https://polyhaven.com/a/{asset}"
    entry["authors"] = info["authors"]
    entry["dimensions_mm"] = [round(v) for v in info["dimensions"]]
    entry["files"] = {}
    for key, ph in MAPS.items():
        if key == "roughness" and not entry.get("roughness"):
            continue
        jpg = files[ph]["1k"]["jpg"]
        entry["files"][key] = {"url": jpg["url"], "bytes": jpg["size"]}


def fetch(entry, cache):
    paths = {}
    for key, meta in entry["files"].items():
        path = cache / entry["asset"] / pathlib.PurePosixPath(meta["url"]).name
        download(meta["url"], path)
        digest = sha256(path)
        if "sha256" not in meta:
            meta["sha256"] = digest
        elif meta["sha256"] != digest:
            sys.exit(f"{entry['id']}: {path.name} hash mismatch, delete the cache copy and check the source")
        paths[key] = path
    return paths


# --- filters -----------------------------------------------------------------

def gaussian(img, sigma):
    """Circular Gaussian blur, so the result still tiles."""
    h, w = img.shape[:2]
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    kernel = np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))
    if img.ndim == 3:
        kernel = kernel[..., None]
    return np.real(np.fft.ifft2(np.fft.fft2(img, axes=(0, 1)) * kernel, axes=(0, 1)))


def box(img, r):
    """Mean over the (r+1)x(r+1) window whose top-left corner is the pixel."""
    acc = np.zeros_like(img)
    for dy in range(r + 1):
        for dx in range(r + 1):
            acc += np.roll(img, (-dy, -dx), axis=(0, 1))
    return acc / (r + 1) ** 2


def kuwahara(img, r):
    """Edge-preserving smoothing that reads as small brush patches."""
    if r <= 0:
        return img
    lum = img @ np.array([0.299, 0.587, 0.114])
    mean = box(img, r)
    var = box(lum ** 2, r) - box(lum, r) ** 2
    best_var = np.full(lum.shape, np.inf)
    out = np.zeros_like(img)
    for oy, ox in ((0, 0), (0, r), (r, 0), (r, r)):
        m = np.roll(mean, (oy, ox), axis=(0, 1))
        v = np.roll(var, (oy, ox), axis=(0, 1))
        pick = v < best_var
        best_var = np.where(pick, v, best_var)
        out = np.where(pick[..., None], m, out)
    return out


def srgb_to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def linear_to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def hex_rgb(value):
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def paint_color(src, entry, palette):
    img = np.asarray(resize_wrap(src.convert("RGB"), COLOR_SIZE), dtype=np.float64) / 255
    # 1. Damp fine detail: keep the broad shapes, lower the grit. The blur
    # radius is a fixed real-world size, so small and large tiles soften alike.
    px_per_m = COLOR_SIZE / (entry["dimensions_mm"][0] / 1000)
    low = gaussian(img, float(np.clip(SOFTEN_M * px_per_m, 3, 40)))
    img = low + (img - low) * entry["detail"]
    img = kuwahara(img, entry["brush"])
    img = gaussian(img, 0.6)
    # 2. Saturation toward luminance.
    lum = img @ np.array([0.299, 0.587, 0.114])
    img = lum[..., None] + (img - lum[..., None]) * entry["saturation"]
    # 3. Gradient map toward the palette, matched to this texture's own range.
    # A nearly flat source keeps its flatness rather than being stretched.
    lo, mid, hi = np.percentile(lum, (2, 50, 98))
    span = max(hi - lo, MIN_SPAN)
    t = np.clip((lum - mid) / span + 0.5, 0, 1)[..., None]
    shade, base, light = (hex_rgb(c) for c in palette)
    mapped = np.where(t < 0.5, shade + (base - shade) * (t * 2), base + (light - base) * (t * 2 - 1))
    img = img * (1 - entry["tint"]) + mapped * entry["tint"]
    # 4. Cool shade, warm light (daylight.gd: sun ffdcae, fill 8fa9d4).
    lum = (img @ np.array([0.299, 0.587, 0.114]))[..., None]
    cool = np.array([0.95, 0.985, 1.04])
    warm = np.array([1.04, 1.0, 0.93])
    w = np.clip((lum - 0.25) / 0.4, 0, 1)
    img = img * (cool * (1 - w) + warm * w)
    img = img * EXPOSURE
    out = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(out, "RGB")


def paint_normal(src, strength):
    n = np.asarray(resize_wrap(src.convert("RGB"), COLOR_SIZE), dtype=np.float64) / 255 * 2 - 1
    n = gaussian(n, 1.6)
    n[..., 0:2] *= strength
    n[..., 2] = np.maximum(n[..., 2], 0.05)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    out = ((n * 0.5 + 0.5) * 255 + 0.5).clip(0, 255).astype(np.uint8)
    return resize_wrap(Image.fromarray(out, "RGB"), DETAIL_SIZE)


def paint_roughness(src):
    r = np.asarray(resize_wrap(src.convert("L"), COLOR_SIZE), dtype=np.float64) / 255
    low = gaussian(r, 4.0)
    r = low + (r - low) * 0.5
    r = 0.55 + r * 0.45  # nothing glossier than damp stone
    out = (np.clip(r, 0, 1) * 255 + 0.5).astype(np.uint8)
    return resize_wrap(Image.fromarray(out, "L"), DETAIL_SIZE)


def seam(img):
    """Worst ratio of the wrapped-edge jump to the steps just inside it.

    About 1 means the wrap is as smooth as the neighbouring pixels; a visible
    seam shows as 2 or more.
    """
    a = np.asarray(img, dtype=np.float64)
    if a.ndim == 2:
        a = a[..., None]
    ratios = []
    for axis in (0, 1):
        col = lambda i: np.take(a, i, axis=axis)
        edge = np.abs(col(0) - col(-1)).mean()
        inside = np.mean([np.abs(col(i + 1) - col(i)).mean() for i in (0, 1, -3, -2)])
        ratios.append(edge / max(inside, 1e-6))
    return float(max(ratios))


def resize_wrap(img, size):
    """Resample with wrapped borders, so a tileable image stays tileable."""
    w, h = img.size
    pad = max(w, h) // 32
    a = np.asarray(img)
    a = np.pad(a, ((pad, pad), (pad, pad)) + ((0, 0),) * (a.ndim - 2), mode="wrap")
    scale = size / w
    big = Image.fromarray(a).resize((round(a.shape[1] * scale), round(a.shape[0] * scale)), Image.LANCZOS)
    p = round(pad * scale)
    return big.crop((p, p, p + size, p + size))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--record", action="store_true", help="refresh provenance and hashes from the API")
    parser.add_argument("--only", default="", help="comma-separated ids")
    args = parser.parse_args()
    cache = pathlib.Path(os.environ.get("MMO_CACHE", pathlib.Path.home() / ".cache" / "mmoconcept")) / "textures"
    spec = json.loads(SOURCES.read_text())
    only = set(filter(None, args.only.split(",")))
    manifest_path = OUT / "textures.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {"textures": []}
    built = {t["id"]: t for t in manifest["textures"]}
    licence = spec["licence"]["polyhaven"]

    for entry in spec["textures"]:
        if only and entry["id"] not in only:
            continue
        if args.record or "files" not in entry:
            record(entry)
        paths = fetch(entry, cache)
        folder = OUT / entry["id"]
        folder.mkdir(parents=True, exist_ok=True)
        files = {}
        color = paint_color(Image.open(paths["color"]), entry, spec["palettes"][entry["palette"]])
        color.save(folder / "color.jpg", quality=88, optimize=True, progressive=False)
        files["color"] = color
        normal = paint_normal(Image.open(paths["normal"]), entry["normal_strength"])
        normal.save(folder / "normal.png", optimize=True)
        files["normal"] = normal
        if "roughness" in paths:
            rough = paint_roughness(Image.open(paths["roughness"]))
            rough.save(folder / "roughness.jpg", quality=90, optimize=True)
            files["roughness"] = rough
        for key in files:
            ensure_import(folder / {"color": "color.jpg", "normal": "normal.png", "roughness": "roughness.jpg"}[key],
                          IMPORT_NORMAL if key == "normal" else IMPORT)
        seams = {k: round(seam(v), 2) for k, v in files.items()}
        source_seams = {k: round(seam(Image.open(paths[k]).convert("RGB" if k != "roughness" else "L")), 2) for k in files}
        worst = max(seams.values())
        status = "tiles" if worst <= SEAM_LIMIT else "SEAM"
        print(f"{entry['id']:18} {entry['asset']:24} seams {seams} (source {source_seams}) {status}")
        if worst > SEAM_LIMIT:
            sys.exit(f"{entry['id']}: visible seam after processing")
        tile = round(entry["dimensions_mm"][0] / 1000, 2)
        names = {"color": "color.jpg", "normal": "normal.png", "roughness": "roughness.jpg"}
        built[entry["id"]] = {
            "id": entry["id"],
            "paths": {k: f"res://art/textures/{entry['id']}/{names[k]}" for k in files},
            "size": {k: list(v.size) for k, v in files.items()},
            "tile_m": tile,
            "source": entry["name"],
            "source_url": entry["page"],
            "author": ", ".join(entry["authors"]),
            "author_roles": entry["authors"],
            "licence": licence["name"],
            "licence_url": licence["url"],
            "seam_ratio": seams,
            "changes": (
                f"1K JPG maps downscaled. Colour: fine detail damped to {entry['detail']:.0%}, "
                f"Kuwahara radius {entry['brush']}, saturation {entry['saturation']:.0%}, "
                f"{entry['tint']:.0%} pulled toward the '{entry['palette']}' palette, cool shade and warm light, exposure {EXPOSURE:.0%}; {COLOR_SIZE} px. "
                f"Normal blurred and flattened to {entry['normal_strength']:.0%}; {DETAIL_SIZE} px."
                + (f" Roughness softened and kept at 0.55 or above; {DETAIL_SIZE} px." if "roughness" in files else "")
            ),
        }

    order = [e["id"] for e in spec["textures"]]
    manifest = {
        "note": "Built by tools/textures.py from tools/textures_sources.json. All sources CC0.",
        "textures": [built[i] for i in order if i in built],
    }
    manifest_path.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
    SOURCES.write_text(json.dumps(spec, indent=1, ensure_ascii=False) + "\n")
    sys.path.insert(0, str(ROOT / "tools"))
    from icons import write_credits
    write_credits()
    total = sum(p.stat().st_size for p in OUT.rglob("*") if p.is_file() and p.suffix in (".jpg", ".png"))
    print(f"{len(manifest['textures'])} surfaces, {total / 1e6:.2f} MB of images")


if __name__ == "__main__":
    main()
