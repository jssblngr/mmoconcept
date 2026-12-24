"""The beards, by the number that is saved (game/beard.gd). Every number judged by eye is here.

Each function grows one on a Beard (beard_groom.py). t is across, 0 the middle of the chin and 1 the front of the ear. Lengths
are in metres on the Human man.
"""
import numpy as np

line = lambda *p: (lambda x: float(np.interp(x, [q[0] for q in p], [q[1] for q in p])))
TUFTS = ("tuft0", "tuft1", "tuft2", "tuft3")


def row(b, ts, low=None, top=None, length=.05, width=.027, strips=TUFTS, middle=None, drift=0., jitter=.004, sway=.0, shade=1., **k):
    """One row of tufts on the form. low: how far above its lower end they take root, or top: how far below the edge on the cheek.
    middle: also one in the very middle, of this strip."""
    f = lambda v, t: v(t) if callable(v) else v
    for i, t in enumerate(ts):
        L = np.interp(t, b.t, b.L) / b.s
        a = max(L - f(low, t), .003) if low is not None else min(f(top, t), max(L - .012, .002))
        a = max(a + b.rng.uniform(-1, 1) * jitter * (1. if low is not None else .5), .001)
        b.lay(t, a * b.s, f(length, t) * b.rng.uniform(.92, 1.08), f(width, t) * b.rng.uniform(.94, 1.08), strips[b.rng.integers(len(strips))],
              drift=f(drift, t) + b.rng.normal(0, .010), flip=bool(b.rng.random() < .5), sway=sway, shade=shade * b.rng.uniform(.94, 1.06), tilt=b.rng.uniform(-.12, .12), **k)
    if middle:
        L = b.L[0] / b.s
        a = max(L - f(low, 0), .003) if low is not None else f(top, 0)
        b.lay(0., a * b.s, f(length, 0) * 1.06, f(width, 0) * 1.1, middle, middle=True, sway=sway, shade=shade * 1.04, **k)


def lip(b, width=.020, length=.030, off=(.0012, .003, .006), strip="tuft3"):
    """The small tuft under the lip, where a full beard begins in the middle."""
    b.lay(0., -.001 * b.s, length, width, strip, middle=True, off=off, segs=4, taper=([0, .3, 1], [.62, 1., .9]), shade=1.04)


def moustache(b, size=1., long=1., curl=1.):
    """The shared one: full, brushed to the sides, and into the beard at the corners of the mouth."""
    root = ([0, .10, .34, .72, 1], [.24, .62, 1., .92, .62])
    b.tash([(.560, .462), (.590, .446), (.618, .416)], [(.002 * long, -.014 * long, -.001), (-.002 * long, -.012 * long, 0)], .016 * size, "tash1", segs=5, off=.0025, shade=.84, flip=True, taper=root)
    b.tash([(.502, .470), (.535, .471), (.574, .459), (.608, .432)], [(.004 * long, -.012 * long, .001), (.003 * long, -.013 * long, .000)], .021 * size, "tash0", segs=7, off=.0040, bulge=.28, taper=root)
    b.tash([(.548, .478), (.574, .470), (.602, .448), (.622, .424)], [(.006 * long, -.010 * long, .001), (.006 * long, -.010 * curl, .000)], .014 * size, "tash1", segs=6, off=.0062, shade=1.06, bulge=.24, sink=.005, ease=.45,
           taper=([0, .3, .6, 1], [.10, .7, 1., .7]))


def full(b):
    """A full beard, three fingers below the chin, round at the end."""
    b.form(hem=line((0, .056), (.25, .053), (.45, .045), (.60, .037), (.75, .029), (.9, .020), (1, .012)), wide=line((0, 1), (.012, 1.01), (.03, .95), (.06, .74)),
           out=line((0, .0), (.014, .005), (.035, .005), (.06, -.002)), thick=line((0, .012), (.3, .012), (.5, .010), (.7, .0065), (.85, .004), (1, .0015)))
    b.body()
    b.under()
    row(b, (.10, .25, .40, .55, .70, .84, .96), low=.040, length=line((0, .056), (.6, .046), (1, .034)), width=line((0, .027), (.7, .026), (1, .020)), middle="tuft0", off=(-.003, .001, .002))
    row(b, (.17, .33, .49, .64, .78, .91), low=.068, length=line((0, .058), (.6, .048), (1, .038)), width=line((0, .027), (.7, .025), (1, .018)), middle="tuft2", off=(-.002, .002, .003))
    row(b, (.10, .24, .40, .56, .71, .85), top=line((0, .005), (.3, .003), (1, .005)), length=line((0, .046), (.6, .048), (1, .044)), width=line((0, .024), (.6, .022), (1, .016)), off=(-.001, .0025, .004))
    lip(b)
    b.fringe()
    moustache(b)


def two_plaits(b):
    """The Dwarf's of the painting: a thick curling beard out of which two plaits fall to the belt, each through a broad gold ring."""
    b.form(hem=line((0, .026), (.12, .034), (.30, .050), (.45, .058), (.60, .050), (.75, .040), (.9, .026), (1, .014)), wide=line((0, 1), (.015, 1.05), (.035, 1.0), (.07, .84)),
           out=line((0, .002), (.015, .010), (.04, .012), (.07, .008)), thick=line((0, .017), (.3, .018), (.6, .016), (.8, .010), (1, .003)))
    b.body()
    b.under(ts=(.52, .68, .82, .95))
    # The plaits come from either side of the chin, and lean a little outward on the way down.
    start = b.on(.22, b.L[int(.22 * 40)] - .034 * b.s, .001 * b.s)[0]
    C, L = b.line(start, [(.004, .040), (.010, .100), (.016, .160), (.020, .215), (.022, .272)], clear=.020)
    at = .55
    row(b, (.36, .50, .64, .78, .92), low=.044, length=line((0, .060), (.6, .054), (1, .040)), width=line((0, .030), (.7, .028), (1, .020)), off=(-.003, .002, .005))
    row(b, (.10,), low=.030, length=.052, width=.026, off=(-.003, .000, .001), middle="tuft1")
    row(b, (), low=.052, length=.050, width=.034, off=(-.002, .003, .003), middle="tuft2")
    b.plait(C[:int(len(C) * at)], L * at, .049, 4.5, sway=(.0, .35), taper=(.92, .84))
    b.tail(C, at + .04, L * (.96 - at), .0215, sway=(.4, .9))
    b.ring(C, at + .015, .0232, .034, sway=.38)
    row(b, (.28, .43, .57, .71, .85), low=.074, length=line((0, .056), (.6, .056), (1, .044)), width=line((0, .029), (.7, .027), (1, .019)), off=(-.002, .004, .006))
    row(b, (.13,), low=.050, length=.046, width=.026, off=(-.002, .004, .005), drift=.06)
    row(b, (.08, .22, .38, .55, .71, .86), top=line((0, .004), (.3, .003), (1, .005)), length=line((0, .044), (.3, .050), (.6, .056), (1, .050)), width=line((0, .025), (.6, .026), (1, .018)), off=(-.001, .005, .008))
    lip(b, width=.024, length=.040, off=(.0012, .006, .010))
    b.fringe(up=.007)
    # Great moustaches, swept out past the cheeks with their ends turned up.
    root = ([0, .08, .30, .66, .86, 1], [.34, .72, 1., .82, .56, .34])
    b.tash([(.556, .466), (.590, .452), (.622, .420)], [(.006, -.016, -.002), (.006, -.014, -.001)], .020, "tash1", segs=6, off=.006, shade=.82, flip=True, taper=root)
    b.tash([(.502, .472), (.535, .474), (.575, .462), (.612, .436)], [(.010, -.014, .002), (.016, -.006, .002), (.014, .006, .001), (.007, .012, 0)], .026, "tash0", segs=9, off=.0085, bulge=.40, taper=root)
    b.tash([(.545, .484), (.572, .478), (.600, .462), (.624, .444)], [(.012, -.006, .002), (.016, .002, .002), (.010, .010, .001)], .018, "tash1", segs=8, off=.0125, shade=1.06, bulge=.30, sink=.008, ease=.45, taper=([0, .3, .6, .86, 1], [.10, .7, 1., .6, .36]))


STYLES = {7: full, 9: two_plaits}
