"""The heads that can wear something, as one shape each: for whatever goes over a head (wear_mail.py coif()).

    cd game && godot --headless -s ../tools/looks/wear_heads.gd -- <folder> && cd ..
    python3 tools/looks/wear_heads.py <folder>        # writes tools/looks/wear_heads.npz, only after a face, a hairstyle or a beard changed

Each is the hull round all five faces with every hairstyle drawn in as under a hood, in metres at rest on the clothed figure's
bones. The nose and all else that looks out of an open face is left out. A place on it has two numbers, the same for every body:

turn    0 behind, a quarter on his right, half in front, and on round to 1 behind
level   0 the foot of the neck, 1 the chin, 2 the middle of the head as high as the eyes, 3 the crown

<body>        places by level (rows) and turn (columns)
<body>_beard  how far beyond that beards stand there, in metres, for four in five of their corners
<body>_marks  the heights of the foot of the neck, the chin, the mouth and the eyes, and how wide the face is
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
EYES = dict(human_m=(1.690, 1.625), human_f=(1.658, 1.605), elf_m=(1.785, 1.720), elf_f=(1.738, 1.680), dwarf_m=(1.300, 1.240), dwarf_f=(1.267, 1.213),
            halfling_m=(1.030, .966), halfling_f=(.975, .917), zo_m=(2.025, 1.940), zo_f=(2.000, 1.928))        # And the mouth.
TURNS, LEVELS = 72, 46


def read(path):
    data = path.read_bytes()
    n = int(np.frombuffer(data[:4], "<u4")[0])
    p, t = np.frombuffer(data[4:4 + 12 * n], "<f4").reshape(-1, 3).astype(float), np.frombuffer(data[4 + 12 * n:], "<i4").reshape(-1, 3)
    w = np.random.default_rng(1).dirichlet((1, 1, 1), 3)
    return np.concatenate([p, np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3)])


def far(q, ways, cone):
    """How far a cloud round a middle reaches in each of some directions."""
    r = np.linalg.norm(q, axis=1)
    u = q / np.maximum(r, 1e-9)[:, None]
    out = np.zeros(len(ways))
    for i, w in enumerate(ways):
        c = u @ w
        near = c > np.cos(cone)
        if near.any():
            out[i] = np.max(r[near] * c[near])
    return out


def shape(folder, body):
    eye, mouth = EYES[body]
    step = eye - mouth
    chin = mouth - .72 * step
    faces = [read(f) for f in sorted(folder.glob(body + "_?_Face.bin"))]
    hair = np.concatenate([read(f) for f in sorted(folder.glob(body + "_*_Hair.bin"))])
    f = np.concatenate(faces)
    wide = np.percentile(abs(f[abs(f[:, 1] - eye) < .01, 0]), 96)
    foot = chin - 1.35 * step
    front = f[abs(f[:, 1] - eye) < .02, 2].min()
    head = np.r_[f, hair[hair[:, 1] > eye - .2 * step]]
    mid = np.array([0, eye + .1 * step, (np.percentile(head[abs(head[:, 1] - eye) < .02, 2], 99.5) + front) / 2 + .004])
    # All that looks out.
    out = (abs(f[:, 0]) < .80 * wide) & (f[:, 1] > chin + .15 * step) & (f[:, 1] < eye + .7 * step) & (f[:, 2] < mid[2] - .02)
    all_ = np.r_[f[~out], hair[hair[:, 1] > eye - .5 * step]]
    all_ = all_[all_[:, 1] > foot - .03]
    all_ = np.r_[all_, all_ * [-1, 1, 1]]                                # Both sides alike.
    beards = [read(b) for b in folder.glob(body + "_*_Beard.bin")]
    neck = f[abs(f[:, 1] - (foot + chin) / 2) < .02]
    neck = neck[abs(neck[:, 0]) < .8 * wide]
    back = np.percentile(neck[:, 2], 98)
    low = np.array([0, foot, back - .058 * step / .065])
    turn = np.arange(TURNS + 1) / TURNS * 2 * np.pi
    level = np.linspace(0, 3, LEVELS)
    flat = np.stack([np.sin(turn), 0 * turn, np.cos(turn)], 1)
    rows, over = [], []
    for s in level:
        lift = max(s - 2, 0) * np.pi / 2
        y = np.interp(s, [0, 1, 2], [foot, chin, mid[1]])
        c = np.array([0, y, np.interp(s, [0, 1], [low[2], mid[2]])])
        ways = flat * np.cos(lift) + [0, np.sin(lift), 0]
        if s < 2:
            ring = all_[abs(all_[:, 1] - y) < .010 * step / .065 + .003] * [1, 0, 1] + [0, y, 0]
        else:
            ring = all_
        r = far(ring - c, ways, np.radians(9 if s < 2 else 11))
        if r.min() <= 0:
            r = np.where(r > 0, r, np.interp(turn, turn[r > 0], r[r > 0]))
        rows.append((c, ways, r))
        extra = np.zeros(len(turn))
        if beards and .8 < s < 2.3:
            for b in beards:
                q = b[abs(b[:, 1] - y) < .012] - c
                for i, w in enumerate(ways):
                    d = q @ w
                    near = d > np.cos(np.radians(12)) * np.linalg.norm(q, axis=1)
                    if near.sum() > 4:
                        extra[i] = max(extra[i], np.percentile(d[near], 80) - r[i])
        over.append(extra)
    r, over = np.array([x[2] for x in rows]), np.array(over)
    # Cloth falls from the chin and the back of the head, it doesn't follow them under.
    drop = np.r_[0, np.diff(np.interp(level, [0, 1, 2], [foot, chin, mid[1]]))]
    for i in range(LEVELS - 2, -1, -1):
        r[i] = np.maximum(r[i], r[i + 1] - 1.1 * drop[i + 1])
    soft = lambda a: ndimage.gaussian_filter(a[:, :-1], (1.0, 1.6), mode=("nearest", "wrap"))[:, np.r_[:TURNS, 0]]
    r = np.maximum(soft(r), soft(np.maximum(r, soft(r))))
    r[-1] = r[-1].mean()
    p = np.array([c + w * x[:, None] for (c, w, _), x in zip(rows, r)])
    return p.astype(np.float32), soft(np.maximum(over, 0)).astype(np.float32), np.array([foot, chin, mouth, eye, wide], np.float32)


if __name__ == "__main__":
    got = {}
    for b in EYES:
        got[b], got[b + "_beard"], got[b + "_marks"] = shape(Path(sys.argv[1]), b)
        print(b, "marks", got[b + "_marks"].round(3), "top %.3f" % got[b][-1, 0, 1], "beards up to %.0f mm" % (1000 * got[b + "_beard"].max()))
    np.savez_compressed(HERE / "wear_heads.npz", **got)
