"""Makes the front of the Dwarf man's clothes, which the painting never saw behind his beard (after face_cut.py dwarf_m).

    python3 tools/looks/dwarf_mend.py

His beard, its two plaits and their gold rings are one skin with his tunic and cloak. face_cut.py takes them off and leaves a
hole from throat to belly. This writes game/art/painted/faces/dwarf_m_mend.glb, which game/face.gd hangs with any new face:
  the chest   one smooth sheet of his tunic, from cloak to cloak, laced to the throat. It runs on a hair beneath the painted
              linen that stays, with the very same place in the picture, so the ragged edge of the cut doesn't show;
  the band    a collar of the knotwork from the tunic's own hem;
  two rolls   the edges of the cloak turned in, from behind the neck down to the brooch and to the yellow trim, and sewn all
              along to the edge the cut left;
  a lining    inside the band, where one looks down beside the neck.
It has no picture of its own: every place in it is a place in the figure's own (borrowed), so it is dyed with the outfit.
Then it measures the collar again, for the necks to stay inside (people/dwarf_m.npz).

Places on the front of the figure are (across, height) in metres, his right being +.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.interpolate import PchipInterpolator, RBFInterpolator
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import face_cut
import face_mend
from face_bodies import BODIES
from lib import A, pic, pm

BODY = "dwarf_m"
X, Z, THICK = BODIES[BODY]["neck"]
# The linen that is clean on either side of the plaits: past these seams (height, across) the painting is his own tunic.
RIGHT, LEFT = BODIES[BODY]["seams"]
LACES = (.0165, -.0370)          # the strip with the lacing, and
RUNGS = .107                    # how far down the same strip is clean again: three rungs of it
LOW, FOLD = .868, 1.065         # the sheet's foot, behind the belt; and from here up it leans in to the neck
THROAT, RISE = 1.147, 2.6       # the collar's edge in front, and how it climbs to the sides
# How far the sheet runs on beneath his own linen, and above that in under the cloak: (height, across), either side.
WIDE = [(.868, .112), (1.040, .113), (1.070, .108), (1.110, .101), (1.160, .108), (1.200, .112)]
TALL = .024                     # the rows of its corners are about so far apart
SKIRT = (.868, .618, .745), (.868, .567, .735)      # the skirt's clean linen, front and back: laid from this height on, between these two


def cross(a, b):
    return a[0] * b[1] - a[1] * b[0]


def height(line, y):
    return np.interp(y, *np.array(line).T)


# ---- the figure's own cloth, flat from in front or from behind ---------------------------------------------------------


class Painted:
    """What of the figure is seen from one side, laid flat: triangles as (across, height), with their places in the picture."""
    def __init__(self, p, tris, uv, front, where, dyed):
        n = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        c = p[tris].mean(1)
        s = -1 if front else 1
        m = (n[:, 2] * s > .12) & (c[:, 2] * s > 0) & (c[:, 0] > where[0]) & (c[:, 0] < where[1]) & (c[:, 1] > where[2]) & (c[:, 1] < where[3]) & ~dyed
        i = np.nonzero(m)[0]
        self.xy, self.uv, self.z = p[tris[i]][..., :2], uv[tris[i]], p[tris[i]][..., 2] * s
        order = np.argsort(self.z.mean(1))             # the furthest out last
        self.xy, self.uv, self.z = self.xy[order], self.uv[order], self.z[order]
        self.low, self.high = self.xy.min(1), self.xy.max(1)
        self.seen = self.top()

    def top(self):
        """Only what nothing else lies over: each triangle's middle is looked at from outside."""
        c = self.xy.mean(1)
        zc = self.z.mean(1)
        a, b = self.xy[:, 1] - self.xy[:, 0], self.xy[:, 2] - self.xy[:, 0]
        d = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]
        ok = np.ones(len(c), bool)
        for k in range(len(c)):
            q = c[k] - self.xy[:, 0]
            s, t = (q[:, 0] * b[:, 1] - q[:, 1] * b[:, 0]) / d, (a[:, 0] * q[:, 1] - a[:, 1] * q[:, 0]) / d
            on = (s >= 0) & (t >= 0) & (s + t <= 1)
            z = self.z[:, 0] + s * (self.z[:, 1] - self.z[:, 0]) + t * (self.z[:, 2] - self.z[:, 0])
            ok[k] = not (on & (z > zc[k] + .003)).any()
        return ok


def clipped(tri, window):
    """The part of a triangle inside another, as corners in shares of the window's own three."""
    a, b, c = window
    m = np.array([b - a, c - a]).T
    d = m[0, 0] * m[1, 1] - m[0, 1] * m[1, 0]
    if abs(d) < 1e-12:
        return None
    s = np.linalg.solve(m, (tri - a).T).T
    poly = [np.r_[1 - q.sum(), q] for q in s]
    for k in range(3):
        out = []
        for i in range(len(poly)):
            u, v = poly[i], poly[(i + 1) % len(poly)]
            if u[k] >= 0:
                out.append(u)
            if (u[k] >= 0) != (v[k] >= 0):
                out.append(u + (v - u) * (u[k] / (u[k] - v[k])))
        poly = out
        if len(poly) < 3:
            return None
    return np.array(poly)


def joined(polys, flat, maps, near):
    """Neighbouring pieces that lie in the picture as one, made one: (corners, map). polys: corners in shares of the window."""
    left, out = list(range(len(polys))), []
    while left:
        i = max(left, key=lambda k: abs(area(flat[k])))
        one = lambda k: np.abs(np.c_[flat[k], np.ones(len(flat[k]))] @ (maps[k] - maps[i])).max() < near
        same = [k for k in left if k == i or polys[k].shape[1] == polys[i].shape[1] and one(k)]
        ring = outline([polys[k] for k in same], [flat[k] for k in same]) if len(same) > 1 else None
        if ring is None:
            same, ring = [i], polys[i]
        out.append((ring, maps[i]))
        left = [k for k in left if k not in same]
    return out


def area(q):
    return sum(cross(q[k] - q[0], q[k + 1] - q[0]) for k in range(1, len(q) - 1))


def outline(polys, flat):
    """The edge round pieces that touch, if it is one plain ring; else None."""
    corner, way = {}, {}
    for p, q in zip(polys, flat):
        p = p if area(q) > 0 else p[::-1]
        names = [tuple(np.round(k, 4)) for k in p]
        corner.update(zip(names, p))
        for a, b in zip(names, names[1:] + names[:1]):
            if a == b:
                continue
            if way.get(b) and a in way[b]:
                way[b].remove(a)
            else:
                way.setdefault(a, []).append(b)
    way = {a: b for a, b in way.items() if b}
    if any(len(b) > 1 for b in way.values()):
        return None
    ring = [next(iter(way))]
    while way.get(ring[-1]) and way[ring[-1]][0] != ring[0] and len(ring) <= len(way):
        ring.append(way[ring[-1]][0])
    if len(ring) != len(way) or not way.get(ring[-1]):
        return None
    ring = np.array([corner[k] for k in ring])
    # Corners that lie on a straight line between their neighbours are not needed.
    keep = [k for k in range(len(ring)) if np.linalg.norm(np.cross((ring[k] - ring[k - 1])[:3], (ring[(k + 1) % len(ring)] - ring[k])[:3])) > 1e-4]
    return ring[keep] if len(keep) > 2 else None


def ears(q):
    """Triangles for a plain ring of corners."""
    left, out = list(range(len(q))), []
    s = np.sign(area(q)) or 1
    while len(left) > 3:
        best = None
        for k in range(len(left)):
            a, b, c = left[k - 1], left[k], left[(k + 1) % len(left)]
            much = cross(q[b] - q[a], q[c] - q[a]) * s
            if much <= 1e-12:
                continue
            others = [q[j] for j in left if j not in (a, b, c)]
            if any(min(cross(q[b] - q[a], o - q[a]) * s, cross(q[c] - q[b], o - q[b]) * s, cross(q[a] - q[c], o - q[c]) * s) > -1e-12 for o in others):
                continue
            slim = much / max(((q[b] - q[a]) ** 2).sum(), ((q[c] - q[b]) ** 2).sum(), ((q[a] - q[c]) ** 2).sum())
            if best is None or slim > best[0]:
                best = (slim, k)
        k = best[1] if best else 1
        out.append([left[k - 1], left[k], left[(k + 1) % len(left)]])
        del left[k]
    return np.array(out + [left])


class Cloth:
    """New cloth: patches of three corners, each covered with the painted triangles that lie where it says."""
    def __init__(self):
        self.v, self.n, self.t, self.w, self.f, self.count, self.bare = [], [], [], [], [], 0, 0
        self.loose = 1.5                               # dots of the picture: two pieces whose places agree so well are one

    def patch(self, of, source, v, n, w):
        """source: where in `of` its three corners lie. v, n, w: their places, normals and bones."""
        low, high = source.min(0), source.max(0)
        near = np.nonzero(of.seen & (of.low < high).all(1) & (of.high > low).all(1))[0]
        whole = abs(cross(source[1] - source[0], source[2] - source[0]))
        got, done = [], 0.
        for i in near[::-1]:
            poly = clipped(of.xy[i], source)
            if poly is None:
                continue
            q = poly @ source
            much = abs(area(q)) / 1
            if much < 1e-9 + whole * .001:
                continue
            got.append((i, poly, q)), (done := done + much)
        if done < whole * .985 and len(of.xy):          # a chink in the painted skin: the nearest cloth lies behind it
            self.bare += 1
            i = near[-1] if len(near) else np.linalg.norm(of.xy.mean(1) - source.mean(0), axis=1).argmin()
            if got:
                i = max(got, key=lambda k: abs(area(k[2])))[0]
            got.append((i, np.eye(3), source))
            v = np.concatenate([v, v - n * .0006])
            n, w = np.concatenate([n, n]), np.concatenate([w, w])
            got = [(j, np.c_[q, q * 0] if k < len(got) - 1 else np.c_[q * 0, q], at) for k, (j, q, at) in enumerate(got)]
        maps = []
        for i, _, _ in got:
            a, b, c = of.xy[i]
            m = np.linalg.solve(np.c_[[a, b, c], np.ones(3)], of.uv[i])
            maps.append(m)
        for poly, m in joined([k[1] for k in got], [k[2] for k in got], maps, self.loose / 2048):
            q = poly[:, :3] @ source + (poly[:, 3:] @ source if poly.shape[1] > 3 else 0)
            self.v.append(poly @ v), self.n.append(poly @ n), self.t.append(np.c_[q, np.ones(len(q))] @ m), self.w.append(poly @ w)
            face = ears(q)
            side = np.cross(self.v[-1][face[0][1]] - self.v[-1][face[0][0]], self.v[-1][face[0][2]] - self.v[-1][face[0][0]]) @ self.n[-1][0]
            self.f.append((face if side > 0 else face[:, ::-1]) + self.count)
            self.count += len(poly)

    def sheet(self, of, V, source, W, out=None):
        """A grid of corners, (rows, columns, ...). out: which way is outside."""
        du, dv = np.gradient(V, axis=1), np.gradient(V, axis=0)
        N = np.cross(du, dv)
        N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[..., None]
        if (N * out).sum() < 0:
            N = -N
        for i in range(len(V) - 1):
            for j in range(V.shape[1] - 1):
                for corner in (((i, j), (i, j + 1), (i + 1, j + 1)), ((i, j), (i + 1, j + 1), (i + 1, j))):
                    k = tuple(np.array(corner).T)
                    self.patch(of, source[k], V[k], N[k], W[k])


# ---- the chest -----------------------------------------------------------------------------------------------------------


def collar_line(x):
    """Where the sheet ends round the neck: (height, depth) for a place across it. Past the neck's sides it lies under the cloak."""
    r = THICK + .012
    a = np.minimum(np.abs(x) / r, .93)
    past = np.maximum(np.abs(x) - .078, 0)              # over the shoulder it falls away again
    return THROAT + RISE * np.minimum(np.abs(x), .078) ** 2 - 1.3 * past, Z - r * np.sqrt(1 - a ** 2) + .25 * np.maximum(np.abs(x) - .93 * r, 0)


def shape(p, tris, keep):
    """How far out the chest stands (z, by across and height): through the linen that stays and the lacing, up to the collar."""
    c = p[tris].mean(1)
    n = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    front = (n[:, 2] < -.5) & (c[:, 2] < -.08)
    linen = keep & front & (c[:, 1] > .872) & (c[:, 1] < 1.075) & (np.abs(c[:, 0]) < .125)
    laces = front & (c[:, 1] > .875) & (c[:, 1] < 1.055) & (c[:, 0] < .018) & (c[:, 0] > -.034)
    at = [c[linen] + [0, 0, .0012], c[laces] + [0, 0, .002]]
    # Up at the collar, and under the cloak on both sides: well inside it.
    x = np.linspace(-.076, .076, 21)
    y, z = collar_line(x)
    at.append(np.stack([x, y, z], 1))
    cloak = keep & (c[:, 2] < -.03) & (np.abs(c[:, 0]) > .095) & (np.abs(c[:, 0]) < .15) & (c[:, 1] > 1.09) & (c[:, 1] < 1.18)
    at.append(c[cloak] + [0, 0, .028])
    at = np.concatenate(at)
    print("   the chest rests on %d places of linen, %d of lacing, %d of cloak" % (linen.sum(), laces.sum(), cloak.sum()))
    return RBFInterpolator(at[:, :2], at[:, 2], smoothing=3e-5, kernel="thin_plate_spline", neighbors=120)


def wave(v, start, low, high):
    """Up and down between two heights of the skirt, from the upper one at `start`."""
    return low + np.abs((v - start) % (2 * (high - low)) - (high - low))


def chest(cloth, of, skirt, z, weigh):
    # Rows by how far up the cloth they lie: the height itself, and above FOLD the way along it as it leans in to the neck.
    y = np.linspace(FOLD, THROAT, 400)
    way = FOLD + np.r_[0, np.cumsum(np.hypot(np.diff(y), np.diff(z(np.c_[y * 0 - .008, y]))))]
    top = way[-1]

    def rows(*stops):
        stops = [LOW] + [k for k in sorted(stops) if LOW < k < top] + [top]
        return np.concatenate([np.linspace(a, b, max(2, round((b - a) / TALL) + 1))[:-1] for a, b in zip(stops, stops[1:])] + [[top]])

    def lay(r, left, right, many, cover):
        """Columns between two lines. cover: for places (across, way up) on the new sheet, where they are in the painting."""
        middle = np.where(r < FOLD, r, np.interp(r, way, y))
        lift = np.clip((r - 1.09) / (top - 1.09), 0, 1) ** 1.5
        f = np.linspace(0, 1, many + 1)
        x = np.broadcast_to(left(r) if callable(left) else left, r.shape)[:, None] * (1 - f) + np.broadcast_to(right(r) if callable(right) else right, r.shape)[:, None] * f
        high = middle[:, None] + lift[:, None] * (collar_line(x)[0] - THROAT)
        V = np.stack([x, high, z(np.stack([x, high], -1).reshape(-1, 2)).reshape(x.shape)], -1)
        W = weigh(V)
        v = np.repeat(r[:, None], many + 1, 1)
        for low, up, where, at in cover:
            i = np.nonzero((r > low - 1e-6) & (r < up + 1e-6))[0]
            if len(i) > 1:
                cloth.sheet(where, V[i], np.stack(at(x[i], v[i]), -1), W[i], [0, 0, -1])
    his_right, his_left = (lambda r: height(RIGHT, r)), (lambda r: height(LEFT, r))
    far = lambda r: height(WIDE, np.where(r < FOLD, r, np.interp(r, way, y)))
    (a, b, c), (d, e, g) = SKIRT
    r = rows(FOLD, a + c - b, a + 2 * (c - b), d + g - e, d + 2 * (g - e), 1.018, 1.018 + RUNGS)
    own = lambda x, v: (x, v)
    # Between his own linen and the lacing the skirt lends some, and all across above: its right front on his right, its back
    # on his left. His own is carried on beneath what stays of it, out to where the cloak hides it.
    fore, back = lambda x, v: (.045 + x - LACES[0], wave(v, a, b, c)), lambda x, v: (x + .035, wave(v, d, e, g))
    lay(r, far, his_right, 2, [(LOW, FOLD, of, own), (FOLD, 9, of, fore)])
    lay(r, his_right, LACES[0], 3, [(LOW, 9, of, fore)])
    lay(r, LACES[1], his_left, 2, [(LOW, 9, skirt, back)])
    lay(r, his_left, lambda q: -far(q), 2, [(LOW, FOLD, of, own), (FOLD, 9, skirt, back)])
    # The lacing begins again every three rungs.
    lay(r, *LACES, 2, [(LOW, 1.018, of, own), (1.018, 1.018 + RUNGS, of, lambda x, v: (x - .0025, v - RUNGS)), (1.018 + RUNGS, 9, of, lambda x, v: (x - .005, v - 2 * RUNGS))])


# ---- the band, and the cloak's edges ---------------------------------------------------------------------------------------


def band(cloth, of, z, weigh):
    """A strip of the hem's knotwork round the neck, a little thick, turned in over its upper edge."""
    turn = np.radians(np.linspace(-105, 105, 17))
    r = THICK + .012
    x = r * np.sin(turn)
    y = THROAT + RISE * np.minimum(np.abs(x), .1) ** 2
    path = np.stack([X + x, y, Z - r * np.cos(turn)], 1)
    out = np.stack([np.sin(turn), 0 * turn, -np.cos(turn)], 1)
    # Along the chest the cloth falls forward from the collar: the band lies on it.
    lean = np.array([[0, -.92, 0]]) + out * .52
    lean /= np.linalg.norm(lean, axis=1)[:, None]
    face = np.cross(np.gradient(path, axis=0), lean)
    face /= np.linalg.norm(face, axis=1)[:, None]
    face *= np.sign((face * out).sum(1))[:, None]
    # Across it: (how far down the cloth, how far out), and where on the hem that is.
    section = [(.0245, -.0035, .5165), (.0240, .0022, .5195), (.0125, .0038, .5345), (.0005, .0026, .5510), (-.0010, -.0010, .5535), (.0060, -.0050, .5470)]
    V = np.stack([path + lean * a + face * b for a, b, _ in section])
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    along = np.abs(along - along[-1] / 2) * 1.02
    s = np.stack([np.stack([.030 + along, np.full(len(turn), h) + .030 * (along - .05)], -1) for _, _, h in section])
    W = weigh(V)
    half = len(turn) // 2
    for i in (np.arange(half + 1), np.arange(half, len(turn))):
        cloth.sheet(of, V[:, i], s[:, i], W[:, i], out[i].mean(0))


def lining(cloth, of, weigh):
    """Linen inside the band, down and in to the neck: when he turns, the gap beside his neck shows this and no dark hole. The
    necks are not measured against it (main): they stand in front of it."""
    turn = np.radians(np.linspace(-125, 125, 17))
    x = THICK * np.sin(turn)
    y = THROAT + RISE * np.minimum(np.abs(x), .1) ** 2
    ring = lambda r, down: np.stack([X + r * np.sin(turn), y - down, Z - r * np.cos(turn)], 1)
    V = np.stack([ring(THICK + .0125, .004), ring(THICK + .004, .016), ring(THICK - .012, .034)])
    s = np.stack([np.stack([.075 + .45 * THICK * turn, np.full(len(turn), h)], -1) for h in (.700, .686, .664)])
    # Seen from above and from the middle.
    cloth.sheet(of, V, s, weigh(V), [0, 1, 0])


ROLLS = {
    # Along the edge the cut left, from behind the neck down to the brooch, and down to the trim on his left:
    # (across, height, depth, half as wide, half as thick).
    "right": [(.074, 1.200, .036, .012, .007), (.080, 1.199, .010, .017, .010), (.087, 1.191, -.025, .020, .012), (.097, 1.179, -.058, .023, .012), (.101, 1.160, -.089, .023, .012), (.090, 1.139, -.113, .020, .012), (.083, 1.117, -.127, .017, .011), (.087, 1.097, -.133, .014, .010), (.103, 1.079, -.134, .010, .007)],
    "left": [(-.074, 1.201, .040, .012, .007), (-.079, 1.198, .012, .017, .010), (-.088, 1.193, -.022, .020, .012), (-.096, 1.185, -.055, .022, .012), (-.100, 1.168, -.088, .024, .013), (-.099, 1.147, -.114, .023, .013), (-.092, 1.127, -.132, .020, .012), (-.093, 1.108, -.138, .016, .010), (-.107, 1.090, -.139, .010, .007)],
}
# The crest of the great fold on his back (across, height), whose light lies along the crest of each roll.
CREST = [(-.121, 1.138), (-.063, 1.096), (.000, 1.066), (.021, 1.062), (.084, 1.079), (.146, 1.121)]


def roll(cloth, of, line, edge, load):
    """edge: the corners of the torn edge beside it, in order, and load: what bones each goes with. The roll goes with them, and
    a strip runs from inside it to every one of them, so that nothing opens between the two however he moves."""
    q = np.array(line)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]
    at = np.linspace(0, t[-1], 9)
    q = PchipInterpolator(t, q)(at)
    path = q[:, :3]
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None]
    # Its outer side looks up and away from the middle of the chest.
    out = path - np.array([X, 1.02, 0])
    out -= (out * way).sum(1)[:, None] * way
    out /= np.linalg.norm(out, axis=1)[:, None]
    side = np.cross(way, out)
    a = np.radians([-150, -95, -48, 0, 48, 95, 150])     # nothing sees its underside
    wide = q[:, 3] * (1 + .10 * np.sin(at / .022))
    V = path[:, None] + np.sin(a)[None, :, None] * wide[:, None, None] * side[:, None] + (np.cos(a)[None] * q[:, 4:5])[..., None] * out[:, None]
    N = np.sin(a)[None, :, None] / wide[:, None, None] * side[:, None] + (np.cos(a)[None] / q[:, 4:5])[..., None] * out[:, None]
    N /= np.linalg.norm(N, axis=2)[..., None]
    c = np.array(CREST)
    ct = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    along = ct[-1] / 2 - at[-1] / 2 + at
    crest = PchipInterpolator(ct, c)(along)
    s = np.stack([np.repeat(crest[:, :1], len(a), 1), crest[:, 1:] + np.sign(q[0, 0]) * np.sin(a / 1.9)[None] * .021], -1)
    d, i = cKDTree(edge).query(path, k=4)
    k = 1 / (d + .004)
    w = (load[i] * k[..., None]).sum(1) / k.sum(1)[:, None]
    for _ in range(2):
        w = np.concatenate([w[:1], (w[:-2] + 2 * w[1:-1] + w[2:]) / 4, w[-1:]])
    W = np.repeat(w[:, None], len(a), 1)
    # The strip: each corner of the edge to the nearest place on the line inside the roll.
    fine = np.linspace(0, len(path) - 1, 97)
    inner, weight = (np.stack([np.interp(fine, range(len(path)), y) for y in x.T], 1) for x in (path, w))
    j = cKDTree(inner).query(edge)[1]
    strip = np.stack([edge, inner[j] - .3 * np.interp(fine[j], range(len(path)), q[:, 4])[:, None] * out[np.rint(fine[j]).astype(int)]], 1)
    held_ = np.stack([load, weight[j]], 1)
    run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(edge, axis=0), axis=1))]
    mid = PchipInterpolator(ct, c)(np.clip(ct[-1] / 2 - run[-1] / 2 + run, 0, ct[-1]))
    place = np.stack([mid + [0, .022], mid + [0, .004]], 1)
    for i in range(len(edge) - 1):
        for corner in (((i, 0), (i + 1, 0), (i + 1, 1)), ((i, 0), (i + 1, 1), (i, 1))):
            k = tuple(np.array(corner).T)
            v = strip[k]
            face = np.cross(v[1] - v[0], v[2] - v[0])
            if np.linalg.norm(face) > 1e-7:
                face *= np.sign(face @ out[int(np.rint(fine[j[i]]))]) / np.linalg.norm(face)
                cloth.patch(of, place[k], v, np.tile(face, (3, 1)), held_[k])
    for i in range(len(V) - 1):
        for j in range(len(a) - 1):
            for corner in (((i, j), (i, j + 1), (i + 1, j + 1)), ((i, j), (i + 1, j + 1), (i + 1, j))):
                k = tuple(np.array(corner).T)
                cloth.patch(of, s[k], V[k], N[k], W[k])


def clean(cloth, of, p, tris, held, red):
    """The cloak where the beard's red ran on to it: the very same skin, with clean wool from the crest behind."""
    print("   %d triangles of stained cloak made clean" % red.sum())
    n = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    smooth = np.zeros_like(p)
    for k in range(3):
        np.add.at(smooth, tris[:, k], n)
    smooth /= np.maximum(np.linalg.norm(smooth, axis=1), 1e-12)[:, None]
    for t in tris[red]:
        v = p[t]
        x, y, z = v.T
        # Laid flat from the side: along the shoulder by depth and across, up by height.
        s = np.stack([np.sign(x.mean()) * (.055 + (z + .06) * .55), 1.105 + (y - 1.165) * .55 + (np.abs(x) - .11) * -.4], 1)
        cloth.patch(of, s, v, smooth[t], held[t])


# ---- all of it ----------------------------------------------------------------------------------------------------------


def main():
    uv, joints, weights, tris, bones, p = pm.load(A / (BODY + ".glb"))
    dots = cv2.imread(str(A / "faces" / (BODY + "_cut.png")), 0)
    at = (uv[tris].mean(1) * len(dots)).astype(int).clip(0, len(dots) - 1)
    keep = dots[at[:, 1], at[:, 0]] < 128
    held = np.stack([(weights * (joints == b)).sum(1) for b in range(len(bones))], 1)
    chest_ = np.eye(len(bones))[bones.index("Chest")]
    c = p[tris].mean(1)
    # What is dyed with his hair and beard can't be lent: a white beard would leave white specks in the lacing.
    look = cv2.imread(str(A / (BODY + "_look.png")), -1)[..., [2, 3]].max(2) / 255
    dyed = face_cut.colours(look[..., None], uv[tris])[:, 0] > .06
    front = Painted(p, tris, uv, True, (-.2, .2, .49, 1.12), dyed)
    rear = Painted(p, tris, uv, False, (-.18, .18, .98, 1.19), dyed)
    skirt = Painted(p, tris, uv, False, (-.14, .16, .53, .78), dyed)

    linen = keep & (c[:, 2] < -.08) & (np.abs(c[:, 0]) < .125) & (c[:, 1] > .87) & (c[:, 1] < 1.075)
    known = np.concatenate([c[linen], [[x, y, -.15] for x in np.linspace(-.05, .05, 6) for y in np.linspace(.88, 1.1, 12)]])
    load = np.concatenate([held[tris[linen]].mean(1), np.tile(chest_, (72, 1))])
    tree = cKDTree(known[:, :2])

    wool = np.unique(tris[keep & (c[:, 1] > 1.07) & (c[:, 2] < .09)])
    round_ = cKDTree(p[wool])

    def of_wool(V):
        d, i = round_.query(V.reshape(-1, 3), k=10)
        k = 1 / (d + .008)
        return ((held[wool][i] * k[..., None]).sum(1) / k.sum(1)[:, None]).reshape(V.shape[:-1] + (-1,))

    def of_linen(V):
        """Beside his own linen it moves as that does. Above, the painted tunic and cloak were one skin: the new one goes with
        the chest in the middle and more and more with the cloak as it nears it, so that neither comes through the other."""
        d, i = tree.query(V[..., :2].reshape(-1, 2), k=6)
        k = 1 / (d + .003) ** 2
        w = (load[i] * k[..., None]).sum(1) / k.sum(1)[:, None]
        x, y = np.abs(V[..., 0]).reshape(-1), V[..., 1].reshape(-1)
        step = lambda q, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((q - a) / (b - a), 0, 1))[:, None]
        near = step(x, np.interp(y, [1.05, 1.10, 1.15], [.045, .052, .068]), np.interp(y, [1.05, 1.10, 1.15], [.100, .088, .090]))
        high = chest_ + (of_wool(V).reshape(len(w), -1) - chest_) * near
        return (w + (high - w) * step(y, 1.045, 1.085)).reshape(V.shape[:-1] + (-1,))

    z = shape(p, tris, keep)
    cloth = Cloth()
    chest(cloth, front, skirt, z, of_linen)
    print("   chest", sum(map(len, cloth.f)))
    band(cloth, front, z, lambda V: np.tile(chest_, V.shape[:-1] + (1,)))
    print("   band", sum(map(len, cloth.f)))
    # The edge the cut left round his neck and chest, as one ring of corners; each roll has the piece of it beside it.
    _, first, key = np.unique(p.round(5), axis=0, return_index=True, return_inverse=True)
    q, key = p[first], key.ravel()[tris]
    ring = np.array(max(face_mend.rings(key, keep), key=len))
    for side, line in ROLLS.items():
        s = 1 if side == "right" else -1
        low = min(k[1] for k in line)
        mine = (q[ring][:, 0] * s > .05) & (q[ring][:, 1] > low - .012) & (q[ring][:, 2] < .055)
        start = np.nonzero(mine & ~np.roll(mine, 1))[0]
        runs = [[r for r in np.arange(a, a + len(ring)) % len(ring)][:next((n for n in range(len(ring)) if not mine[(a + n) % len(ring)]), len(ring))] for a in start]
        run = ring[max(runs, key=len)]
        print("   the %s roll is sewn to %d corners of the edge" % (side, len(run)))
        roll(cloth, rear, line, q[run], held[first][run])
    print("   rolls", sum(map(len, cloth.f)))
    clean(cloth, rear, p, tris, held, BODIES[BODY]["stained"](c, face_cut.colours(pic(BODY), uv[tris])))
    shell = cloth.count
    lining(cloth, front, lambda V: np.tile(chest_, V.shape[:-1] + (1,)))
    v, n, t, w, f = np.concatenate(cloth.v), np.concatenate(cloth.n), np.concatenate(cloth.t), np.concatenate(cloth.w), np.concatenate(cloth.f)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    if cloth.bare:
        print("   %d patches had a chink to fill" % cloth.bare)
    # Corners that are the same are one.
    close = np.concatenate([p, v]), np.concatenate([tris[keep], f[f.max(1) < shell] + len(p)])      # without the lining
    _, first, index = np.unique(np.c_[v.round(5), t.round(5), n.round(2)], axis=0, return_index=True, return_inverse=True)
    f = index.ravel()[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    v, n, t, w = v[first], n[first], t[first], w[first]
    use = np.nonzero(w.max(0) > .004)[0]
    # face_mend.py writes it: four bones to a corner, resting where the figure's own do.
    face_mend.BODY = BODY
    face_mend.write(A / "faces" / (BODY + "_mend.glb"), v, f, t, n, w[:, use] / w[:, use].sum(1)[:, None], [bones[b] for b in use])
    face_cut.collar(BODY, *close)


if __name__ == "__main__":
    main()
