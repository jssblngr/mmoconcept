"""Cuts the two brothers' hair (people/folk_m.py): python3 tools/looks/hair_brothers.py

The most ordinary hair there is, on the Human man's skull: short behind, longer on top, and over the brow. Tibb's is the
women's Pixie (hair_styles_women.py), and somebody cuts it. Nobody cuts Chum's. Nobody can choose them, so they are not in game/hair.gd: garb.gd takes them by name. Needs what the other hair tools need.
"""
import tempfile
from pathlib import Path

import numpy as np

import face_imports
import hair_bald
import hair_styles_women as women
from hair_groom import CACHE, OUT, Groom
from hair_styles import step, strays, under


def measured(body):
    """The skull under the painted hair, which the hair tools leave in /tmp. The figure's own files stay as they are."""
    if not (CACHE / ("hair_%s_skull.npz" % body)).exists():
        own = hair_bald.OUT
        hair_bald.OUT = Path(tempfile.mkdtemp())
        hair_bald.bald(body)
        hair_bald.OUT = own


def unwashed(g):
    """The Pixie a year later: flat with grease, over the ears and down the neck, and pressed up on the side it is slept on."""
    s = g.size
    under(g, edge=False)
    g.edging(where=lambda a: abs(a) > 50)
    line = lambda a: g.line(a) / s
    slept = lambda az: step(38, 74, az) * step(158, 118, az)
    g.form(lift=lambda A, R: .0075 + .0035 * (1 - step(.03, .10, R)) + .007 * step(.12, .20, R) + .006 * slept(A) * step(.05, .10, R), cling=.62, clear=-1, ears=False)
    seed = g.rng.uniform(0, 6.3, 3)
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 40, 60, 74, 90, 110, 130, 180], [line(0) + .046, line(40) + .044, line(60) + .058, line(74) + .066, line(90) + .070, line(110) + .046, line(130) + .044, line(180) + .050])

    def go(p, az, rho, d, N):
        r, a, f = rho / s, np.radians(az), np.zeros_like(p)
        f += np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * (.75 - .45 * step(.05, .11, r))[:, None]
        f[:, 1] -= .5 + .9 * step(.05, .12, r)
        ahead = 1 - step(50, 100, np.abs(az))
        f[:, 0] -= .55 * ahead * (1 - step(.11, .14, r))
        # Slept on: it goes up and back there, and stays.
        press = slept(az) * step(.05, .10, r)
        f[:, 1] += 1.05 * press
        f[:, 2] += .85 * press
        return f + women.swayers(g, az, d, .11 * s, .34, seed)
    for b, (k0, k1) in enumerate(((.90, 1.), (.70, .86), (.48, .64), (.24, .42), (.03, .18))):
        az, r = [], []
        for k in (k0, k1) if b in (1, 2) else ((k0 + k1) / 2,):
            a_, r_ = women.ring(g, .0225, lambda a, k=k: line(a) * k)
            az.append(a_), r.append(r_)
        az, r = np.concatenate(az), np.concatenate(r)
        long_ = np.interp(np.abs(az), [0, 60, 90, 130, 180], [.090, .105, .115, .110, .115]) * s * g.rng.uniform(.75, 1.2, len(az))
        paths = women.hem(g, g.comb_out(az, r, go, long_, steps=18, keep=.5), lambda a: low(a) + g.rng.uniform(-.012, .010))
        g.layer(paths, .024 * g.rng.uniform(.75, 1.3, len(az)), women.LOCKS, odds=women.MIXED, off=-.0066 + .0015 * b + g.rng.uniform(-.0006, .0010, len(az)), segs=5, wide=3 if b > 1 else 2,
                shade=.95 + .015 * b + g.rng.normal(0, .07, len(az)), emerge=.012, early=0., sway=.14, lifts=lambda d: .002 * (d / .07) ** 2)
    strays(g, 14, .07)


def cut(number, seed, how, greasy=0.):
    g = Groom("human_m", seed=seed)
    how(g)
    if greasy:          # darker and duller where it leaves the scalp
        for part in g.parts:
            _, rho, _ = g.h.flat(part[0])
            part[4][:] = part[4] * (1 - greasy * (1 - step(.07, .21, rho / g.size)))
    path = OUT / ("folk_m_%d.glb" % number)
    print("folk_m", number, g.finish(path, sheen=.30 + .2 * greasy))
    if not Path(str(path) + ".import").exists():
        Path(str(path) + ".import").write_text(face_imports.like("hair/human_m_1.glb"))


if __name__ == "__main__":
    measured("human_m")
    cut(1, 811, unwashed, .38)
    cut(2, 2229, women.pixie)
