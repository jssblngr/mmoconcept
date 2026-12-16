"""Dwarf rig fit and hair ornaments in the common tailoring space."""
import numpy as np

from pieces import bone, smooth


def fit(p):
    """Map joints and clothing together. Keep feet full size and faces expressive."""
    x, y, z = np.asarray(p).T
    head = smooth(z, 1.36, 1.54)
    trunk = smooth(z, .13, .89)
    width = 1.15 + .14 * trunk - .15 * head
    depth = 1.02 + .17 * trunk - .11 * head
    height = np.interp(z, [0, .105, .948, 1.48, 1.9], [0, .105, .664, 1.085, 1.505])
    return np.stack([x * width, y * depth, height], axis=-1)


def tube(piece, path, radius, slot="hair", tone=.9, sides=8):
    """Sweep tapered locks and metal ferrules along a centreline."""
    path = np.array(path)
    tangent = np.gradient(path, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    u = np.cross(tangent, [0, 1, 0])
    u /= np.linalg.norm(u, axis=1, keepdims=True)
    v = np.cross(tangent, u)
    a = np.arange(sides) * (2 * np.pi / sides)
    ring = u[:, None] * np.cos(a)[:, None] + v[:, None] * np.sin(a)[:, None]
    pts = path[:, None] + ring * np.broadcast_to(radius, len(path))[:, None, None]
    faces = [[k+i, k+(i+1)%sides, k+sides+(i+1)%sides, k+sides+i]
             for k in range(0, (len(path)-1)*sides, sides) for i in range(sides)]
    faces += [list(reversed(range(sides))), list(range(pts.size//3-sides, pts.size//3))]
    shade = np.tile(tone * (.93 + .07 * np.cos(3*a)), len(path))
    piece.add(pts.reshape(-1, 3), faces, np.repeat(shade[:, None], 3, 1), bone(("Head", 1)), slot)


def plait(piece, start, end, r):
    a, b = np.array(start), np.array(end)
    t = np.linspace(0, 1, 26)
    for i in range(3):
        phase = 3 * np.pi * t + i * 2 * np.pi / 3
        offset = np.column_stack([np.sin(phase), .43*np.sin(2*phase), t*0])
        path = a + (b-a)*t[:, None] + offset*r*(1-.4*t[:, None])
        tube(piece, path, r*(.84-.36*t), tone=.78+.12*i, sides=6)
    for t in (.17, .88):
        c = a + (b-a)*t
        w = r*(1.92-.67*t)
        tube(piece, [c+(b-a)*d for d in (-.055, -.04, .04, .055)],
             w*np.array([.84, 1, 1, .84]), "metal", 1.15, 10)
    tube(piece, [b+(b-a)*d for d in (-.06, .045, .18)], [r, 1.22*r, .001])


def adorn(parts, marks):
    hair = next(p for p in parts if p.name == "Hair")
    beard = next((p for p in parts if p.name == "Beard"), None)
    if beard is None:
        for s in (-1, 1):
            tube(hair, [(s*.063, .09, 1.719), (s*.082, .081, 1.68), (s*.089, .085, 1.629)],
                 [.014, .021, .019])
            plait(hair, (s*.09, .086, 1.642), (s*.097, .126, 1.446), .014)
        # A diagonal brass pin through the coiled knot.
        tube(hair, [(-.076, -.098, 1.632), (.078, -.098, 1.724)], .005, "metal", 1.2)
        tube(hair, [(.069, -.098, 1.719), (.079, -.098, 1.725), (.091, -.098, 1.732)],
             [.005, .014, .002], "metal", 1.2)
        # Coiled knot over the gather.
        for i in range(4):
            t = np.linspace(0, 2*np.pi, 18)
            tube(hair, np.column_stack([(.057-.008*i)*np.cos(t), -.068-.014*i+.006*np.sin(4*t),
                                        1.676+(.051-.008*i)*np.sin(t)]), .023, tone=.75+.09*i)
        return
    _, y, z = marks["mouth"]["centre"]
    # Fan the cheek locks into a full, layered beard below the lower lip.
    for i in range(-5, 6):
        x = i/5
        f = x*x
        tube(beard, [(x*.066, y-.051*f, z-.021+.024*f),
                     (x*.068, y-.042*f, z-.06+.021*f),
                     (x*.058, y+.007-.026*f, z-.132+.035*f),
                     (x*.033, y+.022-.018*f, z-.225+.068*f)],
             [.014, .032, .029, .002], tone=.79+.13*np.cos(5*i))
    for s in (-1, 1):
        for i in range(3):
            tube(beard, [(s*.003, y+.006, z+.011), (s*.027, y+.013, z+.006-.004*i),
                         (s*.052, y+.002, z-.012-.005*i), (s*.073, y-.015, z-.021-.009*i),
                         (s*.087, y-.029, z-.009-.014*i)],
                 [.005, .009, .012, .009, .001], tone=1-.12*i)
        plait(beard, (s*.054, y+.002, z-.045), (s*.034, y+.052, z-.222), .014)
