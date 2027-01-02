"""Makes the shirt good where the old head was one piece with it (gear.py).

The gear bodies were modelled with the painted heads on: their plaits and scarves run into the cloth, and their throats
fill the collar. Cutting all that away leaves holes, so only what stands free is cut. The rest stays and is changed:
    what lay on the shirt   drawn flat across the place it covered, like a patch pulled tight, and painted as the shirt is
                            round about it, with the same dye
    the old throat          pressed a little way inside every one of the five new ones
    the collar              eased a little way outside them
"""
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import splu
from scipy.spatial import cKDTree

from face_glb import surfaces
from lib import A, doc

# cover: how far from old skin a new throat may be and still stand in for it, metres. hair: how low loose hair is looked
# for, as a share of the height of the neck. crumb: a loose piece of fewer triangles goes. wide: how far round a plait the
# shirt was painted in its shadow. reach: how deep a new neck may lie in the cloth and still push it out. also: boxes (low corner, high corner) of what else lay on the shirt.
USUAL = dict(cover=.018, hair=.62, crumb=60, wide=.022, reach=.022, also=[])
ODD = {
    "human_f": dict(wide=.060),
    "zo_f": dict(wide=.075, hair=.50),
    "halfling_m": dict(cover=.035, reach=.040),
    "halfling_f": dict(cover=.045, reach=.045, also=[((.0, .80, .0), (.12, .95, .2)), ((-.10, .79, .015), (.0, .92, .2))]),
}
# As in game/face.gd NECKS, which says what they are.
NECKS = {"halfling_f": dict(start=.940, join=.862, to=.788, top=(.045, .061, .050), collar=(.034, .068, .064), x=.006, z=.0, low=.036)}
# As in game/face.gd FOOT: how much further back over his chest his head sits in these clothes, and his neck with it.
FOOT = {"elf_m": (0, 0, .0293)}
TURNS = 48                                               # how finely heights are told round the neck


class Body:
    """A gear body's mesh, its corners joined where they meet."""

    def __init__(self, path):
        import importlib
        pm = importlib.import_module("lib").pm
        self.path = path
        self.uv, self.joints, self.weights, self.tris, self.bones, self.p = pm.load(path)
        self.p = self.p.copy()
        at, self.key = np.unique(self.p.round(5), axis=0, return_inverse=True)
        self.key = self.key.ravel()
        self.n = len(at)
        self.first = np.full(self.n, -1)
        self.first[self.key[::-1]] = np.arange(len(self.p))[::-1]
        self.faces = self.key[self.tris]
        e = np.concatenate([self.faces[:, [0, 1]], self.faces[:, [1, 2]], self.faces[:, [2, 0]]])
        e = np.unique(np.sort(e, 1), axis=0)
        e = e[e[:, 0] != e[:, 1]]
        self.near = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (self.n, self.n)).tocsr()

    def of(self, *names):
        """How much each corner follows the bones that start with these."""
        out = np.zeros(len(self.p))
        for i, b in enumerate(self.bones):
            if b.startswith(names):
                out += (self.weights * (self.joints == i)).sum(1)
        return out

    @property
    def at(self):
        return self.p[self.first]

    def move(self, to):
        self.p = to[self.key]

    def normals(self):
        a, b, c = (self.p[self.tris[:, i]] for i in range(3))
        m = np.cross(b - a, c - a)
        out = np.zeros((self.n, 3))
        for i in range(3):
            np.add.at(out, self.faces[:, i], m)
        return (out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None])[self.key]

    def touching(self, some):
        """The joined corners of some triangles."""
        out = np.zeros(self.n, bool)
        out[self.faces[some].ravel()] = True
        return out

    def save(self, path, moved, again):
        """The same file with places, and where they changed normals and bones, put in."""
        j, d, base = doc(self.path)
        for node in j["nodes"]:
            if node.get("name") == "Outfit":
                at = j["meshes"][node["mesh"]]["primitives"][0]["attributes"]

        def put(name, rows, kind, which):
            a = j["accessors"][at[name]]
            v = j["bufferViews"][a["bufferView"]]
            rows = rows.astype(kind)
            step = v.get("byteStride", 0) or rows[0].nbytes
            start = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
            for i in np.nonzero(which)[0]:
                d[start + i * step:start + i * step + rows[i].nbytes] = rows[i].tobytes()
        put("POSITION", self.p, "<f4", moved)
        put("NORMAL", self.normals(), "<f4", moved)
        put("JOINTS_0", self.joints, {5121: "u1", 5123: "<u2"}[j["accessors"][at["JOINTS_0"]]["componentType"]], again)
        put("WEIGHTS_0", self.weights, "<f4", again)
        path.write_bytes(d)


# Whose upper body is lopsided, and which side is the good one (-1: x below 0). A scarf lay on the other.
EVEN = {"halfling_f": -1}
FACING = .03                                             # how many metres off a place that faces quite another way counts


def side_by_side(body, p):
    """How much of each place on the bad side takes after the good one: the shoulder and the chest, not the arm or belt."""
    x = -EVEN[body] * p[:, 0]
    return smooth(.62, .70, p[:, 1]) * (1 - smooth(.125, .175, x)) * (1 - smooth(.030, .065, p[:, 2])) * (x > 0)


def mirrored(p):
    return p * (-1, 1, 1)


def level(b, body, gone, at):
    """The bad shoulder drawn onto the good one's mirror image."""
    good = ~gone & (EVEN[body] * at[b.faces].mean(1)[:, 0] > -.01)
    w = np.random.default_rng(1).dirichlet((1, 1, 1), 24)
    q = np.einsum("kc,tcu->tku", w, at[b.faces[good]]).reshape(-1, 3)
    # Outer cloth goes to outer cloth: which way a place faces counts too.
    old = b.p
    b.move(at)
    face = b.normals()
    b.p = old
    at_face = np.zeros((b.n, 3))
    at_face[b.key] = face
    m = np.einsum("kc,tcu->tku", w, at_face[b.faces[good]]).reshape(-1, 3)
    much = side_by_side(body, at)
    i = np.nonzero(much > 0)[0]
    d, k = cKDTree(np.c_[mirrored(q), mirrored(m) * FACING]).query(np.c_[at[i], at_face[i] * FACING])
    much = np.where(d < .06, much[i], 0)[:, None]
    out = at.copy()
    out[i] += (mirrored(q[k]) - at[i]) * much
    return out


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def let_out(p, held, start, join, to, top, collar, x, z, low):
    """A new neck over a shirt, a shaped tube (game/face.gd let_out()). held: how much of each place follows the chest."""
    neck = neckness(p, held, start, z)[:, None]
    much = smooth(start, to, p[:, 1])
    wide = np.array(top) + (np.array(collar) - top) * much[:, None]
    wide = wide * (1 - .45 * smooth(to, to - .030, p[:, 1]))[:, None]
    way = p[:, [0, 2]] - (x, z)
    way = way / np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]
    deep = np.where(way[:, 1] < 0, wide[:, 0], wide[:, 1])
    r = 1 / np.sqrt((way[:, 0] / wide[:, 2]) ** 2 + (way[:, 1] / deep) ** 2)
    r = np.maximum(r, np.hypot(p[:, 0] - x, p[:, 2] - z)) * (1 - held) + r * held
    new = np.stack([x + way[:, 0] * r, p[:, 1], z + way[:, 1] * r], 1)
    out = p + (new - p) * neck
    out[:, 1] -= low * held * smooth(to, join, p[:, 1]) + low * (1 - held)
    return out


def necks(body):
    """The five new throats and collar strips: places all over them, and the way out from each."""
    from face_bodies import BODIES
    from under_neck import head_of
    out = []
    for face in range(1, 6):
        p, t = surfaces(A / "faces" / ("%s_%d.glb" % (body, face)))[0][:2]
        if body in FOOT:
            p = head_of(body, face)[0]
        if body in NECKS:
            top = BODIES[body]["rest"]["Head"][1]
            p = let_out(p, np.clip((top + .013 - p[:, 1]) / .026, 0, 1), **NECKS[body])
        w = np.random.default_rng(0).dirichlet((1, 1, 1), 12)
        m = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        m /= np.maximum(np.linalg.norm(m, axis=1), 1e-12)[:, None]
        q = np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3)
        out.append((cKDTree(q), q, np.repeat(m, 12, 0)))
    return out


def turned(c, mid):
    """Which way round the neck each place is, as one of TURNS, and how far from its middle."""
    x, z = c[:, 0] - mid[0], c[:, 2] - mid[1]
    return ((np.arctan2(x, -z) / (2 * np.pi) + .5) * TURNS).astype(int) % TURNS, np.hypot(x, z)


def rim(new, mid, reach):
    """How far down the shortest of the five new throats comes, all round."""
    out = np.full(TURNS, -9.)
    for _, q, _ in new:
        i, r = turned(q, mid)
        low = np.full(TURNS, 9.)
        np.minimum.at(low, i[r < reach], q[r < reach][:, 1])
        out = np.maximum(out, low)
    return np.maximum(np.maximum(out, np.roll(out, 1)), np.roll(out, -1))


def collar_top(c, cloth, mid, reach):
    """How high the shirt stands round the neck, evened out so that no scrap counts."""
    i, r = turned(c, mid)
    ok = cloth & (r < reach)
    top = np.array([np.percentile(c[ok & (i == k), 1], 90) if (ok & (i == k)).sum() > 3 else np.nan for k in range(TURNS)])
    wide = np.array([top[(np.arange(k - 4, k + 5)) % TURNS] for k in range(TURNS)])
    return np.nanmedian(wide, 1)


def off(new, c, wide):
    """How far each point stands outside a new throat, and which way out is there. Not a number where it isn't beside one."""
    tree, q, m = new
    far, i = tree.query(c, k=8, distance_upper_bound=wide)
    ok = np.isfinite(far)
    i = np.where(ok, i, 0)
    n = (m[i] * ok[..., None]).sum(1)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    d = c - (q[i] * ok[..., None]).sum(1) / np.maximum(ok.sum(1), 1)[:, None]
    s = (d * n).sum(1)
    aside = np.linalg.norm(d - s[:, None] * n, axis=1)
    return np.where(ok[:, 0] & (aside < .010), s, np.nan), n


def eased(b, some, shift, rounds=10):
    """A shift of some corners, let out softly into those beside them."""
    many = np.maximum(np.asarray(b.near.sum(1)).ravel(), 1)[:, None]
    out = shift.copy()
    for _ in range(rounds):
        out = np.where(some[:, None], shift, b.near @ out / many * .82)
    return out


def mend(body, src, colours, tone, pic, garment):
    """Returns the mended body, which triangles go, which were on the shirt, and what moved."""
    rule = {**USUAL, **ODD.get(body, {})}
    b = Body(src / (body + "_gear.glb"))
    tris, c = b.tris, b.p[b.tris].mean(1)
    head, arm = b.of("Head", "Ear")[tris].mean(1), b.of("Arm", "Elbow", "Roll", "Hand")[tris].mean(1)
    own = colours(tone, b.uv[tris])
    skin, hair = own[:, 0], own[:, 1]
    cloth = colours(garment, b.uv[tris]).max(1)
    neck = b.p[tris[head > .5]][:, :, 1].min()
    high = c[:, 1] > neck * rule["hair"]
    new = necks(body)
    # What is head goes, and what's left hanging in the air by it.
    gone = head > .5
    lay = (hair > .3) & (skin < .5) & high & (arm < .3) & ~gone
    for low, top in rule["also"]:
        lay |= ((c > low) & (c < top)).all(1) & (cloth < .6) & ~gone
    many = np.maximum(np.asarray(b.near.sum(1)).ravel(), 1)
    side = sides(b.faces)
    beside = np.maximum(np.asarray(side.sum(1)).ravel(), 1)
    for _ in range(4):
        share = side @ lay.astype(float) / beside
        lay = ~gone & high & np.where(share > .6, True, np.where(share < .3, False, lay))
    rest = ~gone & ~lay
    # A patch needs shirt round it to be pulled to. What has none goes, and so does old skin well up a new throat.
    old_throat = rest & (skin > .3) & (cloth < .5) & (c[:, 1] > neck * .85) & (arm < .5)
    from face_bodies import BODIES
    mid, thick = BODIES[body]["neck"][:2], BODIES[body]["neck"][2]
    mid = np.add(mid, FOOT.get(body, (0, 0, 0))[::2])
    i, r = turned(c, mid)
    close = r < thick * 2.2
    far = np.max([n[0].query(c)[0] for n in new], 0)
    bare = (skin > .3) & (cloth < .5) & (arm < .3) & close & (c[:, 1] > rim(new, mid, thick * 2.2)[i] + .004)
    gone |= bare & (far < np.where(c[:, 1] > neck, .035, rule["cover"]))
    top = collar_top(c, rest & (cloth > .9) & (skin < .2) & (c[:, 1] > neck * .85), mid, thick * 2.6)[i]
    # A scarf or the end of a plait in the air behind the neck. Lower down it is on the shirt, and is made good.
    nape = b.p[tris[head > .5]].mean(1)
    nape = np.percentile(nape[turned(nape, mid)[1] < thick * 1.3][:, 1], 3)
    gone |= (r < thick * 3.8) & (c[:, 1] > np.maximum(top + .010, nape - .02)) & (skin < .3) & (arm < .3)
    lay &= ~gone
    rest &= ~gone
    left = np.nonzero(rest | lay)[0]
    _, piece = connected_components(side[left][:, left], False)
    held = np.bincount(piece, rest[left] & (cloth[left] > .5))
    _, was = connected_components(side, False)
    small = (np.bincount(piece)[piece] < rule["crumb"]) & (np.bincount(was)[was][left] > np.bincount(piece)[piece])
    gone[left[(small | (held[piece] == 0) & lay[left]) & high[left]]] = True
    lay &= ~gone
    rest &= ~gone
    # Pull the patches tight.
    at = b.at
    free = b.touching(lay) & ~b.touching(rest)
    f = np.nonzero(free)[0]
    fixed = b.touching(rest)
    if len(f):
        inner = b.near[f][:, f]
        out = b.near[f][:, np.nonzero(fixed)[0]]
        total = np.asarray(inner.sum(1)).ravel() + np.asarray(out.sum(1)).ravel()
        lap = (diags(total + 1e-7) - inner).tocsc()
        at[f] = splu(lap).solve(out @ at[np.nonzero(fixed)[0]] + 1e-7 * at[f])
    # They hang from the bones the shirt beside them does.
    again = np.zeros(len(b.p), bool)
    if len(f):
        keep = np.nonzero(fixed)[0]
        shirt = keep[(b.of("Head", "Ear")[b.first][keep] < .1)]
        like = shirt[cKDTree(at[shirt]).query(at[f])[1]]
        take = np.full(b.n, -1)
        take[f] = b.first[like]
        again = take[b.key] >= 0
        b.joints[again] = b.joints[take[b.key][again]]
        b.weights[again] = b.weights[take[b.key][again]]
    # The old throat goes inside the new ones and the collar outside them.
    throat = b.touching(old_throat & rest)
    collar = b.touching(rest & ~old_throat & (arm < .5) | lay) & (at[:, 1] > neck * .85)
    throat &= ~collar
    for turn in range(3):
        push = np.zeros((b.n, 3))
        for n in new:
            for which, way, gap, reach in ((throat, -1, .005, .030), (collar, 1, .0035, rule["reach"])):
                i = np.nonzero(which)[0]
                d, m = off(n, at[i], max(.035, rule["reach"]))
                need = np.where(np.isfinite(d) & (np.abs(d) < reach), np.maximum(0, gap - way * d), 0)
                more = way * m * need[:, None]
                better = need > np.linalg.norm(push[i], axis=1)
                push[i[better]] = more[better]
        some = np.linalg.norm(push, axis=1) > 0
        at += eased(b, some, push) * (at[:, 1] > neck * .8)[:, None]
    # The cutting followed the triangles, in teeth. The new edge is drawn out even.
    keep = ~gone
    e = np.sort(np.concatenate([b.faces[:, [0, 1]], b.faces[:, [1, 2]], b.faces[:, [2, 0]]]), 1)
    e, i = np.unique(e, axis=0, return_inverse=True)
    stays, all_of = (np.bincount(i.ravel(), np.tile(w, 3), len(e)) for w in (keep.astype(float), np.ones(len(keep))))
    e = e[(stays == 1) & (all_of > 1)]
    line = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (b.n, b.n)).tocsr()
    count = np.asarray(line.sum(1)).ravel()
    edge = count >= 2
    was = at.copy()
    for _ in range(14):
        at[edge] += .5 * ((line @ at) / np.maximum(count, 1)[:, None] - at)[edge]
    at = was + eased(b, edge, at - was, 3)
    if body in EVEN:
        at = level(b, body, gone, at)
    changed = np.linalg.norm(at - b.at, axis=1) > 1e-6
    b.move(at)
    return b, gone, lay, changed[b.key], again, rule


def sides(faces):
    e = np.sort(np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]), 1)
    _, i = np.unique(e, axis=0, return_inverse=True)
    n = len(faces)
    m = coo_matrix((np.ones(3 * n), (i.ravel(), np.tile(np.arange(n), 3)))).tocsr()
    out = (m.T @ m).tocsr()
    out.setdiag(0)
    out.eliminate_zeros()
    return out


def match(b, body, gone, spread, picture, relief, garment, tone):
    """The bad shoulder painted as the good one's mirror image, dyes and all."""
    size = garment.shape[0]
    m = corners(spread, b, gone.astype(float), size)
    n = len(b.tris)
    way = spread(b.uv[b.tris].reshape(-1, 2), np.arange(3 * n).reshape(-1, 3), b.normals()[b.tris].reshape(-1, 3), size)
    on, p = (m[..., 3] > 0) & (m[..., 4] < .1), m[..., :3]
    much = np.zeros((size, size), np.float32)
    much[on] = side_by_side(body, p[on])
    want, good = on & (much > 0), on & (EVEN[body] * p[..., 0] > -.004)
    d, i = cKDTree(np.c_[mirrored(p[good]), mirrored(way[good]) * FACING]).query(np.c_[p[want], way[want] * FACING], k=4)
    w = 1 / np.maximum(d, .0008) ** 2
    w = (w / w.sum(1, keepdims=True))[..., None]
    a = much[want][:, None]
    soft = cv2.resize(picture, (size, size), interpolation=cv2.INTER_AREA)
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    out = []
    for x in (soft, garment, tone):
        y = x.astype(np.float32)
        y[want] = y[want] * (1 - a) + (x[good].astype(np.float32)[i] * w).sum(1) * a
        out.append(y[near[0], near[1]])
    held = np.where(want, much, 0)[near[0], near[1]]
    big = picture.shape[0]
    a = cv2.resize(held, (big, big), interpolation=cv2.INTER_LINEAR)[..., None]
    a = np.minimum(1, a * 4)
    picture = (picture * (1 - a) + cv2.resize(out[0], (big, big), interpolation=cv2.INTER_CUBIC) * a).clip(0, 255).round().astype(np.uint8)
    a = cv2.resize(held, relief.shape[:2], interpolation=cv2.INTER_LINEAR)[..., None]
    relief = (relief * (1 - a) + np.array([255, 128, 128], np.float32) * a).clip(0, 255).round().astype(np.uint8)
    k = held[..., None] > 0
    return picture, relief, np.where(k, out[1], garment).round().astype(np.uint8), np.where(k, out[2], tone).round().astype(np.uint8)


def even_necks(body, spread, faces=range(1, 6)):
    """A picture of each new face for over a shirt. Its own has a broad shadow painted under the jaw, for a neck in a
    deep collar: on a bare one that is a dark sash. Here the neck is one tone, darker only close under the jaw."""
    from face_bodies import BODIES
    n = NECKS[body]
    y0 = BODIES[body]["rest"]["Head"][1]
    for face in faces:
        name = A / "faces" / ("%s_%d" % (body, face))
        p, tris, uv = surfaces(Path(str(name) + ".glb"))[0]
        im = cv2.imread(str(name) + "_color.jpg").astype(np.float32)
        size = im.shape[0]
        held = np.clip((y0 + .013 - p[:, 1]) / .026, 0, 1)
        neck = neckness(p, held, n["start"], n["z"])
        m = spread(uv, tris, np.column_stack([neck, p[:, 1], np.ones(len(p))]), size)
        on = m[..., 2] > 0
        # Between shapes in the picture there is nothing to weigh.
        a = np.where(on, m[..., 0], 0).astype(np.float32)
        a = cv2.GaussianBlur(a, (0, 0), 5)
        clean = on & (m[..., 0] > .9) & (m[..., 1] > n["to"] + .005) & (m[..., 1] < n["to"] + .035)
        skin = np.median(im[clean], 0)
        w = on.astype(np.float32)
        low = cv2.GaussianBlur(im * w[..., None], (0, 0), 12) / np.maximum(cv2.GaussianBlur(w, (0, 0), 12), 1e-3)[..., None]
        under = 1 - .20 * smooth(n["join"] - .035, n["join"] + .012, m[..., 1])
        want = skin * under[..., None]
        new = want + (im - low) * .8
        out = im * (1 - a[..., None]) + new * a[..., None]
        cv2.imwrite(str(name) + "_neck_color.jpg", out.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])


def neckness(p, held, start, z):
    """How much of each place is neck: what follows the chest, and the nape and the sides below the ears."""
    return np.maximum(held, smooth(start + .012, start - .022, p[:, 1]) * smooth(z - .030, z + .004, p[:, 2]))


def repaint(b, lay, gone, rule, spread, picture, relief, garment, tone):
    """The patches, and the shadow round them, painted as the clean shirt nearest them is. garment: the dye mask with how far
    a cloak draws it in; both follow. Everything at the size of the garment mask but the picture and its relief."""
    size = garment.shape[0]
    kind = np.zeros(len(b.p))
    mark = np.zeros(len(b.tris))
    mark[lay], mark[gone] = 1, 2
    m = corners(spread, b, mark, size)
    on, p, what = m[..., 3] > 0, m[..., :3], m[..., 4]
    patch = on & (np.abs(what - 1) < .1)
    if not patch.any():
        return picture, relief, garment, tone
    soft = cv2.resize(picture, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32)
    cloth = garment[..., :3].max(-1) > 200
    skin, hair = tone[..., 0] > 100, tone[..., 1] > 40
    whole = on & (what < .1)
    far = np.full((size, size), 9., np.float32)
    far[whole] = cKDTree(p[patch][::3]).query(p[whole])[0]
    shade = whole & ~skin & (far < rule["wide"])
    clean = whole & cloth & ~hair & (far > rule["wide"]) & (far < .16)
    # A ragged edge of the shadow, not a drawn one.
    paint = patch | shade
    src = cKDTree(p[clean])
    d, i = src.query(p[paint], k=24)
    w = 1 / np.maximum(d, .004) ** 2
    w /= w.sum(1, keepdims=True)
    mean = (soft[clean][i] * w[..., None]).sum(1)
    # Its weave: how one clean place differs from those round it, taken from as far the other way.
    grain = soft - cv2.GaussianBlur(soft, (0, 0), 9)
    pick = i[:, 7]
    out = mean + np.clip(grain[clean][pick], -26, 26) * .8
    new = soft.copy()
    new[paint] = out
    g = garment.copy()
    g[paint] = (garment[clean][i].astype(np.float32) * w[..., None]).sum(1).round()
    t = tone.copy()
    t[paint] = 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    held = paint[near[0], near[1]]
    wide = cv2.dilate(held.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    new, g, t = (x[near[0], near[1]] if x is new else np.where(held[..., None], x[near[0], near[1]], x) for x in (new, g, t))
    big = picture.shape[0]
    a = cv2.GaussianBlur(cv2.resize(held.astype(np.float32), (big, big), interpolation=cv2.INTER_LINEAR), (0, 0), 1.2)[..., None]
    picture = (picture * (1 - a) + cv2.resize(new, (big, big), interpolation=cv2.INTER_CUBIC) * a).clip(0, 255).round().astype(np.uint8)
    big = relief.shape[0]
    a = cv2.resize(held.astype(np.float32), (big, big), interpolation=cv2.INTER_LINEAR)[..., None]
    relief = (relief * (1 - a) + np.array([255, 128, 128], np.float32) * a).clip(0, 255).round().astype(np.uint8)
    return picture, relief, g.astype(np.uint8), t.astype(np.uint8)


def corners(spread, b, mark, size):
    """Where each texel is on the mended body, and the mark of its triangle."""
    n = len(b.tris)
    p = b.p[b.tris].reshape(-1, 3)
    values = np.column_stack([p, np.ones(3 * n), np.repeat(mark, 3)])
    return spread(b.uv[b.tris].reshape(-1, 2), np.arange(3 * n).reshape(-1, 3), values, size)
