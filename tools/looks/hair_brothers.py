"""Cuts the two brothers' hair (people/folk_m.py): python3 tools/looks/hair_brothers.py

The most ordinary hair there is, on the Human man's skull: short behind, longer on top, and over the brow. It is the
women's Pixie (hair_styles_women.py). Tibb's is combed. Chum's grew out some time ago and has been slept on. Nobody can
choose them, so they are not in game/hair.gd: garb.gd takes them by name. Needs what the other hair tools need.
"""
import tempfile
from pathlib import Path

import face_imports
import hair_bald
import hair_styles_women as women
from hair_groom import CACHE, OUT, Groom
from hair_styles import strays


def measured(body):
    """The skull under the painted hair, which the hair tools leave in /tmp. The figure's own files stay as they are."""
    if not (CACHE / ("hair_%s_skull.npz" % body)).exists():
        own = hair_bald.OUT
        hair_bald.OUT = Path(tempfile.mkdtemp())
        hair_bald.bald(body)
        hair_bald.OUT = own


def cut(number, seed, wild=0.):
    g = Groom("human_m", seed=seed)
    was = women.swayers, women.hem
    if wild:
        women.swayers = lambda g, az, d, per, amount, seed: was[0](g, az, d, per * (1 + .8 * wild), amount * (1 + 3.4 * wild), seed)
        women.hem = lambda g, paths, low: was[1](g, paths, lambda a: low(a) + .012 * wild + .010 * wild * g.rng.uniform(-1, 1))
    women.pixie(g)
    if wild:
        strays(g, int(26 * wild), .055)
    women.swayers, women.hem = was
    path = OUT / ("folk_m_%d.glb" % number)
    print("folk_m", number, g.finish(path))
    if not Path(str(path) + ".import").exists():
        Path(str(path) + ".import").write_text(face_imports.like("hair/human_m_1.glb"))


if __name__ == "__main__":
    measured("human_m")
    cut(1, 811, 1.)
    cut(2, 2229)
