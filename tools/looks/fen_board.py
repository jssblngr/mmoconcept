"""The review boards of the Minou (fen in the files), as the game wears them: same light, same scale for everybody of a body.

    GODOT=<4.7.2> python3 tools/looks/fen_board.py [heads worn coats pair]

Writes docs/art/looks/faces: <body>.jpg, <body>-worn.jpg, fen-coats.jpg and fen-pair.jpg. Needs the faces built
(fen_build.py) and the project imported once.
"""
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

from face_board import OUT, board, play, shoot
from fen_people import PEOPLE

C = 560
BODY = dict(fen_f="the Minou woman", fen_m="the Minou man")
WIDE = dict(fen_f=2.0, fen_m=2.45)
MANY = {b: len([k for k in PEOPLE if k.startswith(b)]) for b in BODY}       # faces
# face_worn.gd measures a picture in heads, from the figure's head bone to its top: metres, and how far up the eyes are.
HEAD = dict(fen_f=(1.80 - 1.5488, .62), fen_m=(1.85 - 1.6588, .47))


def names(body):
    return ["The painted face (0)"] + ["%d · %s · %s" % (i, PEOPLE["%s_%d" % (body, i)]["name"], PEOPLE["%s_%d" % (body, i)]["who"]) for i in range(1, MANY[body] + 1)]


def one(body, face, **a):
    return dict(body=body, guise=[face] + [0] * 8, **a)


def together(jobs):
    """Several pictures at once, three abreast."""
    with ThreadPoolExecutor(3) as pool:
        return list(pool.map(lambda j: shoot(*j), jobs))


def heads(body):
    views = (("Front", 180, 0), ("Three-quarter", 215, 0), ("Side", 270, 0), ("Back", 0, 0), ("From above", 205, 50))
    ims = together([([one(body, k, turn=t, pitch=p, wide=WIDE[body], up=.50) for k in range(MANY[body] + 1)], MANY[body] + 1, C) for _, t, p in views])
    board(OUT / (body + ".jpg"), "New faces for %s, beside the painted one" % BODY[body], names(body), [(v[0], im) for v, im in zip(views, ims)])


def worn(body):
    kinds = [("On the full body, standing", dict(turn=200, full=True)), ("Running", dict(turn=215, full=True, clip="Run", at=.2)),
             ("Swinging", dict(turn=215, wide=WIDE[body] + .5, up=.35, clip="Swing", at=.35)), ("With the painted hood raised", dict(turn=195, hood=True, wide=WIDE[body])),
             ("An ear turning, as they do when standing", dict(turn=180, wide=WIDE[body], up=.5, clip="Idle", at=.97))]
    ims = together([([one(body, k, **a) for k in range(MANY[body] + 1)], MANY[body] + 1, C) for _, a in kinds])
    rows = [(k[0], im) for k, im in zip(kinds, ims)]
    for z in (18, 11):
        im = play(body, MANY[body] + 1, z)
        c, m = im.height, 3 if z == 18 else 2
        wide = Image.new("RGB", (C * (MANY[body] + 1), c * m), (39, 54, 58))
        big = im.resize((im.width * m, im.height * m), Image.NEAREST)
        for k in range(MANY[body] + 1):
            wide.paste(im.crop((k * c, 0, k * c + c, c)), (k * C + 10, c * (m - 1) // 2))
            wide.paste(big.crop((k * c * m, 0, k * c * m + min(c * m, C - c - 20), c * m)), (k * C + c + 20, 0))
        rows.append(("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (z, "three" if m == 3 else "two"), wide))
    board(OUT / (body + "-worn.jpg"), "The same faces on the body, and as small as they are in play", names(body), rows)


# Every pattern on all the faces of each body, one to a picture, in coats none of them came in: (coat, marking or 0 for the coat's own, eyes).
COATS = [("Plain", 9, 0, 11), ("Points", 4, 2, 6), ("Shirtfront", 10, 0, 4), ("Rosettes", 14, 3, 17), ("Tiger", 5, 1, 7), ("Spots", 12, 0, 18), ("Patchwork", 6, 1, 5), ("Smoke", 17, 0, 10)]


def coats():
    jobs = []
    for body, shift in (("fen_f", 0), ("fen_f", 2), ("fen_m", 1), ("fen_m", 3)):
        items = []
        for i, (_, coat, mark, eyes) in enumerate(COATS):
            guise = [0] * 9
            guise[0], guise[1], guise[6], guise[7], guise[8] = (i + shift) % MANY[body] + 1, coat, i + 1, eyes, mark
            items.append(dict(body=body, guise=guise, turn=205, pitch=0, wide=WIDE[body], up=.5))
        jobs.append((items, 8, C))
    ims = together(jobs)
    board(OUT / "fen-coats.jpg", "Every pattern on two faces of each body, in coats they did not come in", [c[0] for c in COATS], [(t, im) for t, im in zip(("Women", "Women, other faces", "Men", "Men, other faces"), ims)])


def pair():
    """Woman above man, for the question whether they can be told apart at a glance."""
    ims = together([([one(b, k, turn=t, pitch=0, wide=.60 / HEAD[b][0], up=HEAD[b][1]) for k in range(1, MANY[b] + 1)], MANY[b], C) for t in (180, 215) for b in BODY])
    board(OUT / "fen-pair.jpg", "Women and men, at the same scale", [""] * max(MANY.values()), [(c, im) for c, im in zip(("Women", "Men", "Women, turned", "Men, turned"), ims)])


if __name__ == "__main__":
    for what in sys.argv[1:] or ("heads", "worn", "coats", "pair"):
        if what in ("coats", "pair"):
            globals()[what]()
        else:
            for b in BODY:
                globals()[what](b)
