"""Smaller pictures for the residents.

    python3 tools/looks/folk_small.py        # game/art/painted/folk, everything, 20 s
    python3 tools/looks/folk_small.py human_m_8 zo_f_6    # only these faces, for somebody new

There are 79 residents and no two have the same head, so they would hold three hundred megabytes of
pictures between them. They are never seen larger than a figure in the street, or a portrait of 82 dots,
so each has the same pictures at half the size, which is a quarter of the room. A person's head goes
without its relief, which nobody could see from there. garb.gd puts them on.
Run this again after a face, a figure or a pattern is made anew. Needs Pillow and NumPy.
"""
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parents[2] / "game/art/painted"
OUT = HERE / "folk"


def half(name, size, to=None, like=None):
    """to and like, for a picture from elsewhere: where it goes, and whose import settings it has."""
    source = HERE / name
    to = to or OUT / Path(name).name
    image = Image.open(source)
    if image.width <= size:
        size = image.width
    if "_relief" in name:
        # Slopes are averaged as slopes, and made one long again.
        n = np.asarray(image.convert("RGB"), np.float32) / 127.5 - 1
        k = image.width // size
        n = n.reshape(size, k, size, k, 3).mean((1, 3))
        n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-6
        image = Image.fromarray(np.clip((n + 1) * 127.5, 0, 255).astype(np.uint8))
    elif image.mode == "RGBA":
        # The fourth channel is a picture of its own, not how much shows.
        bands = [b.resize((size, size), Image.BOX) for b in image.split()]
        image = Image.merge("RGBA", bands)
    else:
        image = image.convert("RGB").resize((size, size), Image.LANCZOS)
    if to.suffix == ".png":
        # Sixteen steps are plenty for where things are, and pack into a third of the room.
        bands = [b.point(lambda v: min(255, int(v / 17 + .5) * 17)) if i < 3 else b for i, b in enumerate(image.split())]
        Image.merge(image.mode, bands).save(to, optimize=True)
    else:
        image.save(to, quality=80 if "_relief" in name else 84)
    settings(like or source, to)


def settings(source, to):
    """The same import settings as the large one, for a file of its own."""
    text = Path(str(source) + ".import").read_text()
    params = text[text.index("[params]"):]
    kept = Path(str(to) + ".import")
    if not kept.exists():
        kept.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/painted/folk/%s"\n\n' % to.name + params)


def main():
    OUT.mkdir(exist_ok=True)
    jobs = []
    for file in sorted(HERE.glob("*.*")):
        if re.fullmatch(r"(human|elf|dwarf|halfling|zo|thoom|fen)_[mf]_color\.jpg", file.name):
            jobs.append((file.name, 1024))
        elif re.fullmatch(r"(human|elf|dwarf|halfling|zo|thoom|fen)_[mf]_relief\.jpg", file.name) or re.fullmatch(r"(human|elf|dwarf|halfling|zo|thoom|fen)_[mf]_look\.png", file.name) or re.fullmatch(
                r"(thoom|fen)_[mf]_(plain|points|shirtfront|rosettes|tiger|spots|patches|smoke|bands|speckles|blotches|stripe|net|dipped|rings)\.jpg", file.name):
            jobs.append((file.name, 512))
    for file in sorted((HERE / "faces").glob("*.*")):
        if re.fullmatch(r"\w+_[mf]_\d+_color\.jpg|\w+_[mf]_\d+_look\.png|(thoom|fen)_[mf]_(\d_relief|face_\w+)\.jpg", file.name):
            jobs.append(("faces/" + file.name, 512))
    if sys.argv[1:]:
        jobs = [j for j in jobs if any(Path(j[0]).name.startswith(face + "_") for face in sys.argv[1:])]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda j: half(*j), jobs))
    print(len(jobs), "pictures,", round(sum(f.stat().st_size for f in OUT.glob("*.[jp][pn]g")) / 1e6, 1), "MB")


if __name__ == "__main__":
    main()
