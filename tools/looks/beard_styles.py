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
    """A full beard, two or three fingers below the chin, round at the end."""
    b.form(hem=line((0, .031), (.25, .030), (.45, .027), (.60, .023), (.75, .019), (.9, .014), (1, .009)), wide=line((0, 1), (.010, 1.01), (.022, .95), (.036, .80)),
           out=line((0, .0), (.010, .004), (.022, .004), (.036, -.001)), thick=line((0, .012), (.3, .012), (.5, .010), (.7, .0065), (.85, .004), (1, .0015)))
    b.body()
    b.under()
    row(b, (.10, .25, .40, .55, .70, .84, .96), low=.034, length=line((0, .042), (.6, .038), (1, .030)), width=line((0, .026), (.7, .025), (1, .020)), middle="tuft0", off=(-.003, .001, .001))
    row(b, (.17, .33, .49, .64, .78, .91), low=.050, length=line((0, .044), (.6, .040), (1, .034)), width=line((0, .025), (.7, .024), (1, .018)), middle="tuft2", off=(-.002, .002, .003))
    row(b, (.10, .24, .40, .56, .71, .85), top=line((0, .005), (.3, .003), (1, .005)), length=line((0, .038), (.6, .042), (1, .040)), width=line((0, .023), (.6, .022), (1, .016)), off=(-.001, .0025, .004))
    lip(b)
    b.fringe()
    moustache(b)


def tight_curls(b):
    """Close and full, all of tight curls, for hair that grows in coils."""
    b.form(hem=line((0, .026), (.25, .026), (.45, .024), (.60, .021), (.75, .017), (.9, .012), (1, .007)), wide=line((0, 1), (.010, 1.02), (.020, .98), (.030, .86)),
           out=line((0, .0), (.010, .004), (.020, .004), (.030, .000)), thick=line((0, .013), (.3, .013), (.5, .012), (.7, .009), (.85, .006), (1, .002)), curl=.5)
    b.body(cols=11, rows=6, off=0., shade=1.02, end=1., low=.85, bare=.35, strip="curls", bumps=.0018, tile=.085)
    # Knots of curls over all of it, more where its outline is.
    at = [(.0, .010), (.0, .030), (.0, .050), (.13, .016), (.12, .040), (.10, .060), (.25, .006), (.26, .028), (.25, .052), (.38, .016), (.38, .040), (.37, .060), (.51, .008), (.52, .030), (.51, .052), (.64, .016), (.65, .038), (.64, .056),
          (.77, .010), (.77, .032), (.77, .052), (.89, .016), (.89, .038), (.97, .030), (.97, .052),
          (.06, .050), (.19, .052), (.32, .044), (.45, .052), (.58, .042), (.58, .022), (.71, .046), (.71, .024), (.83, .044), (.83, .022), (.93, .046), (.45, .028), (.32, .060), (.19, .030), (.06, .024)]
    for k, (t, a) in enumerate(at):
        L = np.interp(t, b.t, b.L) / b.s
        p, n = b.on(t, min(a, L * .98) * b.s, b.rng.uniform(.0012, .0036) * b.s)
        b.clump(p, n, line((0, .029), (.7, .028), (1, .022))(t), "coil%d" % (k % 2), turn=b.rng.uniform(0, 6.3), shade=b.rng.uniform(.96, 1.10), both=t > 0)
    b.fringe(strip="bristle", up=.004, down=.013)
    for k, (u, v, size) in enumerate(((.512, .470, .013), (.532, .471, .016), (.553, .468, .017), (.574, .460, .017), (.594, .446, .017), (.612, .428, .016), (.624, .407, .015))):
        p, n = b.c.at((u, v))
        b.clump(p + n * .0030 * b.s, n, size, "coil%d" % (k % 2), turn=b.rng.uniform(0, 6.3), shade=1.03)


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
    # A few hairs have come loose.
    for strip, wide, pts, lift in (("wisp0", .014, [(.018, .034), (.004, .062), (.012, .092)], .030), ("wisp1", .012, [(.046, .050), (.058, .078), (.050, .110)], .026), ("wisp0", .012, [(.030, .100), (.014, .124), (.020, .146)], .036),
                                   ("wisp1", .013, [(.062, .168), (.072, .190), (.066, .222)], .018)):
        b.lock([(x, y, 0.) for x, y in pts], wide, strip, segs=3, clear=lift, bulge=.10, sway=.5, sink=0.)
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


# ---- the other shared ones

def moustache_only(b):
    """A great moustache by itself, broad enough to be seen from far off, its ends out past the corners of the mouth and a little up."""
    root = ([0, .08, .30, .68, .88, 1], [.28, .66, 1., .86, .58, .36])
    b.tash([(.560, .464), (.592, .448), (.622, .418)], [(.006, -.012, -.001), (.006, -.010, 0)], .019, "tash1", segs=6, off=.004, shade=.84, flip=True, taper=root)
    b.tash([(.502, .470), (.535, .471), (.574, .459), (.610, .434)], [(.009, -.012, .001), (.012, -.005, .001), (.010, .004, .000), (.005, .007, 0)], .024, "tash0", segs=9, off=.0060, bulge=.36, taper=root)
    b.tash([(.545, .482), (.572, .476), (.600, .458), (.622, .438)], [(.010, -.006, .001), (.011, .001, .001), (.006, .007, .000)], .017, "tash1", segs=8, off=.0095, shade=1.06, bulge=.28, sink=.006, ease=.45, taper=([0, .3, .6, .86, 1], [.10, .7, 1., .66, .40]))
    b.tash([(.500, .462), (.530, .462), (.565, .452), (.596, .432)], [(.004, -.010, 0)], .013, "tash1", segs=5, off=.0030, shade=.80, bulge=.24, taper=root)


# A goatee's own edge: 0 the middle of the chin and 1 the corner of the mouth.
ROUND = [(0, .500, .384), (.30, .540, .376), (.55, .580, .383), (.80, .612, .402), (1, .632, .420)]
ROUND_JAW = [(0, .500, .312), (.30, .535, .313), (.55, .568, .319), (.80, .598, .334), (1, .622, .362)]
ROUND_THROAT = [(0, .500, .262), (.30, .532, .266), (.55, .562, .276), (.80, .594, .300), (1, .620, .350)]


def goatee(b):
    """Round the mouth and down to a point below the chin, the cheeks bare."""
    b.form(cheek=ROUND, jaw=ROUND_JAW, throat=ROUND_THROAT, hem=line((0, .036), (.3, .031), (.55, .020), (.8, .007), (1, .001)), wide=line((0, 1), (.012, .94), (.024, .78), (.040, .56)),
           out=line((0, .0), (.02, .006), (.045, .008), (.07, .005)), thick=line((0, .012), (.4, .011), (.7, .007), (1, .0015)))
    b.body(cols=7, rows=5)
    b.under(ts=(.15, .45, .75), width=.026)
    row(b, (.22, .50, .76), low=.034, length=line((0, .046), (.6, .036), (1, .026)), width=line((0, .026), (1, .020)), middle="tuft3", off=(-.003, .001, .002))
    row(b, (.34, .64, .88), low=.054, length=line((0, .046), (.6, .040), (1, .032)), width=line((0, .025), (1, .019)), middle="tuft0", off=(-.002, .0025, .0035))
    row(b, (.18, .46, .72, .94), top=.003, length=line((0, .042), (.5, .046), (1, .042)), width=line((0, .023), (1, .017)), off=(-.001, .003, .005))
    lip(b)
    b.fringe(cols=8)
    moustache(b, size=1.02)


# Whiskers: 0 their front edge, beside the mouth, and 1 the ear.
SIDE = [(0, .645, .408), (.22, .662, .444), (.45, .690, .500), (.72, .730, .592), (1, .771, .728)]
SIDE_JAW = [(0, .652, .352), (.22, .680, .366), (.45, .722, .402), (.72, .770, .465), (1, .800, .540)]
SIDE_THROAT = [(0, .655, .340), (.22, .692, .345), (.45, .738, .378), (.72, .784, .440), (1, .803, .535)]


def whiskers(b):
    """Broad whiskers from the ears along the jaw, brushed outward, and the chin and lip bare."""
    b.form(cheek=SIDE, jaw=SIDE_JAW, throat=SIDE_THROAT, whole=False, hem=line((0, .003), (.2, .009), (.45, .015), (.7, .015), (.88, .010), (1, .004)), wide=line((0, 1), (.008, 1.04), (.018, .97)),
           out=line((0, 0), (.04, .004)), thick=line((0, .002), (.2, .010), (.45, .017), (.7, .016), (.88, .008), (1, .0015)), curl=.6)
    b.body(cols=8, rows=5)
    b.under(ts=(.40, .62, .84), width=.030)
    row(b, (.10, .30, .50, .70, .88), low=.030, length=line((0, .032), (.5, .042), (1, .032)), width=line((0, .022), (.5, .028), (1, .020)), off=(-.003, .001, .004), drift=.10)
    row(b, (.20, .40, .60, .80), low=.050, length=line((0, .034), (.5, .046), (1, .036)), width=line((0, .022), (.5, .027), (1, .019)), off=(-.002, .004, .008), drift=.10)
    row(b, (.04, .22, .42, .64, .86), top=.003, length=line((0, .036), (.5, .050), (1, .044)), width=line((0, .019), (.5, .023), (1, .016)), off=(-.001, .003, .007), drift=.08)
    b.fringe(cols=10)


def trimmed(b):
    """Cut close, a finger's breadth, along the whole jaw: it squares the face and leaves its shape to be seen."""
    b.form(hem=line((0, .007), (.4, .006), (.7, .005), (1, .003)), wide=line((0, 1), (.007, .93)), out=line((0, 0), (.007, -.002)), thick=line((0, .0050), (.4, .0045), (.7, .0032), (1, .0012)), curl=.5)
    b.body(cols=10, rows=4, off=-.0022, shade=1.15, end=1., low=.92, bare=.75)
    b.shell(-.0006, shade=.92, start=.002)
    b.shell(.0012, shade=1.05, start=.004, shift=1, thin=.86)
    row(b, (.10, .24, .38, .52, .66, .80), low=.013, length=.017, width=line((0, .020), (1, .016)), middle="tuft2", off=(-.0055, -.0004, .0006), segs=3, jitter=.002, cover=(.35, 1.))
    b.fringe(strip="bristle", up=.004, down=.014, cols=14)
    root = ([0, .15, .5, 1], [.5, .9, 1., .8])
    b.tash([(.502, .474), (.540, .473), (.580, .460), (.612, .432), (.630, .404)], [], .017, "tash1", segs=5, off=.0022, bulge=.16, taper=root)
    b.tash([(.505, .464), (.540, .464), (.575, .452), (.602, .430)], [], .010, "tash1", segs=4, off=.0012, bulge=.14, shade=.86, taper=root, flip=True)


LONG = ("long0", "long1", "long2")


def long(b):
    """Long and combed, down to the collarbone, where it ends in points."""
    b.form(hem=line((0, .100), (.2, .094), (.4, .074), (.55, .052), (.70, .036), (.85, .023), (1, .012)), wide=line((0, 1), (.015, 1.0), (.05, .84), (.105, .46)),
           out=line((0, .0), (.015, .006), (.05, .008), (.10, .002)), thick=line((0, .012), (.3, .012), (.5, .010), (.7, .0065), (.85, .004), (1, .0015)))
    b.body(rows=6)
    b.under()
    row(b, (.10, .24, .38, .54, .70, .85, .96), low=line((0, .078), (.5, .058), (1, .040)), length=line((0, .092), (.3, .084), (.6, .058), (1, .034)), width=line((0, .028), (.7, .026), (1, .020)), middle="long1", strips=LONG, off=(-.003, .001, .001), sway=.35, segs=5, cover=(.10, 1.))
    row(b, (.16, .32, .48, .64, .79, .92), low=line((0, .112), (.5, .080), (1, .050)), length=line((0, .086), (.3, .080), (.6, .058), (1, .038)), width=line((0, .027), (.7, .025), (1, .018)), middle="long0", strips=LONG, off=(-.002, .003, .004), sway=.2, segs=5, cover=(.10, 1.))
    row(b, (.10, .24, .40, .56, .71, .85), top=line((0, .005), (.3, .003), (1, .005)), length=line((0, .062), (.4, .062), (.6, .054), (1, .044)), width=line((0, .025), (.6, .023), (1, .016)), off=(-.001, .003, .005))
    row(b, (.05, .17), top=.030, length=.066, width=.028, strips=LONG, off=(-.002, .003, .004), segs=5, cover=(.12, 1.))
    lip(b)
    b.fringe()
    moustache(b, size=1.05, long=1.2)
    return dict(hang=(.045, .140))


# ---- the Dwarf's own

def mane(b, drift=0., low=True):
    """What the Dwarves' beards have in common: the thick growth on cheeks and chin, over whatever hangs from it."""
    if low:
        row(b, (.05, .17, .31, .46, .60, .74, .88), top=line((0, .034), (.3, .036), (.6, .036), (.88, .020)), length=line((0, .058), (.6, .056), (1, .044)), width=line((0, .029), (.7, .027), (1, .019)), off=(-.002, .003, .006), drift=drift)
    row(b, (.08, .22, .38, .55, .71, .86), top=line((0, .004), (.3, .003), (1, .005)), length=line((0, .044), (.3, .050), (.6, .056), (1, .050)), width=line((0, .025), (.6, .026), (1, .018)), off=(-.001, .005, .008), drift=drift)
    lip(b, width=.024, length=.040, off=(.0012, .006, .010))
    b.fringe(up=.007)


def dwarf_form(b, hem=None, **k):
    b.form(**{**dict(hem=hem or line((0, .056), (.30, .056), (.45, .056), (.60, .048), (.75, .038), (.9, .026), (1, .014)), wide=line((0, 1), (.015, 1.05), (.035, 1.0), (.07, .84)),
           out=line((0, .002), (.015, .010), (.04, .012), (.07, .010)), thick=line((0, .017), (.3, .018), (.6, .016), (.8, .010), (1, .003))), **k})


def swept(b, size=1., out=1., up=1., low=0.):
    """Great moustaches. out: how far past the cheeks, up: how much their ends turn up, low: how much lower they hang on the way."""
    root = ([0, .08, .30, .66, .86, 1], [.34, .72, 1., .82, .56, .34])
    b.tash([(.556, .466), (.590, .452), (.622, .420)], [(.006, -.016 - low, -.002), (.006, -.014 - low, -.001)], .020 * size, "tash1", segs=6, off=.006, shade=.82, flip=True, taper=root)
    b.tash([(.502, .472), (.535, .474), (.575, .462), (.612, .436)], [(.010 * out, -.014 - low, .002), (.016 * out, -.006 - low, .002), (.014 * out, .006 * up, .001), (.007 * out, .012 * up, 0)], .026 * size, "tash0", segs=9, off=.0085, bulge=.40, taper=root)
    b.tash([(.545, .484), (.572, .478), (.600, .462), (.624, .444)], [(.012 * out, -.006 - low, .002), (.016 * out, .002 * up, .002), (.010 * out, .010 * up, .001)], .018 * size, "tash1", segs=8, off=.0125, shade=1.06, bulge=.30, sink=.008, ease=.45, taper=([0, .3, .6, .86, 1], [.10, .7, 1., .6, .36]))


def great_plait(b):
    """All of it in one plait as thick as a wrist, down to the belt, bound with cord."""
    dwarf_form(b, wide=line((0, 1), (.015, 1.03), (.035, .90), (.07, .62)))
    b.body()
    b.under(ts=(.52, .68, .82, .95))
    C, L = b.line([b.c.mid, b.c.chin[1] - .030 * b.s, b.c.chin[2] - .016 * b.s], [(0, .050), (0, .110), (0, .170), (0, .225), (0, .275)], clear=.026)
    at = .72
    row(b, (.36, .50, .64, .78, .92), low=.044, length=line((0, .060), (.6, .054), (1, .040)), width=line((0, .030), (.7, .028), (1, .020)), off=(-.003, .002, .004), drift=-.10)
    b.plait(C[:int(len(C) * at)], L * at, .078, 4.0, both=False, sway=(.0, .4), taper=(.92, .80), deep=.60)
    b.tail(C, at + .035, L * (.965 - at), .034, both=False, count=8, sway=(.5, .9), spread=1.35, curl=.014)
    b.ring(C, at + .015, .034, .026, both=False, strip="cord", sway=.45, flat=.78, turn=0.)
    mane(b, drift=-.05)
    swept(b, out=.8, up=.4, low=.004)


def forked(b):
    """Parted in the middle and combed into two great horns that turn outward at the ends."""
    dwarf_form(b, hem=line((0, .040), (.12, .050), (.30, .064), (.45, .062), (.60, .050), (.75, .038), (.9, .026), (1, .014)))
    b.body()
    b.under(ts=(.52, .68, .82, .95))
    # One horn is a bundle: its line, and how each lock lies about it (out to the side, up along it, how far from the cloth).
    horn = [(.024, .006), (.030, .060), (.040, .112), (.058, .156), (.086, .188), (.122, .200)]
    for side, up, clear, wide, strip, shade, long_ in ((.020, .000, .010, .040, "long2", .88, .90), (-.015, .006, .010, .036, "long1", .88, .96), (.013, .004, .020, .040, "long0", .98, .96), (-.007, .002, .023, .040, "long1", 1.02, 1.), (.003, -.006, .031, .038, "long0", 1.08, .98)):
        pts = []
        for i, (x, y) in enumerate(horn):
            k = i / (len(horn) - 1)
            grip = 1 - .80 * k ** 1.5          # they draw together toward the point
            pts.append((x * long_ + side * grip * (1 - .5 * k), y * long_ - up - side * grip * .9 * k, .010 + .010 * k))
        b.lock(pts, wide, strip, segs=8, clear=clear, bulge=.32, cover=(.08, 1.), sway=.55, shade=shade, taper=([0, .2, .5, .8, 1], [.80, 1., 1., .80, .62]))
    row(b, (.36, .50, .64, .78, .92), low=.044, length=line((0, .066), (.6, .058), (1, .040)), width=line((0, .030), (.7, .028), (1, .020)), off=(-.003, .002, .005), drift=.04)
    row(b, (.10, .24), low=.044, length=.066, width=.030, off=(-.003, .006, .008), drift=.10)
    mane(b, drift=.04)
    swept(b)


def to_the_belt(b):
    """Loose, brushed and heavy, as wide as his chest and down to the belt."""
    b.form(hem=line((0, .240), (.15, .234), (.30, .214), (.45, .172), (.58, .118), (.70, .074), (.82, .044), (.92, .026), (1, .014)), wide=line((0, 1), (.02, 1.06), (.08, 1.08), (.16, 1.0), (.25, .78)),
           out=line((0, .002), (.015, .010), (.05, .014), (.12, .012), (.25, .006)), thick=line((0, .017), (.3, .018), (.6, .016), (.8, .010), (1, .003)), clear=.016, curl=.15)
    b.body(rows=8, cols=11)
    b.under(ts=(.60, .74, .86, .96))
    long_ = dict(strips=LONG, segs=6, cover=(.06, 1.), sway=.7)
    row(b, (.09, .22, .35, .48), low=line((0, .100), (.5, .090)), length=line((0, .118), (.5, .104)), width=.040, middle="long1", off=(-.003, .002, .003), **long_)
    row(b, (.15, .28, .41, .55), low=line((0, .168), (.3, .150), (.55, .110)), length=line((0, .128), (.55, .104)), width=.040, middle="long0", off=(-.003, .004, .005), **{**long_, "sway": .4})
    row(b, (.10, .24, .38, .52, .66, .80, .93), low=line((0, .200), (.3, .180), (.5, .140), (.66, .080), (.8, .050), (1, .040)), length=line((0, .118), (.4, .112), (.6, .076), (1, .040)), width=line((0, .036), (.6, .032), (1, .020)), off=(-.002, .005, .007), **{**long_, "sway": .15, "segs": 5})
    row(b, (.05, .16, .29, .43, .57, .70), top=line((0, .070), (.7, .058)), length=line((0, .100), (.7, .070)), width=line((0, .034), (.7, .028)), off=(-.002, .006, .008), sway=.10, strips=LONG, segs=5, cover=(.08, 1.))
    mane(b)
    swept(b)


def ring_bound(b):
    """Gathered into one thick rope and bound with gold all the way down, swelling between the rings."""
    dwarf_form(b, wide=line((0, 1), (.015, 1.02), (.035, .84), (.07, .50)))
    b.body()
    b.under(ts=(.52, .68, .82, .95))
    C, L = b.line([b.c.mid, b.c.chin[1] - .040 * b.s, b.c.chin[2] - .014 * b.s], [(0, .050), (0, .110), (0, .170), (0, .220), (0, .262)], clear=.027)
    row(b, (.36, .50, .64, .78, .92), low=.044, length=line((0, .060), (.6, .054), (1, .040)), width=line((0, .030), (.7, .028), (1, .020)), off=(-.003, .002, .003), drift=-.16)
    row(b, (.12,), low=.036, length=.050, width=.032, off=(-.002, .003, .002), middle="tuft0")
    rings = (.10, .30, .49, .67, .83)
    for i, (u, v) in enumerate(zip(rings[:-1], rings[1:])):
        b.swell(C, u, v, .031 - .0016 * i, sway=(u * .5, v * .5))
    b.tail(C, .85, L * .15, .023, both=False, count=6, segs=3, sway=(.5, .8), spread=1.3, curl=.008)
    for i, u in enumerate(rings):
        b.ring(C, u, .0272 - .0012 * i, .023 if i else .030, both=False, sway=u * .5, sides=12)
    mane(b, drift=-.05)
    swept(b, up=1.2)


def door_knocker(b):
    """Two plaits that part under the chin and meet again in one great ring on the breast, like the knocker on a door."""
    dwarf_form(b, hem=line((0, .024), (.12, .034), (.30, .050), (.45, .056), (.60, .048), (.75, .038), (.9, .026), (1, .014)))
    b.body()
    b.under(ts=(.52, .68, .82, .95))
    start = b.on(.24, b.L[int(.24 * 40)] - .030 * b.s, .001 * b.s)[0]
    off = (b.c.mid - start[0]) / b.s
    C, L = b.line(start, [(.020, .044), (.025, .092), (.012, .136), (.012 - off, .168)], clear=.026)
    row(b, (.36, .50, .64, .78, .92), low=.044, length=line((0, .060), (.6, .054), (1, .040)), width=line((0, .030), (.7, .028), (1, .020)), off=(-.003, .002, .005))
    row(b, (.12,), low=.028, length=.040, width=.026, off=(-.003, .002, .003), middle="tuft1")
    b.plait(C, L, .042, 4.5, sway=(.0, .4), taper=(1., .86))
    D, M = b.line([b.c.mid, start[1] - .156 * b.s], [(0, .010), (0, .030), (0, .060), (0, .085), (0, .104)], clear=.024)
    b.tail(D, .22, M * .78, .030, both=False, count=7, sway=(.5, .9), spread=1.35, curl=.012)
    b.ring(D, .16, .031, .034, both=False, sway=.42, sides=12)
    mane(b)
    swept(b)


STYLES = {3: moustache_only, 4: goatee, 5: whiskers, 6: trimmed, 7: full, 8: long, 9: two_plaits, 10: great_plait, 11: forked, 12: to_the_belt, 13: ring_bound, 14: door_knocker, 15: tight_curls}
