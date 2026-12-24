"""Reads people/<body>.py: what each painted body needs of a new head, and who there is.

A head is made the size of a Human's and facing straight ahead ("worked"), then put on its body: made smaller about the
middle of the skull. So one set of measures serves every body. BODY says, in metres, as the game has it (facing -z):
    title   for the boards
    figure  whose painted figure the head goes on, if not that of its own name
    eyes    the point between the eyeballs on the worked head
    neck    the middle of the neck in the collar (x, z), and how thick it is, on the figure itself
    over    where across the figure the head stands (x), if not where the painted one does
    top     where the cloth of the collar ends, if not 13 cm above scraps
    join    for a neck that meets bare painted skin and no collar: how high they meet, all round (face_join.py)
    crown   for a people whose crown is bare: how far down from the top the hair begins, all round (hair_heads.py), so that
            short hairs thin out from it
    swell   how far an even skull may stand out past the hair on its smaller side, if not what suits most (face_skull.py)
    slide   how far an ear may move to meet the hair, if not 12 mm. leaf: long ears (face_ears.py). ear: their place, if the
            hair tools give none
    chin    true if it hangs far out over a high collar, so that the neck does not pull it in
    flesh   which kept triangles are bare skin and no collar, so that the new neck may stand out past them (face_cut.py)
    fold    the inner fold of the cloak at the nape, where the painted tail left a gap (face_fold.py)
    hem     False where the collar stands so wide open that the strip hung from the neck's edge (face_build.py) would show
    mended  where a painted tail was one piece with the cloak: which cloth to take from the hair tools (face_cut.py), or a pair:
            that, and which painted cloth goes
    rest    where the figure's two bones rest
    cut     which triangles of the painted figure are its old head (face_cut.py), and scraps, the height above which
            a loose piece of cloth goes too
    tall    the figure's height (game/painted.gd)
people/<body>.npz has what was measured: the skull and hairline (face_skull.py) and the collar (face_cut.py).
"""
import importlib.util
from pathlib import Path

HERE = Path(__file__).resolve().parent / "people"
BODIES = {}
for path in sorted(HERE.glob("*.py")):
    spec = importlib.util.spec_from_file_location("people_" + path.stem, path)
    of = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(of)
    BODIES[path.stem] = dict(of.BODY, people=of.PEOPLE)


def body_of(name):
    return name.rsplit("_", 1)[0]


def measured(body):
    """What was measured of a body, as a dict."""
    import numpy as np
    path = HERE / (body + ".npz")
    return dict(np.load(path)) if path.exists() else {}


def measure(body, **more):
    import numpy as np
    np.savez_compressed(HERE / (body + ".npz"), **{**measured(body), **more})


if __name__ == "__main__":
    import sys
    for b in sys.argv[1:] or BODIES:
        print("\n".join("%s_%d" % (b, k) for k in BODIES[b]["people"]))
