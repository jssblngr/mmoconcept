"""The fourteen bodies as one: for whatever is worn over them (wear.py, docs/clothing.md).

    python3 tools/makehuman.py <cache>
    python3 tools/looks/wear_bodies.py <cache>        # writes tools/looks/wear_bodies.npz, only after a body changed

Every bare body comes from the same CC0 anatomy (under_fit.py), so a corner of one is the same place on all the others: the
tip of the left elbow has one number. That is what lets a garment be made once, on the Human man as his sheet is painted
(docs/art/concepts/bodies/flat/human_m.jpg), and be carried over to everybody (skirts are made on the Human woman). Kept here, all in metres, y up, facing -z:

tris, corner, uvs   the anatomy's skin and its flat layout, the same for all
arm, leg, sign      how much of a corner is arm or leg, and which half of the body it is on (-1 its left)
<base>_drawn        human_m and human_f as painted, arms hanging, which is where garments are made
<base>_along        how far down an arm a corner is: 0 the shoulder, 1 the elbow, 2 the wrist
<base>_joints       those three joints of its right arm
<body>_p            the same corners on the bones of that figure at rest, as in game/art/painted/<body>_gear.glb
<body>_w, _i        its weights, the four largest, and which of names they are
<body>_k            its height beside a man of 1.80 m
<body>_boots        how high the painted boots go, or 0 for whoever has none
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import under as U  # noqa: E402
from under_fit import Fit  # noqa: E402

OUT = HERE / "wear_bodies.npz"
BASES = ("human_m", "human_f")


def stand(cache, body, fit=None):
    new = U.rests(U.A / (body + "_gear.glb"))
    fit = fit or Fit(cache, body, new)
    p, w, names, boots = U.assemble(body, fit, new, True)
    i = np.argsort(-w, 1)[:, :4]
    v = np.take_along_axis(w, i, 1)
    out = {body + "_p": p.astype("f4"), body + "_w": (v / v.sum(1, keepdims=True)).astype("f4"), body + "_i": i.astype("u1"), body + "_k": np.float32(fit.k),
           body + "_boots": np.float32(boots or 0)}
    if body == "human_m":
        a = fit.A
        out.update(tris=a.tris.astype("u2"), corner=a.corner.astype("u2"), uvs=a.uvs.astype("f4"), arm=a.arm.astype("f4"), leg=a.leg.astype("f4"), sign=a.sign.astype("i1"))
    if body in BASES:
        out.update({body + "_drawn": fit.p.astype("f4"), body + "_along": fit.along.astype("f4"), body + "_joints": np.array(fit.to, "f4")})
    return out, [n for n in names if not n.startswith("Tail")]


def main(cache, who, fits=None):
    with ProcessPoolExecutor(4) as pool:
        got = list(pool.map(stand, [cache] * len(who), who, fits or [None] * len(who)))
    names = got[0][1]
    assert all(n[:len(names)] == names or n == names for _, n in got), [n for _, n in got]
    np.savez_compressed(OUT, names=np.array(names), **{k: v for g, _ in got for k, v in g.items()})
    print("%s: %d corners, %.1f MB" % (OUT.name, len(got[0][0]["human_m_p"]), OUT.stat().st_size / 1e6))


if __name__ == "__main__":
    main(sys.argv[1], [*U.SKIN, *U.BEASTS])
