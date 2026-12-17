"""Animation library trial: tile rendered frames into motion sheets and short videos.

    python3 tools/animation_trial_assemble.py <frames dir> <out dir>

Needs Pillow and ffmpeg (libx264). The frames come from tools/animation_trial_render.gd,
one folder per shot: <motion>_<body>_<look>_<view>/f0000.png at 30 fps, 1280x720.
Each video is a 2x2 grid: plain shirt left, Ember mantle and hood right; the
three-quarter view on top and the play camera (zoom 18, 720p pixels shown 2x) below.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FRAMES = Path(sys.argv[1])
OUT = Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
try:
    FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
except OSError:
    FONT = ImageFont.load_default()

# motion, body, file stem, frames for the sheet (first, last) and a caption
MOTIONS = [
    ("walk", "human", "walk", (30, 60), "Walk 1.4 m/s, one cycle"),
    ("swing", "human", "swing", (52, 104), "Swing at a quarter speed, 0 to 0.43 s"),
    ("kneel", "human", "kneel", (0, 150), "Kneel to tend, 0 to 5 s (scripted Idle beside it)"),
    ("walk", "halfling_m", "halfling-walk", (30, 52), "Halfling man, walk 1.2 m/s, one cycle"),
]


def frame(motion, body, look, view, i):
    folder = FRAMES / f"{motion}_{body}_{look}_{view}"
    files = sorted(folder.glob("f*.png"))
    return Image.open(files[min(i, len(files) - 1)]).convert("RGB"), len(files)


def play_crop(img):
    # The camera centres the pair. 320x180 of the 1280x720 frame, shown at 2x.
    c = img.crop((480, 270, 800, 450))
    return c.resize((640, 360), Image.NEAREST)


def caption(img, text, xy=(10, 8)):
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=FONT, fill=(242, 234, 216), stroke_width=3, stroke_fill=(20, 20, 20))


def video(motion, body, stem):
    _, n = frame(motion, body, "shirt", "close", 0)
    with tempfile.TemporaryDirectory() as tmp:
        for i in range(n):
            grid = Image.new("RGB", (1280, 720))
            for col, look in enumerate(("shirt", "mantle")):
                close, _ = frame(motion, body, look, "close", i)
                grid.paste(close.resize((640, 360), Image.LANCZOS), (col * 640, 0))
                play = play_crop(frame(motion, body, look, "play", i)[0])
                caption(play, ("plain shirt" if look == "shirt" else "Ember mantle, hood")
                        + " · play camera, zoom 18 · upper scripted, lower library", (8, 334))
                grid.paste(play, (col * 640, 360))
            grid.save(f"{tmp}/g{i:04d}.png")
        target = OUT / f"{stem}.mp4"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "30", "-i", f"{tmp}/g%04d.png",
                        "-c:v", "libx264", "-preset", "slow", "-crf", "30", "-pix_fmt", "yuv420p",
                        "-movflags", "+faststart", str(target)], check=True)
    print(target, target.stat().st_size)


def sheet(motion, body, stem, span, text):
    first, last = span
    picks = [round(first + (last - first) * k / 7) for k in range(8)]
    rows = []
    for look in ("shirt", "mantle"):
        cells = []
        for i in picks:
            img, _ = frame(motion, body, look, "close", i)
            cells.append(img.crop((250, 40, 1030, 700)).resize((354, 300), Image.LANCZOS))
        rows.append(cells)
    w, h = rows[0][0].size
    out = Image.new("RGB", (w * 8, h * 2 + 30), (26, 34, 36))
    for r, cells in enumerate(rows):
        for c, cell in enumerate(cells):
            out.paste(cell, (c * w, 30 + r * h))
    caption(out, f"{text} · left in each cell scripted, right library · top plain shirt, bottom Ember mantle and hood", (8, 5))
    target = OUT / f"{stem}-sheet.jpg"
    out.save(target, quality=82)
    print(target, target.stat().st_size)


def play_sheet():
    cells = []
    for motion, body, stem, span, text in MOTIONS:
        first, last = span
        for k in range(4):
            i = round(first + (last - first) * k / 4)
            img = play_crop(frame(motion, body, "mantle", "play", i)[0]).crop((80, 20, 560, 340))
            caption(img, f"{stem} {k + 1}", (6, 4))
            cells.append(img)
    w, h = cells[0].size
    out = Image.new("RGB", (w * 4, h * 4 + 30), (26, 34, 36))
    for j, c in enumerate(cells):
        out.paste(c, ((j % 4) * w, 30 + (j // 4) * h))
    caption(out, "Play camera at zoom 18, 720p pixels shown 2x, Ember mantle and hood · upper figure scripted, lower library", (8, 5))
    target = OUT / "play-zoom.jpg"
    out.save(target, quality=82)
    print(target, target.stat().st_size)


for motion, body, stem, span, text in MOTIONS:
    sheet(motion, body, stem, span, text)
    video(motion, body, stem)
play_sheet()
