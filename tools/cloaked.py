"""The hooded traveller: everybody's first body aboard the Pebblewick packet.

Original work. Cloth is cut as flat patterns, simulated in Blender on a plain
stand-in body, then painted in the pattern's own space, so weave, hems and
embroidery follow the cloth. Boots and hands start from the painted Human M
(game/art/painted/human_m.glb), as do the skeleton, the clips, the sword and
the moonstone.

    python3 tools/cloaked.py sew WORK      # patterns and simulation, a process each
    python3 tools/cloaked.py bake WORK     # light meshes, one picture, folds and shade
    python3 tools/cloaked.py paint WORK    # colour and relief
    python3 tools/cloaked.py rig WORK      # weights, net, export

The last three take "gamemaster" as well, for the figure a game master wears: the same
cloth, sewn once, in a taller hood and other colours, with a picture of what shines on
it (docs/lore.md). What is baked for one is no use to the other, so each has a folder:

    python3 tools/cloaked.py bake WORK gamemaster      # and so on, into WORK/gamemaster

Needs bpy 5.3 and numpy with Pillow. The game never runs this.
"""
import sys, os, math, json
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game/art/painted")
BASE = os.path.join(OUT, "human_m.glb")
TAU = math.tau
SIZE = 2048
WHO = "cloaked"              # whose figure is being made: "cloaked" or "gamemaster"


def baked(work, name):
    """Where a figure keeps what was baked for it. The cloth itself is sewn once for both."""
    folder = work if WHO == "cloaked" else os.path.join(work, WHO)
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, name)


# Where each pattern lies in the picture: x, y, wide, tall in texels, from the top left.
SHEET = {
    "Cloak":   (8, 8, 1000, 860),
    "Mantle":  (8, 884, 1000, 330),
    "Hood":    (1024, 8, 660, 470),
    "Robe":    (1024, 494, 700, 860),
    "SleeveR": (8, 1230, 330, 330),
    "SleeveL": (350, 1230, 330, 330),
    "Lining":  (8, 1576, 420, 360),
    "Cowl":    (692, 1230, 316, 200),
    "Belt":    (8, 1952, 1000, 44),
    "CuffR":   (440, 1576, 270, 150),
    "CuffL":   (440, 1740, 270, 150),
    "Pouch":   (724, 1446, 284, 284),
    "Brooch":  (724, 1744, 190, 190),
    "HoodIn":  (1740, 8, 300, 220),
    "Limbs":   (1024, 1370, 1016, 670),
}


# ---------------------------------------------------------------- small tools

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise2(shape, cell, seed, wrap=False):
    """Soft value noise, 0 to 1."""
    rng = np.random.default_rng(seed)
    h, w = shape
    cy, cx = (cell, cell) if np.isscalar(cell) else cell
    gh, gw = max(2, int(math.ceil(h / cy)) + 3), max(2, int(math.ceil(w / cx)) + 3)
    g = rng.random((gh, gw))
    if wrap:
        g[:, -3:] = g[:, :3]
    y = np.arange(h) / cy
    x = np.arange(w) / cx
    y0 = y.astype(int); x0 = x.astype(int)
    fy = y - y0; fx = x - x0
    fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
    a = g[y0][:, x0]; b = g[y0][:, x0 + 1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
    fy = fy[:, None]; fx = fx[None, :]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(shape, cell, seed, octaves=4):
    out = np.zeros(shape); amp = 1.0; total = 0
    for i in range(octaves):
        c = cell / 2 ** i if np.isscalar(cell) else tuple(k / 2 ** i for k in cell)
        if (min(c) if not np.isscalar(c) else c) < 1.2:
            break
        out += noise2(shape, c, seed + i * 17) * amp
        total += amp
        amp *= .55
    return out / total


def grid(name, fn, nu, nv, closed=False):
    """A pattern of nu by nv points. fn(u, v) gives where each starts."""
    import bpy
    u = np.linspace(0, 1, nu); v = np.linspace(0, 1, nv)
    U, V = np.meshgrid(u, v)
    P = fn(U, V).reshape(-1, 3)
    cols = nu - 1 if closed else nu
    if closed:
        P = fn(U, V)[:, :-1].reshape(-1, 3)
    faces = []; uvs = []
    for j in range(nv - 1):
        for i in range(nu - 1):
            a = j * cols + i; b = j * cols + (i + 1) % cols
            c = (j + 1) * cols + (i + 1) % cols; d = (j + 1) * cols + i
            faces.append((a, d, c, b))
            uvs += [(u[i], v[j]), (u[i], v[j + 1]), (u[i + 1], v[j + 1]), (u[i + 1], v[j])]
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.tolist(), [], faces)
    layer = me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", np.array([(x, 1 - y) for x, y in uvs], dtype=np.float32).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob["nu"] = cols; ob["nv"] = nv
    return ob


def coords(ob):
    a = np.empty(len(ob.data.vertices) * 3, dtype=np.float32)
    ob.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3).astype(float)


def put(ob, P):
    ob.data.vertices.foreach_set("co", np.asarray(P, dtype=np.float32).ravel())
    ob.data.update()


def pin(ob, weights):
    g = ob.vertex_groups.new(name="Pin")
    for i, w in enumerate(np.asarray(weights).ravel()):
        if w > 0:
            g.add([i], float(min(w, 1)), "REPLACE")


def only(ob):
    import bpy
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def apply_all(ob):
    import bpy
    dep = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dep))
    ob.modifiers.clear()
    ob.data = me


def collider(ob, thick=.004, friction=12):
    m = ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = thick
    ob.collision.thickness_inner = .02
    ob.collision.cloth_friction = friction
    return m


def simulate(ob, frames=80, stiff=18, bend=.6, mass=.35, own=False, shrink=0.0, quality=5, air=1.2, pressure=0.0):
    import bpy
    m = ob.modifiers.new("Cloth", "CLOTH")
    s = m.settings
    s.quality = quality
    s.mass = mass
    s.tension_stiffness = stiff; s.compression_stiffness = stiff; s.shear_stiffness = stiff * .35
    s.bending_stiffness = bend
    s.tension_damping = 8; s.compression_damping = 8; s.shear_damping = 5; s.bending_damping = .8
    s.air_damping = air
    s.vertex_group_mass = "Pin"
    s.shrink_min = shrink
    if pressure:
        s.use_pressure = True; s.uniform_pressure_force = pressure
    c = m.collision_settings
    c.collision_quality = 3
    c.distance_min = .005
    c.use_self_collision = own
    c.self_distance_min = .005
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    scene = bpy.context.scene
    scene.frame_start = 1; scene.frame_end = frames
    import time
    began = time.time()
    for f in range(1, frames + 1):
        scene.frame_set(f)
        if f in (5, 20):
            print("  ", ob.name, "frame", f, "%.0fs" % (time.time() - began), flush=True)
    apply_all(ob)
    P = coords(ob)
    print("   sewn", ob.name, "z %.3f..%.3f  x %.3f..%.3f  y %.3f..%.3f" % (
        P[:, 2].min(), P[:, 2].max(), P[:, 0].min(), P[:, 0].max(), P[:, 1].min(), P[:, 1].max()), flush=True)


def relax(ob, times=1, amount=.5):
    """Settle the jitter a simulation leaves, on the pattern's own grid."""
    import bpy
    m = ob.modifiers.new("Smooth", "SMOOTH")
    m.factor = amount; m.iterations = times
    apply_all(ob)


# ---------------------------------------------------------------- the stand-in body

SHOULDER = {"R": (.159, -.020, 1.455), "L": (-.157, -.005, 1.455)}
ELBOW = {"R": (.214, -.031, 1.191), "L": (-.205, -.038, 1.191)}
WRIST = {"R": (.242, .054, .959), "L": (-.229, .051, .959)}
HAND = {"R": (.256, .100, .86), "L": (-.243, .092, .86)}
KNEE = {"R": (.122, .012, .488), "L": (-.088, .014, .488)}
FOOT = {"R": (.126, .035, .086), "L": (-.092, .073, .086)}


def body(name="Body", plump=0.0, arms=True, head=True, armfat=0.0):
    import bpy, bmesh
    bm = bmesh.new()

    def ball(p, r):
        r = (r, r, r) if np.isscalar(r) else r
        geom = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
        for v in geom["verts"]:
            v.co = [p[k] + v.co[k] * (r[k] + plump) for k in range(3)]

    def limb(a, b, ra, rb, extra=0.0):
        for t in np.linspace(0, 1, 14):
            ball([a[k] + (b[k] - a[k]) * t for k in range(3)], ra + (rb - ra) * t + extra)

    ball((0, -.012, 1.34), (.172, .122, .165))
    limb(SHOULDER["L"], SHOULDER["R"], .066, .066)
    ball((0, -.005, 1.10), (.150, .115, .17))
    ball((0, -.012, .93), (.168, .130, .13))
    limb((0, -.02, 1.46), (0, -.005, 1.60), .062, .058)
    if head:
        ball((0, .010, 1.685), (.088, .108, .122))
    for s in "RL":
        if arms:
            limb(SHOULDER[s], ELBOW[s], .060, .047, armfat)
            limb(ELBOW[s], WRIST[s], .046, .034, armfat)
            limb(WRIST[s], HAND[s], .036, .046, armfat * .6)
        hip = (.085 if s == "R" else -.085, 0, .87)
        limb(hip, KNEE[s], .088, .062)
        limb(KNEE[s], FOOT[s], .062, .056)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    r = ob.modifiers.new("Remesh", "REMESH"); r.mode = "VOXEL"; r.voxel_size = .011
    sm = ob.modifiers.new("Smooth", "SMOOTH"); sm.iterations = 6; sm.factor = .5
    apply_all(ob)
    return ob


def shape_of(ob):
    from mathutils.bvhtree import BVHTree
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data)
    t = BVHTree.FromBMesh(bm); bm.free()
    return t


def outline(tree, z, theta, lo=.02, centre=(0, -.01)):
    """Distance from the middle of the body to its skin at each angle."""
    from mathutils import Vector
    out = np.empty(np.shape(theta))
    it = np.nditer(theta, flags=["multi_index"])
    zz = np.broadcast_to(z, np.shape(theta))
    for t in it:
        d = Vector((math.sin(float(t)), math.cos(float(t)), 0))
        start = Vector((centre[0], centre[1], float(zz[it.multi_index]))) + d * .8
        hit = tree.ray_cast(start, -d, .8)
        out[it.multi_index] = max(lo, .8 - hit[3]) if hit[0] else lo
    return out


# ---------------------------------------------------------------- cutting and sewing

PIECES = ["Robe", "SleeveR", "SleeveL", "Cloak", "Mantle", "Hood"]


def sew(work):
    """Each garment hangs on the stand-in by itself, so they can sew at once."""
    from concurrent.futures import ThreadPoolExecutor
    import subprocess
    cores = max(1, (os.cpu_count() or 2) - 1)

    def one(k):
        # A core to itself: Blender's threads only get in each other's way here.
        hold = ["taskset", "-c", str(k % cores)] if sys.platform == "linux" else []
        return subprocess.call(hold + [sys.executable, __file__, "piece", work, PIECES[k]])
    with ThreadPoolExecutor(cores) as pool:
        if any(pool.map(one, range(len(PIECES)))):
            sys.exit("a garment failed")


def piece(work, name):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.threads_mode = "FIXED"
    bpy.context.scene.render.threads = 1
    ob = globals()["sew_" + name.rstrip("RL").lower()](name)
    np.savez_compressed(os.path.join(work, name + ".npz"), P=coords(ob), nu=ob["nu"], nv=ob["nv"], closed=name[:3] in ("Rob", "Sle"))


def sew_robe(name):
    trunk = body("Trunk", arms=False, head=False)
    tree = shape_of(trunk)
    # u runs round from the back seam, v from collar to hem. The front laps.
    WAIST = 1.085

    def robe(U, V):
        th = U * TAU - math.pi                    # 0 is front
        z = 1.53 - V * (1.53 - .245)
        n = len(V)
        rows = V[:, 0]; ths = th[0, :]
        base = np.stack([outline(tree, 1.53 - r * (1.53 - .245), ths) for r in rows])
        # Legs must not shape the skirt: from the hips down it falls free.
        hips = outline(tree, .95, ths) + .012
        below = smooth(1.0, .90, z)
        r = base * (1 - below) + hips[None, :] * below
        r = r + .012
        # Gathered at the belt, full at the hem.
        full = smooth(WAIST, .25, z)
        ripple = np.sin(th * 13 + 1.3 * np.sin(th * 3)) * .5 + np.sin(th * 7 + 2.1) * .5
        r = r + full * (.085 + .030 * np.cos(th * 2)) + ripple * (.010 * smooth(1.16, WAIST, z) * smooth(WAIST - .3, WAIST, z) + .022 * full)
        up = smooth(WAIST + .02, 1.30, z) * smooth(1.52, 1.36, z)
        r = r + up * .020 + ripple * .008 * up
        return np.stack([np.sin(th) * r, np.cos(th) * r - .01, z], -1)

    ob = grid("Robe", robe, 121, 90, closed=True)
    z = coords(ob)[:, 2]
    pin(ob, np.maximum(np.exp(-((z - WAIST) / .018) ** 2) > .4, z > 1.49).astype(float))
    legs = body("Legs", arms=False, head=False)
    collider(legs, .006)
    simulate(ob, 90, stiff=14, bend=.35, mass=.4, shrink=-.02)
    relax(ob, 2)
    return ob


def sew_sleeve(name):
    s = name[-1]
    a, e, w = (np.array(p[s]) for p in (SHOULDER, ELBOW, WRIST))
    end = e + (w - e) * .52
    inward = np.array([-.03 if s == "R" else .03, 0, .035])

    def sleeve(U, V, a=a + inward, e=e, end=end):
        t = V[..., None]
        k = .56
        path = np.where(t < k, a + (e - a) * (t / k), e + (end - e) * ((t - k) / (1 - k)))
        d1 = (e - a) / np.linalg.norm(e - a); d2 = (end - e) / np.linalg.norm(end - e)
        m = smooth(k - .15, k + .15, V)[..., None]
        d = d1 * (1 - m) + d2 * m
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        side = np.cross(d, [0, 1, 0]); side /= np.linalg.norm(side, axis=-1, keepdims=True)
        fore = np.cross(side, d)
        th = (U * TAU)[..., None]
        r = .078 + .016 * smooth(.35, .8, V) - .030 * smooth(.86, 1., V)
        wr = np.sin(V * 46 + 2.2 * np.sin(U * TAU + V * 9)) * .006 * smooth(.25, .5, V) * smooth(1, .93, V)
        r = (r + wr)[..., None]
        return path + side * np.cos(th) * r + fore * np.sin(th) * r

    ob = grid("Sleeve" + s, sleeve, 49, 56, closed=True)
    n = ob["nu"]
    rows = np.repeat(np.arange(56), n)
    pin(ob, ((rows < 2) | (rows > 53)).astype(float))
    arm = body("Arm", armfat=.002)
    collider(arm, .005)
    simulate(ob, 60, stiff=10, bend=.12, mass=.3, shrink=-.20, own=True)
    relax(ob, 2)
    return ob


def sew_cloak(name):
    under = body("Under", plump=.018, armfat=.012)
    collider(under, .006)

    def cloak(U, V):
        a = (U - .5) * 2                          # -1 left edge .. 1 right edge
        z = 1.44 - V * (1.44 - .15)
        spread = smooth(0, 1, V)
        # Behind the arms at first, then round the sides below the hands.
        half = np.radians(97 + 46 * smooth(.38, .90, V))
        th = math.pi + a * half
        rx = .190 + .22 * spread ** .8; ry = .150 + .23 * spread ** .9
        fold = np.sin(a * 17 + 1.7 * np.sin(a * 5)) * .6 + np.sin(a * 9 + .7) * .4
        r = 1 + fold * .10 * smooth(.05, .7, V)
        x = -np.sin(th) * rx * r; y = np.cos(th) * ry * r - .035 - .03 * spread
        return np.stack([-x, y, z], -1)

    ob = grid("Cloak", cloak, 116, 96)
    n = ob["nu"]
    rows = np.repeat(np.arange(96), n)
    pin(ob, (rows < 2).astype(float))
    simulate(ob, 80, stiff=16, bend=.55, mass=.45, air=1.8)
    relax(ob, 2)
    return ob


def sew_mantle(name):
    under = body("Under", plump=.014, armfat=.026)
    collider(under, .005, 3)

    def mantle(U, V):
        # Opens a little right of the middle and laps there under the brooch.
        a = (U - .5) * 2
        th = math.pi + a * math.radians(184) + math.radians(14)
        s = V
        # Down the neck, out over the shoulder, then straight down.
        k = [0, .16, .34, .56, 1]
        rx = np.interp(s, k, [.078, .170, .262, .325, .372]); ry = np.interp(s, k, [.084, .135, .176, .200, .236])
        z = np.interp(s, k, [1.602, 1.572, 1.512, 1.385, 1.085])
        fold = np.sin(a * 21 + 1.4 * np.sin(a * 6)) * .55 + np.sin(a * 12 + 2) * .45
        r = 1 + fold * .060 * smooth(.30, 1, s) + a * .012
        return np.stack([np.sin(th) * rx * r, np.cos(th) * ry * r - .012, z], -1)

    ob = grid("Mantle", mantle, 140, 54)
    n = ob["nu"]
    rows = np.repeat(np.arange(54), n); cols = np.tile(np.arange(n), 54)
    clasp = ((np.minimum(cols, n - 1 - cols) < 3) & (rows < 11)).astype(float)
    pin(ob, np.maximum((rows < 2).astype(float), clasp))
    simulate(ob, 70, stiff=15, bend=.55, mass=.45, air=1.8)
    relax(ob, 2)
    return ob


def sew_hood(name):
    import bpy
    # u runs along the rim from the left of the neck, over the crown, to the
    # right. v runs back from the rim to the peak behind.
    skull = bpy.data.meshes.new("Skull")
    import bmesh
    bm = bmesh.new()
    for p, r in [((0, .012, 1.700), (.112, .128, .140)), ((0, -.02, 1.585), (.098, .098, .11)), ((0, -.02, 1.50), (.19, .10, .07))]:
        g = bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1)
        for v in g["verts"]:
            v.co = [p[k] + v.co[k] * r[k] for k in range(3)]
    bm.to_mesh(skull); bm.free()
    skull = bpy.data.objects.new("Skull", skull); bpy.context.collection.objects.link(skull)
    r = skull.modifiers.new("Remesh", "REMESH"); r.mode = "VOXEL"; r.voxel_size = .01
    apply_all(skull)
    collider(skull, .006, 20)

    def hood(U, V):
        a = (U - .5) * 2
        s = np.abs(a)
        ang = a * math.radians(146)
        turn = np.stack([np.sin(ang), np.zeros_like(a), np.cos(ang)], -1)
        foot = smooth(.70, 1, s)[..., None]
        # The rim leans out over the brow and draws back at the throat.
        rim = turn * np.array([.124, 0, .128]) + np.array([0, 0, 1.672])
        rim[..., 1] = .212 - .080 * s ** 1.5
        throat = np.stack([np.sign(a) * .050, np.full_like(a, .112), 1.555 - .035 * s], -1)
        rim = rim * (1 - foot) + throat * foot
        # The two halves meet in a seam down the back of the head.
        drop = s
        back = np.stack([np.sign(a) * .002, -.070 - .125 * np.sin(drop * math.pi * .60), 1.858 - .330 * drop ** 1.5], -1)
        # And between them it is as round as the head and a hand's breadth more.
        side = turn * np.array([.205, 0, .205]) + np.array([0, -.020, 1.700])
        low = np.stack([np.sign(a) * .150, np.full_like(a, -.020), 1.545 - .02 * s], -1)
        side = side * (1 - foot) + low * foot
        t = V[..., None]
        P = rim * (1 - t) ** 2 + side * 2 * t * (1 - t) * 1.0 + back * t ** 2
        P[..., 2] += np.sin(s * 13 + V * 9) * .004 * smooth(.1, .5, V)
        return P

    ob = grid("Hood", hood, 96, 58)
    n = ob["nu"]
    rows = np.repeat(np.arange(58), n); cols = np.tile(np.arange(n), 58)
    edge = np.minimum(cols, n - 1 - cols)
    hold = np.maximum((edge < 2).astype(float), np.where(rows < 2, .55, 0))
    hold = np.maximum(hold, np.where(rows > 55, .8, 0))
    pin(ob, hold)
    simulate(ob, 34, stiff=22, bend=.8, mass=.25, own=False, air=2.0, shrink=-.09)
    relax(ob, 2)
    # Sew the seam shut, and let the brow fall forward.
    P = coords(ob).reshape(58, n, 3)
    top = np.cos(np.linspace(-1, 1, n) * math.radians(100)).clip(0, 1)
    for j in range(16):
        P[j, :, 2] -= .030 * (1 - j / 16) ** 1.3 * top
    for j in range(50, 58):
        w = (j - 49) / 8
        seam = (P[j] + P[j, ::-1] * [-1, 1, 1]) * .5
        seam[:, 0] *= 1 - w
        P[j] = P[j] * (1 - w) + seam * w
    put(ob, P.reshape(-1, 3))
    return ob


# ---------------------------------------------------------------- the made parts

def upsample(P, k):
    """A grid k times as fine, through the same points."""
    def along(A, k):
        n = A.shape[0]
        t = np.linspace(0, n - 1, (n - 1) * k + 1)
        i = np.clip(t.astype(int), 0, n - 2); f = (t - i)[:, None, None]
        g = lambda o: A[np.clip(i + o, 0, n - 1)]
        a, b, c, d = g(-1), g(0), g(1), g(2)
        return .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - 3 * c + d - a) * f ** 3)
    return along(along(P, k).transpose(1, 0, 2), k).transpose(1, 0, 2)


def closed_row(P):
    return np.concatenate([P, P[:, :1]], 1)


def normals(P):
    du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0)
    n = np.cross(du, dv)
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def sheet(name, P, flip=False):
    """A mesh from a grid of points (rows v, columns u), with the pattern as UV."""
    nv, nu = P.shape[:2]
    import bpy
    j, i = np.meshgrid(np.arange(nv - 1), np.arange(nu - 1), indexing="ij")
    a = j * nu + i
    F = np.stack([a, a + 1, a + nu + 1, a + nu], -1).reshape(-1, 4)
    if flip:
        F = F[:, ::-1]
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.reshape(-1, 3).tolist(), [], F.tolist())
    uv = np.stack([(F % nu) / (nu - 1), 1 - (F // nu) / (nv - 1)], -1)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(F))
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def thin(ob, tris):
    import bpy
    now = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if now > tris:
        m = ob.modifiers.new("Thin", "DECIMATE"); m.ratio = tris / now; m.use_collapse_triangulate = True
        apply_all(ob)
    return ob


def to_sheet(ob, name):
    """Move a piece's UV from its own square to its place in the picture."""
    x, y, w, h = SHEET[name]
    uv = np.empty(len(ob.data.loops) * 2, dtype=np.float32)
    layer = ob.data.uv_layers["UVMap"]
    layer.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    u = (x + 1 + uv[:, 0] * (w - 2)) / SIZE
    v = 1 - (y + 1 + (1 - uv[:, 1]) * (h - 2)) / SIZE
    layer.data.foreach_set("uv", np.stack([u, v], -1).astype(np.float32).ravel())


FALL = (9, 90)
HIDDEN = {"Robe": 1.17, "SleeveR": 1.19, "SleeveL": 1.19}

# Triangles for each cut piece, and which way its outside faces.
BUDGET = {"Cloak": 3700, "Mantle": 3700, "Hood": 2500, "Robe": 2600, "SleeveR": 700, "SleeveL": 700}


def outside(P, middle):
    n = normals(P)
    away = P - np.asarray(middle)
    away[..., 2] = 0
    return np.sum(n * away) > 0


def grids(work):
    out = {}
    for name in PIECES:
        d = np.load(os.path.join(work, name + ".npz"))
        P = d["P"].reshape(int(d["nv"]), int(d["nu"]), 3)
        out[name] = closed_row(P) if bool(d["closed"]) else P

    def fold(P, sharp, deep, start, seed):
        """Press soft folds into cloth that hung too smooth, deeper downward."""
        nv, nu = P.shape[:2]
        n = normals(P); n = np.stack([blur(n[..., k], 4) for k in range(3)], -1)
        if not outside(P, (0, .02, 1.0)):
            n = -n
        u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
        wander = (noise2((nv, nu), (nv / 2, nu / 6), seed) - .5) * 2.4
        k = np.sin(u * TAU * sharp + wander) * .62 + np.sin(u * TAU * sharp * 1.83 + 1.1 + wander * 1.6) * .38
        # Crests are round and valleys pinched.
        k = 1 - 2 * np.abs(np.sin(np.arcsin(np.clip(k, -1, 1)) * .5 + math.pi / 4) - 1) ** .8
        return P + n * (k * deep * smooth(start, 1, v) ** .8)[..., None]

    # The top of the cloak goes in under the mantle.
    P = out["Cloak"]
    under = smooth(1.06, 1.26, P[..., 2])
    P[..., 1] += .062 * under
    P[..., 0] *= 1 - .12 * under
    v = np.linspace(0, 1, len(P))[:, None]; u = np.linspace(-1, 1, P.shape[1])[None]
    P[..., 2] += .11 * smooth(.45, 1, np.abs(u)) * smooth(.4, 1, v) - .02 * smooth(.5, 1, v)
    out["Cloak"] = fold(P, 7, .025, .15, 71)
    # The mantle dips to a point before and behind, and lifts over the arms.
    P = out["Mantle"]
    v = np.linspace(0, 1, len(P))[:, None]; u = np.linspace(0, 1, P.shape[1])[None]
    P[..., 2] += smooth(.35, 1, v) * (.075 - (.235 if WHO == "gamemaster" else .150) * np.abs(np.cos(u * TAU)) ** 2.4)
    out["Mantle"] = fold(P, 11, .0135, .22, 72)
    # The brow of the hood was sewn with folds so sharp that the lining looked out of them.
    P = out["Hood"]
    v = np.linspace(0, 1, len(P))[:, None]; u = np.linspace(-1, 1, P.shape[1])[None]
    soft = np.stack([blur(P[..., k], 2) for k in range(3)], -1)
    brow = (smooth(.45, .25, v) * smooth(.75, .55, np.abs(u)))[..., None]
    P += (soft - P) * brow
    if WHO == "gamemaster":
        # The same hood, deeper: it stands out further over the brow and slouches behind.
        # Never a cone, and never white.
        P += (np.exp(-(u / .42) ** 2) * smooth(.35, .95, v) ** 1.4)[..., None] * np.array([0, -.085, -.004])
        P += (np.exp(-(u / .55) ** 2) * smooth(.40, 0, v))[..., None] * np.array([0, .030, -.006])
    # What is worn beneath keeps clear of what is worn above.
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    over = []
    for name in ("Mantle", "Cloak"):
        Q = out[name]; nv, nu = Q.shape[:2]
        j, i = np.meshgrid(np.arange(nv - 1), np.arange(nu - 1), indexing="ij"); a = (j * nu + i).ravel()
        over.append(BVHTree.FromPolygons(Q.reshape(-1, 3).tolist(), np.stack([a, a + 1, a + nu + 1, a + nu], -1).tolist()))
    for name, gap in (("Robe", .024), ("SleeveR", .034), ("SleeveL", .034)):
        Q = out[name].reshape(-1, 3)
        for k, p in enumerate(Q):
            if name == "Robe":
                c = np.array([0, .015, p[2]])
            else:
                a, e, w = (np.array(q[name[-1]]) for q in (SHOULDER, ELBOW, WRIST))
                t = np.clip((p - a) @ (e - a) / np.dot(e - a, e - a), 0, 1); f = np.clip((p - e) @ (w - e) / np.dot(w - e, w - e), 0, 1)
                c = e + (w - e) * f if f > 0 else a + (e - a) * t
            d = p - c; r = np.linalg.norm(d)
            if r < 1e-5:
                continue
            for tree in over:
                hit = tree.ray_cast(Vector(c), Vector(d / r), r + gap)
                if hit[0] is not None:
                    r = max(min(r, hit[3] - gap), .4 * r)
            if name != "Robe":
                r *= 1 - .40 * smooth(1.03, 1.13, p[2])
            Q[k] = c + d / np.linalg.norm(d) * r
    return out


def waist(G, z, grow=0.0):
    """The robe's outline at a height, as a closed ring that starts behind."""
    R = G["Robe"]
    row = np.argmin(np.abs(R[..., 2].mean(1) - z))
    ring = R[row - 1:row + 2].mean(0)
    c = ring[:-1].mean(0)
    # A strap does not dip into every gather.
    for _ in range(14):
        ring[1:-1] = (ring[:-2] + ring[1:-1] * 2 + ring[2:]) / 4
        ring[0] = ring[-1] = (ring[1] + ring[0] * 2 + ring[-2]) / 4
    away = ring - c; away[:, 2] = 0
    ring = ring + away / np.linalg.norm(away, axis=1, keepdims=True) * grow
    ring[:, 2] = z
    return ring


def tube(ring, profile, tilt=None):
    """Sweep a profile of (out, up) along a closed ring."""
    c = ring[:-1].mean(0)
    away = ring - c; away[:, 2] = 0
    away /= np.linalg.norm(away, axis=1, keepdims=True)
    return np.stack([ring + away * o + np.array([0, 0, 1]) * z for o, z in profile])


def made(G):
    """Everything that is modelled rather than sewn: name -> grid of points."""
    out = {}
    H = .023
    out["Belt"] = tube(waist(G, 1.085, .011), [(-.007, H), (-.001, H), (.002, H * .6), (.002, -H * .6), (-.001, -H), (-.007, -H)])[:, ::2]
    # The scarf at the throat: two soft rolls.
    u = np.linspace(0, 1, 57); v = np.linspace(0, 1, 15)
    U, V = np.meshgrid(u, v)
    th = U * TAU + math.pi
    r = .070 + .026 * V + .017 * np.abs(np.sin(V * math.pi * 2.0)) + .005 * np.sin(th * 5 + V * 6) * V
    z = 1.622 - .090 * V - .020 * np.cos(th) * (1 - V) + .006 * np.sin(th * 3 + V * 8)
    out["Cowl"] = np.stack([np.sin(th) * r, np.cos(th) * r * 1.06 + .004, z], -1)
    # Gauntlet cuffs over the ends of the sleeves.
    for s in "RL":
        e, w, h = (np.array(p[s]) for p in (ELBOW, WRIST, HAND))
        d = (w - e) / np.linalg.norm(w - e)
        side = np.cross(d, [0, 1, 0]); side /= np.linalg.norm(side); fore = np.cross(side, d)
        rows = []
        for t, r in [(.375, .052), (.36, .0605), (.368, .0655), (.42, .0635), (.52, .0575), (.64, .0510), (.76, .0465), (.88, .0425), (.985, .0405), (1.0, .0375)]:
            a = np.linspace(0, TAU, 29)[:, None]
            rows.append(e + (w - e) * t + (side * np.cos(a) + fore * np.sin(a)) * r * (1 + .02 * np.sin(a * 3 + t * 9)))
        out["Cuff" + s] = np.stack(rows)
    # A pouch on the left hip, hung from the belt.
    ring = waist(G, 1.02, .012)
    k = np.argmin(np.abs(np.arctan2(ring[:, 0], ring[:, 1]) - math.radians(-62)))
    c = ring[k]; n = c - ring[:-1].mean(0); n[2] = 0; n /= np.linalg.norm(n)
    t = np.cross([0, 0, 1], n)
    u = np.linspace(0, TAU, 33); rows = []
    for v in np.linspace(0, 1, 15):
        z = .070 - .150 * v
        swell = math.sin(min(1, v * 1.15 + .02) * math.pi) ** .42 if 0 < v < 1 else .05
        w = (.050 + .010 * v) * swell; dp = (.010 + .024 * smooth(0, .75, v)) * swell
        cu = np.sign(np.cos(u)) * np.abs(np.cos(u)) ** .62; su = np.sign(np.sin(u)) * np.abs(np.sin(u)) ** .7
        rows.append(c + np.array([0, 0, z]) + t * (cu * w)[:, None] + n * (su * dp + dp + .002)[:, None])
    out["Pouch"] = np.stack(rows)
    # Inside faces, drawn in, so the lining shows its own colour. Of the hood's only
    # what there is before the dark begins (void).
    n = normals(G["Hood"]); sign = 1 if outside(G["Hood"], (0, .02, 1.68)) else -1
    inner = G["Hood"] - n * sign * .007
    inner[0] = G["Hood"][0] - n[0] * sign * .001
    out["HoodIn"] = inner[:LINED]
    n = normals(G["Cloak"]); sign = 1 if outside(G["Cloak"], (0, .02, 1.0)) else -1
    inner = G["Cloak"] - n * sign * .015
    for edge in (np.s_[-1], np.s_[:, 0], np.s_[:, -1]):
        inner[edge] = G["Cloak"][edge] - n[edge] * sign * .0008
    out["Lining"] = inner
    return out


DARK = 8                     # the row of the hood, from the rim, where the dark begins,
LINED = DARK + 2             # and how many have a lining: none of it behind that


def void(hood):
    """Nothing to see under the hood. There was a dark ball here until 0.107, and the
    light found it. This is a curtain that bows inward, from a little behind the rim,
    and painted.gd lets no light fall on it: so it has no shape at all."""
    # Its edge lies within the thickness of the cloth, so that nothing shines through there.
    n = normals(hood)[DARK] * (1 if outside(hood, (0, .02, 1.68)) else -1)
    ring = (hood[DARK] - n * .003)[np.r_[0:len(n) - 1:2, len(n) - 1]]
    # Across the throat, behind the scarf.
    low = np.linspace(0, 1, 9)[1:-1, None]
    across = ring[-1] * (1 - low) + ring[0] * low
    across[:, 1] -= .020 * np.sin(low[:, 0] * math.pi)
    ring = np.concatenate([ring, across, ring[:1]])
    deep = np.array([0, .050, 1.672])           # in front of the seam behind, and of most of the scarf
    rows = []
    for s in np.linspace(0, 1, 7):
        # Straight back at first, and then round.
        back = math.sqrt(1 - (1 - s) ** 2)
        P = ring + (deep - ring) * s
        P[:, 1] = ring[:, 1] + (deep[1] - ring[:, 1]) * back
        rows.append(P)
    return np.stack(rows)


def brooch(G):
    """A round clasp where the mantle laps: a grid from its middle outward."""
    M = G["Mantle"]
    a, b = M[23, 4], M[23, -5]
    c = (a + b) / 2 if np.linalg.norm(a - b) < .12 else (a if a[1] > b[1] else b)
    n = np.array([c[0] * .7, c[1] + .02, 0.0]); n[2] = .25 * np.linalg.norm(n)
    n /= np.linalg.norm(n)
    t = np.cross([0, 0, 1], n); t /= np.linalg.norm(t); up = np.cross(n, t)
    c = c + n * .020
    rows = []
    for r, h in [(0, .0085), (.010, .0080), (.0185, .0060), (.0215, .0078), (.0255, .0078), (.0290, .0060), (.0340, .0052), (.0368, .0020), (.0360, -.006)]:
        ang = np.linspace(0, TAU, 37)
        rows.append(c + n * h + t * (np.cos(ang) * r)[:, None] + up * (np.sin(ang) * r)[:, None])
    return np.stack(rows), n


def limbs():
    """Boots, hands and forearms of the painted Human M, with their weights."""
    import bpy
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=BASE)
    new = [o for o in bpy.data.objects if o not in before]
    ob = next(o for o in new if o.name.startswith("Outfit"))
    names = [g.name for g in ob.vertex_groups]
    W = np.zeros((len(ob.data.vertices), len(names)))
    for v in ob.data.vertices:
        for g in v.groups:
            W[v.index, g.group] = g.weight
    limb = ("Elbow", "Hand", "Roll", "Thumb", "Index", "Middle", "Ring", "Little")
    arm = W[:, [i for i, n in enumerate(names) if n.startswith(limb)]].sum(1)
    P = coords(ob)
    keep = ((arm > .5) & (P[:, 2] < 1.075)) | (P[:, 2] < .37)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context="VERTS")
    bm.to_mesh(ob.data); bm.free()
    m = ob.matrix_world.copy(); ob.parent = None; ob.matrix_world = m
    ob.modifiers.clear()
    ob.name = "Limbs"; ob.data.name = "Limbs"
    for o in new:
        if o is not ob:
            bpy.data.objects.remove(o)
    return ob


def assemble(work):
    """Fine and light versions of every piece, unwrapped into the one picture."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    G = grids(work)
    low, high = {}, {}
    rng = np.random.default_rng(5)
    for name in PIECES:
        P = G[name]
        middle = (0, .02, 1.68) if name == "Hood" else P.reshape(-1, 3).mean(0) if name.startswith("Sleeve") else (0, .02, 1.0)
        flip = not outside(P, middle)
        fine = upsample(P, 4)
        n = normals(fine) * (-1 if flip else 1)
        wr = fbm(fine.shape[:2], 34, 11, 3) - .5
        wr2 = fbm(fine.shape[:2], (60, 14), 23, 3) - .5
        fine = fine + n * (wr * .0065 + wr2 * .0045)[..., None]
        high[name] = sheet(name + "_high", fine, flip)
        ob = sheet(name, P, flip)
        # The mantle always covers the rest, which would only push through it.
        if name in HIDDEN:
            import bmesh
            bm = bmesh.new(); bm.from_mesh(ob.data)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > HIDDEN[name]], context="VERTS")
            bm.to_mesh(ob.data); bm.free()
        low[name] = thin(ob, BUDGET[name])
        to_sheet(high[name], name); to_sheet(low[name], name)
    for name, P in made(G).items():
        flip = not outside(P, P.reshape(-1, 3).mean(0) if name[:4] in ("Cuff", "Pouc") else (0, 0, 1.2))
        if name in ("HoodIn", "Lining"):
            flip = outside(P, (0, .02, 1.68 if name == "HoodIn" else 1.0))
        ob = sheet(name, P, flip)
        low[name] = thin(ob, {"HoodIn": 420, "Lining": 1400, "Cowl": 900, "Pouch": 640}.get(name, 10 ** 6))
        to_sheet(ob, name)
    # Drawn and shaded with the rest, so that it darkens the lining, but never painted.
    P = void(G["Hood"])
    sheet("Void", P, np.sum(normals(P) * np.array([0, 1, 0])) < 0)
    P, n = brooch(G)
    ob = sheet("Brooch", P, np.sum(normals(P)[4] @ n) < 0)
    # Laid flat in the picture, as seen from in front.
    layer = ob.data.uv_layers["UVMap"]
    uv = np.empty(len(ob.data.loops) * 2, dtype=np.float32); layer.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    ang = uv[:, 0] * TAU; r = (1 - uv[:, 1]) * .5
    layer.data.foreach_set("uv", np.stack([.5 + np.cos(ang) * r, .5 + np.sin(ang) * r], -1).astype(np.float32).ravel())
    to_sheet(ob, "Brooch"); low["Brooch"] = ob
    ob = limbs()
    ob.data.uv_layers[0].name = "Old"
    ob.data.uv_layers.active = ob.data.uv_layers["Old"]
    thin(ob, 3700)
    ob.data.uv_layers.new(name="UVMap")          # a copy of the old, to be packed closer
    ob.data.uv_layers.active = ob.data.uv_layers["UVMap"]
    only(ob)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=.004, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(ob.data.loops) * 2, dtype=np.float32); layer = ob.data.uv_layers["UVMap"]
    layer.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); uv = (uv - uv.min(0)) / np.ptp(uv, 0)
    layer.data.foreach_set("uv", uv.ravel())
    to_sheet(ob, "Limbs"); low["Limbs"] = ob
    for o in low.values():
        o.data.uv_layers["UVMap"].active_render = True
    for name, ob in low.items():
        print("  ", name, sum(len(p.vertices) - 2 for p in ob.data.polygons), flush=True)
    print("   triangles", sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in low.values()))
    return G, low, high


# ---------------------------------------------------------------- baking

def bake(work):
    import bpy
    G, low, high = assemble(work)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    world = bpy.data.worlds.new("W"); scene.world = world
    world.light_settings.distance = .28
    r = scene.render.bake
    r.margin = 5; r.margin_type = "EXTEND"; r.use_clear = False

    def picture(name, size, base=(0, 0, 0, 1)):
        im = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True)
        im.colorspace_settings.name = "Non-Color"
        im.generated_color = base
        return im

    def target(im, old=None, relief=False):
        m = bpy.data.materials.new(im.name); m.use_nodes = True
        nt = m.node_tree
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = im
        nt.nodes.active = t; t.select = True
        if old:
            uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "Old"
            src = nt.nodes.new("ShaderNodeTexImage"); src.image = bpy.data.images.load(old)
            src.image.colorspace_settings.name = "Non-Color"
            nt.links.new(uv.outputs[0], src.inputs[0])
            if relief:
                nm = nt.nodes.new("ShaderNodeNormalMap"); nm.uv_map = "Old"
                nt.links.new(src.outputs[0], nm.inputs["Color"])
                nt.links.new(nm.outputs[0], nt.nodes["Principled BSDF"].inputs["Normal"])
            else:
                e = nt.nodes.new("ShaderNodeEmission")
                nt.links.new(src.outputs[0], e.inputs[0])
                nt.links.new(e.outputs[0], nt.nodes["Material Output"].inputs["Surface"])
        return m

    def wear(ob, m):
        ob.data.materials.clear(); ob.data.materials.append(m)

    def save(im):
        a = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
        a = a.reshape(im.size[1], im.size[0], 4)[::-1, :, :3]
        np.save(baked(work, im.name + ".npy"), a.astype(np.float32))

    for o in high.values():
        o.hide_render = True
    # How much sky each point sees, everything worn.
    im = picture("ao", 1024, (1, 1, 1, 1)); m = target(im)
    for o in low.values():
        wear(o, m)
    scene.cycles.samples = 40
    for o in low.values():
        only(o)
        bpy.ops.object.bake(type="AO", use_clear=False)
    save(im)
    # Folds, from the fine cloth onto the light one, and which way they face.
    scene.cycles.samples = 1
    for kind, space in (("tangent", "TANGENT"), ("facing", "OBJECT")):
        im = picture(kind, SIZE, (.5, .5, 1, 1)); m = target(im)
        for name, o in low.items():
            wear(o, target(im, os.path.join(OUT, "human_m_relief.jpg"), True) if name == "Limbs" else m)
        for name, o in low.items():
            only(o)
            if name in high:
                h = high[name]; h.hide_render = False
                wear(h, m)
                h.select_set(True)
                bpy.ops.object.bake(type="NORMAL", normal_space=space, use_selected_to_active=True, cage_extrusion=.012, max_ray_distance=.03, use_clear=False)
                h.hide_render = True
            else:
                bpy.ops.object.bake(type="NORMAL", normal_space=space, use_clear=False)
        save(im)
    im = picture("limbs", SIZE); wear(low["Limbs"], target(im, os.path.join(OUT, "human_m_color.jpg")))
    only(low["Limbs"])
    bpy.ops.object.bake(type="EMIT", use_clear=False)
    save(im)
    # Which texels are the hands' and which the boots': by height.
    im = picture("high_up", 1024)
    m = bpy.data.materials.new("z"); m.use_nodes = True; nt = m.node_tree
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; nt.nodes.active = t
    g = nt.nodes.new("ShaderNodeNewGeometry"); e = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(g.outputs["Position"], e.inputs[0]); nt.links.new(e.outputs[0], nt.nodes["Material Output"].inputs["Surface"])
    wear(low["Limbs"], m)
    bpy.ops.object.bake(type="EMIT", use_clear=False)
    save(im)
    for o in list(high.values()):
        bpy.data.objects.remove(o)
    bpy.ops.wm.save_as_mainfile(filepath=baked(work, "light.blend"))


# ---------------------------------------------------------------- painting

def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


INK = rgb("1f313c")          # the cloak: weathered slate blue
INK2 = rgb("263b45")         # the mantle and hood, a shade lighter
NIGHT = rgb("121b22")        # the ground under the embroidery
GOLD = rgb("9a7036")
UMBER = rgb("40372f")        # the robe
RUST = rgb("4c2417")         # the cloak's lining
HIDE = rgb("422a1a")         # leather
BRONZE = rgb("a5783a")
SCARF = rgb("4d3a34")
HEM = rgb("352c29")          # the ground of the robe's own borders
TUFT = rgb("c8a873")         # the thread leather is sewn with
DUST = rgb("5d5243")
# What a game master wears instead: the evening sky, with the last of the day along the hem.
OTHER = {"INK": "16163a", "INK2": "1c1a3d", "NIGHT": "0c0d20", "GOLD": "c9b98e", "UMBER": "19173a", "RUST": "100f28",
    "HIDE": "2b2530", "BRONZE": "b39a5c", "SCARF": "3a2b4e", "HEM": "0c0d20", "TUFT": "8f8a92", "DUST": "2a2440"}
# What shines on them (gamemaster_glow.jpg): thread and stars, and the two hands.
STARLIGHT = rgb("ffe9bd")
SUNLIGHT = rgb("ffb648")     # the right hand, which is the Sun's side
MOONLIGHT = rgb("6f9bff")    # and the left, the Moon's (moonlight.gdshaderinc)


def blur(a, r):
    """A box blur three times over, near enough a round one."""
    r = max(1, int(r))
    k = 2 * r + 1
    for _ in range(3):
        for ax in (0, 1):
            p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in range(a.ndim)], mode="edge")
            c = np.cumsum(p, axis=ax)
            hi = np.take(c, np.arange(k, c.shape[ax]), axis=ax); lo = np.take(c, np.arange(0, c.shape[ax] - k), axis=ax)
            a = (hi - lo) / k
    return a


def line(d, half, soft=.8):
    """1 on a line, d texels from its middle."""
    return 1 - smooth(half - soft, half + soft, np.abs(d))


class Cloth:
    """One piece's square of the picture: colour, and height for the relief."""
    def __init__(self, name, base, vary=.16, seed=0):
        x, y, self.w, self.h = SHEET[name]
        self.box = np.s_[y:y + self.h, x:x + self.w]
        self.X, self.Y = np.meshgrid(np.arange(self.w) + .5, np.arange(self.h) + .5)
        shape = (self.h, self.w)
        broad = fbm(shape, 150, seed + 1) - .5
        mid = fbm(shape, 30, seed + 2) - .5
        fall = fbm(shape, FALL, seed + 3, 3) - .5
        nap = fbm(shape, 6, seed + 5, 3) - .5
        value = 1 + vary * (broad * 1.7 + mid * 1.1 + fall * .8 + nap * 1.0)
        warm = (fbm(shape, 90, seed + 4) - .5)[..., None] * np.array([.10, .01, -.09])
        self.c = np.clip(base * value[..., None] * (1 + warm * 1.6), 0, 1)
        self.z = np.zeros(shape)
        self.metal = np.zeros(shape)
        self.lit = np.zeros(shape + (3,))
        self.seed = seed

    def weave(self, period=3.6, deep=.55, tint=.10):
        a = (self.X + self.Y) * TAU / period
        jitter = fbm(self.z.shape, 5, self.seed + 9, 2)
        t = np.sin(a + jitter * 3.0) * .5 + .5
        slub = fbm(self.z.shape, 3.2, self.seed + 10, 2) - .5
        self.z += deep * (t * .7 + slub * 1.2)
        self.c *= (1 + tint * (t - .5) + tint * 2.2 * slub)[..., None]

    def lay(self, mask, colour, raised=0.0):
        m = np.clip(mask, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(colour) * m
        self.lit *= 1 - m
        self.z += np.clip(mask, 0, 1) * raised

    def shine(self, mask, light):
        m = np.clip(mask, 0, 1)[..., None]
        self.lit = self.lit * (1 - m) + np.asarray(light) * m

    def where(self, mask, other):
        """Take another's cloth there."""
        self.c = np.where(mask[..., None], other.c, self.c); self.z = np.where(mask, other.z, self.z)
        self.lit = np.where(mask[..., None], other.lit, self.lit)

    def stitch(self, mask, along, colour=None, raised=1.6, light=None):
        """Embroidery: raised thread, lit unevenly, worn thin here and there."""
        ply = .5 + .5 * np.sin(along * TAU / 3.1)
        if colour is None:
            colour, light = GOLD, STARLIGHT * .62 if light is None else light
        worn = smooth(.18, .42, fbm(self.z.shape, 26, self.seed + 31, 3))
        glow = (.62 + .50 * ply + .30 * (fbm(self.z.shape, 60, self.seed + 32, 2) - .5))[..., None]
        m = np.clip(mask, 0, 1) * (.35 + .65 * worn)
        self.c = self.c * (1 - m[..., None]) + np.clip(colour * glow, 0, 1) * m[..., None]
        self.z += m * (raised + .5 * ply)
        if light is not None:
            self.shine(m, light * (.70 + .30 * ply)[..., None])

    def band(self, d, s, wide, length, ground=None):
        """A woven border. d texels in from the edge, s along it."""
        ground = NIGHT if ground is None else ground
        inside = smooth(0, 1.5, d) * (1 - smooth(wide - 1, wide + 1, d))
        self.lay(inside * .86, ground, .5)
        n = max(1, round(np.ptp(s) / length)); length = np.ptp(s) / n
        k = s * TAU / length
        for at in (2.6, wide - 2.6):
            self.stitch(line(d - at, 1.1), s)
        mid = wide * .5; swing = wide * .24
        a = d - mid - swing * np.sin(k); b = d - mid + swing * np.sin(k)
        slope = np.sqrt(1 + (swing * TAU / length * np.cos(k)) ** 2)
        la, lb = line(a / slope, 1.35), line(b / slope, 1.35)
        over = smooth(-.2, .2, np.cos(k))          # one passes over, then the other
        gap_a = line(b / slope, 3.0) * over; gap_b = line(a / slope, 3.0) * (1 - over)
        near = line(np.sin(k), .55, .2)
        self.stitch(np.maximum(la * (1 - gap_a * near), lb * (1 - gap_b * near)), s + d)
        # Full moons and crescents in the eyes of the braid.
        eye = (np.mod(s / length * 2 + .5, 1) - .5) * length * .5
        r = np.hypot(eye, d - mid)
        odd = np.mod(np.floor(s / length * 2 + .5), 2)
        bite = smooth(-1, 1, np.hypot(eye - wide * .055, d - mid - wide * .02) - wide * .085)
        self.stitch((1 - smooth(wide * .105 - .8, wide * .105 + .8, r)) * np.where(odd > .5, bite, 1), s * .7 + d)

    def hem(self, d, dirt=0.0):
        """A turned edge with a row of stitches."""
        self.z += smooth(0, 3, d) * (1 - smooth(7, 9, d)) * 1.2
        self.c *= (1 - .22 * line(d - 9, 1.2))[..., None]
        if dirt:
            pass


def leather(p, seed, deep=1.0):
    grain = fbm(p.z.shape, 5, seed, 3) - .5
    crease = np.abs(fbm(p.z.shape, 22, seed + 3, 3) - .5)
    p.z += grain * 2.2 * deep - (1 - smooth(0, .03, crease)) * 1.0 * deep
    p.c *= (1 + grain * .30 - .16 * (1 - smooth(0, .03, crease)))[..., None]
    p.c *= (1 + .5 * (smooth(.62, .8, fbm(p.z.shape, 40, seed + 5, 3))) * .5)[..., None]


def emblem(w, h, scale):
    """The back of the cloak: an eclipse over the sea, and the moon's month."""
    from PIL import Image, ImageDraw
    k = 4
    im = Image.new("L", (w * k, h * k), 0); d = ImageDraw.Draw(im)
    cx, cy = w * k / 2, h * k * .60
    S = scale * k

    def ring(x, y, r, t):
        d.ellipse([x - r, y - r, x + r, y + r], outline=255, width=max(1, int(t)))
    ring(cx, cy, 62 * S, 4.2 * S); ring(cx, cy, 50 * S, 2 * S)
    for i in range(32):
        a = i * TAU / 32
        r0, r1 = 70 * S, (104 if i % 4 == 0 else 84 if i % 2 == 0 else 78) * S
        t = (3.4 if i % 4 == 0 else 2.2) * S
        tip = (cx + math.cos(a) * r1, cy + math.sin(a) * r1)
        b = [(cx + math.cos(a) * r0 + math.cos(a + q) * t, cy + math.sin(a) * r0 + math.sin(a + q) * t) for q in (math.pi / 2, -math.pi / 2)]
        d.polygon(b + [tip], fill=255)
    # Three waves inside the ring.
    for row in range(3):
        y0 = cy + (6 + row * 14) * S
        half = math.sqrt(max(0, (46 * S) ** 2 - (y0 - cy) ** 2))
        pts = [(cx + x, y0 + math.sin(x / (9.0 * S) + row * 1.7) * 4.2 * S) for x in np.linspace(-half, half, 160)]
        d.line(pts, fill=255, width=int(2.6 * S), joint="curve")
    d.pieslice([cx - 17 * S, cy - 36 * S, cx + 17 * S, cy - 2 * S], 180, 360, fill=255)
    # New to full to new again, on an arc above.
    for i in range(9):
        a = math.radians(-90 + (i - 4) * 21)
        x, y = cx + math.cos(a) * 150 * S, cy + math.sin(a) * 138 * S
        r = (13 - abs(i - 4) * .9) * S
        if i == 4:
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        elif i in (0, 8):
            ring(x, y, r, 2 * S)
        else:
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
            off = r * (.45 * (4 - abs(i - 4)) + .15) * (1 if i > 4 else -1)
            rr = r * 1.02
            d.ellipse([x + off - rr, y - rr, x + off + rr, y + rr], fill=0)
    # Small stars about it.
    rng = np.random.default_rng(3)
    for i in range(46):
        a = rng.random() * TAU; r = (165 + rng.random() * 150) * S
        x, y = cx + math.cos(a) * r * 1.25, cy + math.sin(a) * r * .95
        q = (1.6 + rng.random() * 3.4) * S
        d.polygon([(x, y - q * 1.9), (x + q * .4, y - q * .4), (x + q * 1.9, y), (x + q * .4, y + q * .4), (x, y + q * 1.9), (x - q * .4, y + q * .4), (x - q * 1.9, y), (x - q * .4, y - q * .4)], fill=255)
    return np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255


RINGS = .60                  # how far down the cloak the middle of them is


def rings(w, h, scale):
    """The back of a game master's cloak: three rings, and whoever takes one away has none.
    The Sun's, the Moon's and the Earth's, each over one of its neighbours and under the
    other. In the middle, where all three meet, there is nothing. [(mask, light)]"""
    x, y = np.meshgrid(np.arange(w) + .5 - w / 2, np.arange(h) + .5 - h * RINGS)
    x, y = x / scale, y / scale
    R = 62
    at = [(math.cos(a) * 44, math.sin(a) * 44) for a in (math.radians(-150), math.radians(-30), math.radians(90))]
    d = [np.hypot(x - cx, y - cy) for cx, cy in at]
    bands = [np.maximum(line(k - R, 2.6), line(k - R + 7, 1.0)) for k in d]
    gaps = [line(k - R + 2, 9.5, 1.2) for k in d]
    out = [bands[i] * (1 - gaps[(i + 1) % 3]) for i in range(3)]
    # Each ring's own sign, where it meets neither of the others.
    sx, sy = at[0][0] * 1.95, at[0][1] * 1.95
    r, a = np.hypot(x - sx, y - sy), np.arctan2(y - sy, x - sx)
    ray = np.abs(np.mod(a * 12 / TAU, 1) - .5) * 2
    out[0] = np.maximum(out[0], np.maximum(1 - smooth(5.5, 7, r), (ray > .25 + .75 * np.clip((r - 10) / 9, 0, 1)) * (r > 9.5) * (r < 19)))
    a = np.arctan2(y - at[0][1], x - at[0][0])              # and rays all round its outer side
    ray = np.abs(np.mod(a * 30 / TAU, 1) - .5) * 2
    long = 8 + 7 * (np.mod(np.floor(a * 30 / TAU), 2) < 1)
    k = (d[0] - R - 6) / long
    out[0] = np.maximum(out[0], (k > 0) * (k < 1) * (ray > .55 + .45 * k) * (d[1] > R + 12) * (d[2] > R + 12))
    sx, sy = at[1][0] * 1.95, at[1][1] * 1.95
    r = np.hypot(x - sx, y - sy)
    out[1] = np.maximum(out[1], (1 - smooth(13, 14.5, r)) * smooth(11, 12.5, np.hypot(x - sx + 7, y - sy + 2)))
    a = np.arctan2(y - at[1][1], x - at[1][0])              # its month, in beads
    bead = np.hypot((np.mod(a * 28 / TAU, 1) - .5) * TAU * (R + 11) / 28, d[1] - R - 11)
    out[1] = np.maximum(out[1], (1 - smooth(2.0, 3.2, bead)) * (d[0] > R + 14) * (d[2] > R + 14))
    sx, sy = at[2][0] * 1.95, at[2][1] * 1.95
    hill = sy + 6 - 15 * np.exp(-((x - sx + 6) / 7) ** 2) - 9 * np.exp(-((x - sx - 9) / 6) ** 2)
    out[2] = np.maximum(out[2], line(y - hill, 1.5) * (np.abs(x - sx) < 23))
    for n in (1, 2):
        out[2] = np.maximum(out[2], line(y - sy - 6 - n * 7, 1.1) * (np.abs(x - sx) < 23 - n * 6))
    out[2] = np.maximum(out[2], line(d[2] - R - 9, 1.1) * (d[0] > R + 14) * (d[1] > R + 14))
    return list(zip(out, (SUNLIGHT, MOONLIGHT, STARLIGHT)))


def stars(p, many, seed, weight=None, size=1.0):
    """Scatter stars over a cloth: a few with points, most of them specks."""
    rng = np.random.default_rng(seed)
    for i in range(many):
        x, y = rng.random() * p.w, rng.random() * p.h
        if weight is not None and weight[int(y), int(x)] < rng.random():
            continue
        big = rng.random() ** 5
        r = (1.3 + 3.4 * big) * size
        reach = int(r * 5) + 3
        box = np.s_[max(0, int(y) - reach):int(y) + reach, max(0, int(x) - reach):int(x) + reach]
        dx, dy = np.abs(p.X[box] - x), np.abs(p.Y[box] - y)
        m = 1 - smooth(r * .5, r * 1.05, np.hypot(dx, dy))
        if big > .25:
            m = np.maximum(m, np.clip(1 - (dx * dy) / (r * .34) ** 2 - np.maximum(dx, dy) / (r * 4.4), 0, 1))
        m *= .55 + .45 * rng.random()
        light = STARLIGHT * (1 - (k := rng.random() * .55)) + rgb("b9ccff") * k
        m = m[..., None]
        p.c[box] = p.c[box] * (1 - m) + light * .8 * m
        p.lit[box] = np.maximum(p.lit[box], light * m)


def paint(work):
    from PIL import Image
    if WHO == "gamemaster":
        globals().update({name: rgb(value) for name, value in OTHER.items()})
    load = lambda n: np.load(baked(work, n + ".npy")).astype(float)
    ao = load("ao")[..., 0]
    ao = np.asarray(Image.fromarray((np.clip(blur(ao, 1), 0, 1) * 65535).astype(np.uint16)).resize((SIZE, SIZE), Image.BICUBIC), float) / 65535
    tangent = load("tangent") * 2 - 1
    facing = load("facing") * 2 - 1
    colour = np.zeros((SIZE, SIZE, 3)) + .1
    height = np.zeros((SIZE, SIZE))
    dull = np.ones((SIZE, SIZE))
    lit = np.zeros((SIZE, SIZE, 3))
    pieces = {}
    master = WHO == "gamemaster"

    def dusk(p, top, low):
        """A game master's evening: night, and below it violet, rose and amber, and the land
        (which is the woven border). How much of the night is left, for the stars."""
        t = (p.Y / p.h - top) / (low - top) + (fbm(p.z.shape, (70, 260), 161, 4) - .5) * .30
        nap = (p.c.mean(-1, keepdims=True) / p.c.mean()) ** .6
        for lo, hi, c, shines in ((0, .42, "3a2a63", 0), (.34, .72, "84405f", .10), (.64, 1, "d98a3e", .42)):
            m = smooth(lo, hi, t)[..., None]
            p.c = p.c * (1 - m) + rgb(c) * nap * m
            p.lit = p.lit * (1 - m) + rgb(c) * shines * m
        return 1 - smooth(.05, .60, t)

    p = Cloth("Cloak", INK, seed=100)
    night = dusk(p, .56, .95) if master else None
    p.weave()
    if master:
        # Fewer about the rings, which have to be read.
        stars(p, 900, 163, night * (1 - .8 * np.exp(-((p.X - p.w / 2) / 150) ** 4 - ((p.Y - p.h * RINGS) / 150) ** 4)))
    d_side = np.minimum(p.X, p.w - p.X); d_hem = p.h - p.Y
    # Tide marks and road dust along the bottom.
    dirt = smooth(.80, 1.0, p.Y / p.h + .10 * (fbm(p.z.shape, 60, 141, 4) - .5) * 2)
    p.band(d_hem, p.X, 46, 92)
    q = Cloth("Cloak", INK, seed=100); q.weave(); q.band(d_side, p.Y, 34, 74)
    p.where((d_side < d_hem) & (d_side < 36), q)
    inner = smooth(40, 60, d_side) * smooth(52, 70, d_hem)
    if master:
        for mark, light in rings(p.w, p.h, 1.12):
            p.stitch(mark * inner, p.X * .8 + p.Y, light * .45 + GOLD * .5, light=light)
    else:
        p.stitch(emblem(p.w, p.h, 1.0) * inner * .92, p.X * .8 + p.Y)
    p.c = p.c * (1 - .42 * dirt[..., None]) + DUST * .42 * dirt[..., None]
    pieces["Cloak"] = p

    p = Cloth("Mantle", INK2, seed=200); p.weave()
    if master:
        stars(p, 300, 263, .25 + .75 * smooth(.95, .2, p.Y / p.h), .85)
    d_hem = p.h - p.Y; d_side = np.minimum(p.X, p.w - p.X)
    p.band(d_hem, p.X, 42, 88)
    p.stitch(line(d_hem - 50, 1.2), p.X)
    # A row of little rays above the border.
    k = np.mod(p.X, 22) - 11
    p.stitch((np.abs(k) < (1 - (d_hem - 54) / 13) * 3.2) * (d_hem > 54) * (d_hem < 67) * 1.0, d_hem)
    q = Cloth("Mantle", INK2, seed=200); q.weave(); q.band(d_side, p.Y, 20, 46)
    p.where((d_side < 22) & (d_side < d_hem), q)
    pieces["Mantle"] = p

    p = Cloth("Hood", INK2, seed=300); p.weave()
    if master:
        stars(p, 170, 363, None, .8)
    p.band(p.Y, p.X, 40, 82)
    p.stitch(line(p.Y - 48, 1.2), p.X)
    p.hem(p.h - p.Y)
    pieces["Hood"] = p

    p = Cloth("HoodIn", rgb("121a20"), seed=320); p.weave(tint=.05)
    p.c *= (1.15 * (1 - smooth(.0, .8 * DARK / (LINED - 1), p.Y / p.h)))[..., None]
    pieces["HoodIn"] = p

    p = Cloth("Robe", UMBER, seed=400); p.weave(3.2, .5, .09)
    d_hem = p.h - p.Y
    if master:
        stars(p, 520, 463, dusk(p, .66, .97) * .7, .85)
    p.band(d_hem, p.X, 36, 70, HEM)
    front = np.abs(p.X - p.w / 2)
    # The front laps, bound with braid from collar to hem.
    lap = np.abs(p.X - p.w * .5 - 10)
    p.lay(line(lap, 11, 1) * .8, HEM, .5)
    for at in (8, -8):
        p.stitch(line(p.X - p.w * .5 - 10 - at, 1.1), p.Y)
    k = p.Y * TAU / 30
    p.stitch(line((p.X - p.w * .5 - 10) - 4.2 * np.sin(k), 1.2), p.Y)
    p.stitch(line((p.X - p.w * .5 - 10) + 4.2 * np.sin(k), 1.2), p.Y)
    p.c *= (1 - .55 * smooth(1.2, .2, lap / 12 - .35) * 0)[..., None]
    dirt = smooth(.86, 1.0, p.Y / p.h + .10 * (fbm(p.z.shape, 60, 441, 4) - .5) * 2)
    p.c = p.c * (1 - .38 * dirt[..., None]) + (DUST if master else rgb("4a4033")) * .38 * dirt[..., None]
    pieces["Robe"] = p

    for i, s in enumerate("RL"):
        p = Cloth("Sleeve" + s, UMBER, seed=500 + i * 20); p.weave(3.2, .5, .09)
        pieces["Sleeve" + s] = p
        p = Cloth("Cuff" + s, HIDE, seed=540 + i * 20); leather(p, 545 + i * 20, .8)
        t = p.Y / p.h
        p.lay(line(p.Y - 38, 9, 1.5) * .8, HIDE * .62, -.4)
        for at in (28, 48, p.h - 14):
            p.stitch(line(p.Y - at, 1.0) * (np.mod(p.X, 9) < 5.5), p.X, TUFT, .8)
        k = np.mod(p.X, p.w / 9) - p.w / 18
        p.stitch(line(np.hypot(k, p.Y - 38) - 4.2, 1.2), p.X, BRONZE, 1.2)
        pieces["Cuff" + s] = p

    p = Cloth("Lining", RUST, seed=600); p.weave(3.2, .5, .10)
    d = np.minimum(np.minimum(p.X, p.w - p.X), p.h - p.Y)
    if master:
        stars(p, 520, 663, .35 + .65 * p.Y / p.h, .62)
    p.lay((1 - smooth(9, 11, d)) * .8, NIGHT, .4); p.stitch(line(d - 11, 1.0), p.X + p.Y)
    pieces["Lining"] = p

    p = Cloth("Cowl", SCARF, seed=620); p.weave(4.2, .9, .16)
    pieces["Cowl"] = p

    p = Cloth("Belt", HIDE * .92, seed=640); leather(p, 641)
    for at in (13, p.h - 13):
        p.stitch(line(p.Y - at, .9) * (np.mod(p.X, 10) < 6), p.X, TUFT, .8)
    # The buckle, in the middle of the front.
    bx, by = np.abs(p.X - p.w / 2 - 14), np.abs(p.Y - p.h / 2)
    frame = np.maximum(bx / 23, by / 17) ** 1
    buckle = (frame < 1) & (frame > .66)
    p.lay(buckle * 1.0, BRONZE, 5.0); p.metal[buckle] = 1
    prong = (np.abs(p.Y - p.h / 2) < 2.3) & (p.X - p.w / 2 - 14 > -23) & (p.X - p.w / 2 - 14 < 15)
    p.lay(prong * 1.0, BRONZE * 1.12, 5.5); p.metal[prong] = 1
    for i in range(1, 6):
        hole = np.hypot(p.X - p.w / 2 - 14 + 26 + i * 17, p.Y - p.h / 2)
        p.lay(1 - smooth(1.6, 2.8, hole), HIDE * .25, -2)
    pieces["Belt"] = p

    p = Cloth("Pouch", HIDE * 1.05, seed=660); leather(p, 661)
    # u starts at one side: the front is the first half.
    u = p.X / p.w; v = p.Y / p.h
    flap = .50 + .10 * np.cos((u - .25) * TAU * .98)
    edge = (v - flap) * p.h
    front = (u < .5)
    p.c *= np.where(front & (edge > 0) & (edge < 14), .55 + .45 * smooth(0, 14, edge), 1)[..., None]
    p.z += np.where(front & (edge < 0), 3.5, 0)
    p.stitch(line(edge + 9, 1.1) * front * (np.mod(p.X, 9) < 5.5), p.X, TUFT, .8)
    r = np.hypot(p.X - p.w * .25, (p.Y - p.h * .52))
    p.lay(1 - smooth(8, 9.5, r), BRONZE, 4); p.metal[r < 9] = 1
    p.lay(line(r - 5, 1.1), BRONZE * .5, -1)
    pieces["Pouch"] = p

    p = Cloth("Brooch", BRONZE, .10, seed=680)
    dx, dy = p.X - p.w / 2, p.Y - p.h / 2
    r = np.hypot(dx, dy) / (p.w / 2); a = np.arctan2(dy, dx)
    # An eclipse: a dark disc, its bright ring, and rays to a beaded rim.
    p.lay(1 - smooth(.26, .29, r), rgb("23303a"), -1)
    p.lay(line((r - .33) * 90, 3.4), BRONZE * 1.35, 5)
    ray = np.abs(np.mod(a * 16 / TAU, 1) - .5) * 2
    mask = smooth(.40, .46, r) * (1 - smooth(.62, .68, r))
    p.z += mask * ray * 5; p.c *= (1 - mask * (1 - ray) * .55)[..., None]
    bead = np.hypot((np.mod(a * 30 / TAU, 1) - .5) * TAU * .78 / 30 * 90, (r - .78) * 90)
    p.lay(1 - smooth(4.4, 6.0, bead), BRONZE * 1.25, 5)
    p.c *= (1 - .45 * line((r - .70) * 90, 2.5) - .35 * smooth(.86, 1, r))[..., None]
    p.c *= (1 + .5 * (fbm(p.z.shape, 14, 683, 3) - .5))[..., None]
    p.metal[:] = 1
    pieces["Brooch"] = p

    p = Cloth("Limbs", rgb("000000"), seed=720)
    old = load("limbs")[p.box]; up = load("high_up")[..., 2]
    up = np.asarray(Image.fromarray(up.astype(np.float32)).resize((SIZE, SIZE), Image.NEAREST), float)[p.box]
    lum = old @ [.3, .59, .11]
    shade = lum / np.maximum(blur(lum, 40), .05)
    q = Cloth("Limbs", HIDE * .78, .22, seed=722); leather(q, 723, .6)
    glove = np.clip(q.c * np.clip(shade, .35, 1.6)[..., None], 0, 1)
    hand = (up > .6)[..., None]
    p.c = np.where(hand, glove, old * np.array([.80, .76, .74]))
    if master:
        # Hands of light: dim in the cuff and bright at the fingers' ends. The boots are dyed.
        across = load("high_up")[..., 0]
        across = np.asarray(Image.fromarray(across.astype(np.float32)).resize((SIZE, SIZE), Image.NEAREST), float)[p.box]
        light = np.where(across[..., None] > 0, SUNLIGHT, MOONLIGHT)
        bright = smooth(1.00, .84, up)[..., None]
        pale = smooth(.86, .78, up)[..., None] * .14
        p.c = np.where(hand, light * (.30 + .45 * bright), old @ np.array([.3, .59, .11])[:, None] * np.array([.62, .62, .86]))
        p.lit = np.where(hand, (light * (1 - pale) + pale) * (.14 + .66 * bright) * np.clip(shade, .55, 1.25)[..., None], 0)
    p.z = np.where(hand[..., 0], q.z * .6, 0)
    pieces["Limbs"] = p

    for name, p in pieces.items():
        colour[p.box] = p.c; height[p.box] = p.z; lit[p.box] = p.lit
        dull[p.box] = 1 - .75 * p.metal
    # Folds: light from the sky, bright ridges, dark valleys.
    nz = facing[..., 2]
    ridge = np.zeros((SIZE, SIZE))
    for name in pieces:
        box = pieces[name].box
        t = tangent[box]
        for r, k in ((2, 1.0), (7, 2.9), (18, 6.0), (38, 9.0)):
            x, y = blur(t[..., 0], r), blur(t[..., 1], r)
            ridge[box] += (np.gradient(x, axis=1) - np.gradient(y, axis=0)) * k
    ridge = np.clip(ridge, -.52, .55)
    made_ = np.ones((SIZE, SIZE)); box = pieces["Limbs"].box
    keep = 1 - .55 * made_; soft = np.ones((SIZE, SIZE)); soft[box] = .45
    light = .40 + .78 * np.clip(ao, 0, 1) ** 1.35
    light *= .93 + .20 * nz * soft
    light *= 1 + ridge * 1.35 * soft
    warm = np.stack([1 + .10 * (light - 1), np.ones_like(light), 1 - .10 * (light - 1)], -1)
    colour = colour * light[..., None] * warm * 1.10
    # A dry brush over the crests.
    crest = np.clip(ridge * 2.4, 0, 1) * soft * (fbm((SIZE, SIZE), 7, 911, 2) > .46)
    colour += (colour * .55 + .015) * crest[..., None]
    colour = np.clip(colour, 0, 1)
    # Thread, grain and stitches into the relief.
    n = tangent.copy()
    k = .085
    n[..., 0] -= np.gradient(height, axis=1) * k * 3
    n[..., 1] += np.gradient(height, axis=0) * k * 3
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    save = lambda a, name, q: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, name), quality=q, subsampling=0)
    save(colour, WHO + "_color.jpg", 88)
    save(n * .5 + .5, WHO + "_relief.jpg", 88)
    if master:
        # Half as large: light needs no weave. What lies in a deep fold shines less.
        lit = np.clip(lit, 0, 1) * (.35 + .65 * np.clip(ao, 0, 1))[..., None]
        save(lit.reshape(SIZE // 2, 2, SIZE // 2, 2, 3).mean((1, 3)) * 1.15, WHO + "_glow.jpg", 90)
    print("   painted", os.path.getsize(os.path.join(OUT, WHO + "_color.jpg")), os.path.getsize(os.path.join(OUT, WHO + "_relief.jpg")))


# ---------------------------------------------------------------- bones

CLOAK_NET = (11, 7)          # columns round, rows down
MANTLE_NET = (13, 4)


def pattern(ob, name):
    """Each vertex's own place on its pattern, u across and v down."""
    x, y, w, h = SHEET[name]
    uv = np.empty(len(ob.data.loops) * 2, dtype=np.float32); ob.data.uv_layers["UVMap"].data.foreach_get("uv", uv)
    vi = np.empty(len(ob.data.loops), dtype=np.int32); ob.data.loops.foreach_get("vertex_index", vi)
    uv = uv.reshape(-1, 2)
    out = np.zeros((len(ob.data.vertices), 2))
    out[vi] = np.stack([(uv[:, 0] * SIZE - x - 1) / (w - 2), ((1 - uv[:, 1]) * SIZE - y - 1) / (h - 2)], -1)
    return np.clip(out, 0, 1)


def sample(P, u, v):
    nv, nu = P.shape[:2]
    a, b = v * (nv - 1), u * (nu - 1)
    i = np.clip(np.floor(a).astype(int), 0, nv - 2); j = np.clip(np.floor(b).astype(int), 0, nu - 2)
    f = (a - i)[..., None]; g = (b - j)[..., None]
    return (P[i, j] * (1 - g) + P[i, j + 1] * g) * (1 - f) + (P[i + 1, j] * (1 - g) + P[i + 1, j + 1] * g) * f


def trunk_weights(P):
    """Robe, belt and pouch: chest above the belt, legs below it."""
    x, z = P[:, 0], P[:, 2]
    chest = smooth(1.02, 1.17, z)
    legs = smooth(.96, .52, z) * .92
    right = smooth(-.105, .105, x)
    shin = smooth(.60, .28, z) * .62
    W = {"Chest": chest, "Hips": (1 - chest) * (1 - legs)}
    for s, share in (("R", right), ("L", 1 - right)):
        W["Thigh" + s] = (1 - chest) * legs * share * (1 - shin)
        W["Shin" + s] = (1 - chest) * legs * share * shin
    return W


def shoulder_weights(P):
    """Cloth over the shoulders: more the arm's, the further out it lies."""
    x, y, z = P.T
    W = {"Chest": np.ones(len(P))}
    for s, sign in (("R", 1), ("L", -1)):
        out = smooth(.075, .235, x * sign) * smooth(1.60, 1.47, z)
        low = smooth(1.27, 1.12, z) * smooth(.15, .26, x * sign)
        W["Arm" + s] = out * (1 - .45 * low) * .92
        W["Elbow" + s] = out * .45 * low * .92
        W["Chest"] = W["Chest"] - out * .92
    return W


def arm_weights(P, s):
    a, e, w = (np.array(p[s]) for p in (SHOULDER, ELBOW, WRIST))
    up = ((P - a) @ (e - a)) / np.dot(e - a, e - a)
    fore = ((P - e) @ (w - e)) / np.dot(w - e, w - e)
    bend = smooth(-.16, .20, fore) * smooth(.80, 1.02, up)
    chest = smooth(.16, -.12, up) * .7
    W = {"Chest": chest, "Arm" + s: (1 - chest) * (1 - bend)}
    r1 = smooth(.10, .40, fore); r2 = smooth(.42, .74, fore); h = smooth(.90, 1.06, fore)
    W["Elbow" + s] = bend * (1 - r1)
    W["Roll1" + s] = bend * r1 * (1 - r2)
    W["Roll2" + s] = bend * r2 * (1 - h)
    W["Hand" + s] = bend * h
    return W


def net_weights(uv, cols, rows, label):
    c = uv[:, 0] * (cols - 1); r = uv[:, 1] * (rows - 1)
    i = np.clip(np.floor(c).astype(int), 0, cols - 2); j = np.clip(np.floor(r).astype(int), 0, rows - 2)
    f, g = smooth(0, 1, c - i), r - j
    W = {}
    for di, dj, w in ((0, 0, (1 - f) * (1 - g)), (1, 0, f * (1 - g)), (0, 1, (1 - f) * g), (1, 1, f * g)):
        for a in range(cols):
            for b in range(rows):
                m = (i + di == a) & (j + dj == b) & (w > 0)
                if m.any():
                    W.setdefault("%s%d_%d" % (label, a, b), np.zeros(len(uv)))[m] += w[m]
    return W


def give(ob, W):
    names = list(W)
    M = np.stack([W[n] for n in names], 1)
    M[M < .004] = 0
    order = np.argsort(-M, 1)[:, 4:]
    np.put_along_axis(M, order, 0, 1)
    M /= np.maximum(M.sum(1, keepdims=True), 1e-9)
    ob.vertex_groups.clear()
    for k, n in enumerate(names):
        idx = np.nonzero(M[:, k])[0]
        if len(idx):
            g = ob.vertex_groups.new(name=n)
            for i in idx:
                g.add([int(i)], float(M[i, k]), "REPLACE")


def godot(p):
    return [round(float(p[0]), 5), round(float(p[2]), 5), round(float(-p[1]), 5)]


def rig(work):
    import bpy
    G = grids(work)
    bpy.ops.wm.open_mainfile(filepath=baked(work, "light.blend"))
    pieces = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
    kept = {}
    ob = pieces["Limbs"]
    names = [g.name for g in ob.vertex_groups]
    for v in ob.data.vertices:
        for g in v.groups:
            kept.setdefault(names[g.group], np.zeros(len(ob.data.vertices)))[v.index] = g.weight
    give(ob, {n: w for n, w in kept.items() if not n.startswith("Drape")})
    nets = {}
    for label, piece, (cols, rows) in (("Drape", "Cloak", CLOAK_NET), ("Mantle", "Mantle", MANTLE_NET)):
        U, V = np.meshgrid(np.linspace(0, 1, cols), np.linspace(0, 1, rows))
        nets[label] = sample(G[piece], U, V).transpose(1, 0, 2)
    for name, ob in pieces.items():
        P = coords(ob)
        if name == "Limbs":
            continue
        if name in ("Robe", "Belt", "Pouch"):
            W = trunk_weights(P)
        elif name[:-1] in ("Sleeve", "Cuff"):
            W = arm_weights(P, name[-1])
        elif name in ("Cloak", "Lining"):
            W = net_weights(pattern(ob, name), *CLOAK_NET, "Drape")
        elif name == "Mantle":
            W = net_weights(pattern(ob, name), *MANTLE_NET, "Mantle")
        elif name == "Brooch":
            W = {"Chest": np.ones(len(P))}
        else:
            k = smooth(1.52, 1.64, P[:, 2])
            W = {"Head": k, "Chest": 1 - k}
        give(ob, W)
        ob.data.uv_layers.active = ob.data.uv_layers["UVMap"]
    limbs_ = pieces["Limbs"]
    limbs_.data.uv_layers.remove(limbs_.data.uv_layers["Old"])
    bpy.ops.import_scene.gltf(filepath=BASE)
    rig_ = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in list(bpy.data.objects):
        if o.name.startswith(("Outfit", "Icosphere")):
            bpy.data.objects.remove(o)
    skin = bpy.data.materials.new("Skin")
    for ob in pieces.values():
        ob.data.materials.clear(); ob.data.materials.append(skin)
        ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
        for a in list(ob.data.color_attributes):
            ob.data.color_attributes.remove(a)
    # What is under the hood stays a piece of its own.
    dark = pieces.pop("Void")
    only(limbs_)
    for ob in pieces.values():
        ob.select_set(True)
    bpy.ops.object.join()
    outfit = limbs_; outfit.name = "Outfit"; outfit.data.name = "Outfit"
    only(rig_)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig_.data.edit_bones
    for b in [b for b in eb if b.name.startswith("Drape")]:
        eb.remove(b)
    for label, N in nets.items():
        for c in range(N.shape[0]):
            for r in range(N.shape[1]):
                b = eb.new("%s%d_%d" % (label, c, r))
                b.head = N[c, r]; b.tail = N[c, r] + np.array([0, 0, .1]); b.roll = 0
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob in (outfit, dark):
        ob.parent = rig_
        m = ob.modifiers.new("Armature", "ARMATURE"); m.object = rig_
    for o in bpy.data.objects:
        o.select_set(o in (rig_, outfit, dark) or o.name in ("Sword", "Moonstone"))
    print("   triangles", sum(len(p.vertices) - 2 for p in outfit.data.polygons), "bones", len(rig_.data.bones), "actions", len(bpy.data.actions))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, WHO + ".glb"), export_format="GLB", use_selection=True, export_animations=True,
        export_animation_mode="ACTIONS", export_materials="EXPORT", export_image_format="NONE", export_yup=True, export_skins=True,
        export_influence_nb=4, export_force_sampling=False, export_apply=False, export_extras=False)
    # The nets the game hangs the cloth on (game/drape_cloth.gd).
    flat = nets["Drape"].reshape(-1, 3)
    arms = shoulder_weights(flat)
    arm = np.clip(arms["ArmR"] + arms["ArmL"] + arms["ElbowR"] + arms["ElbowL"], 0, 1) * smooth(1.0, 1.35, flat[:, 2]) * .35
    side = lambda N: ["R" if N[c].mean(0)[0] > 0 else "L" for c in range(N.shape[0])]
    json.dump({"cols": CLOAK_NET[0], "rows": CLOAK_NET[1], "rest": [godot(p) for p in flat], "arm": [round(float(a), 3) for a in arm],
        "side": side(nets["Drape"]), "radius": {"ArmR": .082, "ElbowR": .070, "ThighR": .135, "ShinR": .155, "ArmL": .082, "ElbowL": .070, "ThighL": .135, "ShinL": .155},
        "scale": 1.0}, open(os.path.join(OUT, WHO + "_cape_net.json"), "w"))
    flat = nets["Mantle"].reshape(-1, 3)
    W = shoulder_weights(flat)
    rides = []
    for i in range(len(flat)):
        share = sorted(((n, float(w[i])) for n, w in W.items() if w[i] > .02), key=lambda t: -t[1])
        total = sum(w for _, w in share)
        rides.append([[n, round(w / total, 3)] for n, w in share])
    json.dump({"cols": MANTLE_NET[0], "rows": MANTLE_NET[1], "rest": [godot(p) for p in flat], "arm": [0.0] * len(flat), "side": side(nets["Mantle"]),
        "radius": {}, "scale": .5, "rides": rides}, open(os.path.join(OUT, WHO + "_mantle_net.json"), "w"))


if __name__ == "__main__":
    stage, work, more = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(work, exist_ok=True)
    if "gamemaster" in more:
        WHO = more.pop(more.index("gamemaster"))
    globals()[stage](work, *more)
