"""Reads who wears what from game/hair.gd, so the list lives in one place."""
import re
from pathlib import Path

text = (Path(__file__).resolve().parents[2] / "game/hair.gd").read_text()
WEARS = {}
for sid, bodies in re.findall(r'^\t(\d+): \{.*"bodies": \[([^\]]*)\]', text, re.M):
    for b in re.findall(r'"(\w+)"', bodies):
        WEARS.setdefault(b, []).append(int(sid))
# And what a new face comes with, though its body is not offered it.
for sid, bodies in re.findall(r'^\t(\d+): \{.*"faces": \[([^\]]*)\]', text, re.M):
    for b in re.findall(r'"(\w+)"', bodies):
        WEARS.setdefault(b, []).append(int(sid))
