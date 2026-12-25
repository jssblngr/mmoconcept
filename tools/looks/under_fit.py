"""Shape the exposed body at build time, in the common space of under.py.

The animation rig is a set of pivots inside a coat. In particular, its hips
are not a surface landmark, and its Chest pivot is close to the belt. Use
continuous sections of the original anatomy rather than stretching the
pelvis to fill the space between those two pivots.
"""
from typing import NamedTuple

import numpy as np
from scipy.interpolate import PchipInterpolator


class Build(NamedTuple):
    fork: float       # inside leg
    pelvis: float     # widths relative to the source shape
    waist: float
    ribs: float
    depth: float
    arm: float
    leg: float
    foot: float
    belly: float = 0.


SHAPES = {
    "human_m":    Build(.840, 1.00, 1.03, 1.07, 1.07, 1.13, 1.07, 1.03),
    "human_f":    Build(.834, 1.02, 1.07, 1.04, 1.06, 1.09, 1.04, 1.00),
    "elf_m":      Build(.862, .94, .96, 1.00, .98, 1.02, .96, 1.00),
    "elf_f":      Build(.853, .96, .96, 1.00, .98, 1.02, .98, .99),
    "dwarf_m":    Build(.757, 1.49, 1.64, 1.56, 1.48, 1.85, 1.52, 1.34, .032),
    "dwarf_f":    Build(.756, 1.42, 1.65, 1.52, 1.41, 1.82, 1.48, 1.29, .026),
    "halfling_m": Build(.807, 1.29, 1.44, 1.31, 1.24, 1.46, 1.26, 1.43, .055),
    "halfling_f": Build(.808, 1.28, 1.39, 1.31, 1.22, 1.43, 1.26, 1.42, .032),
    "zo_m":       Build(.816, 1.28, 1.37, 1.45, 1.35, 1.78, 1.37, 1.22, .012),
    "zo_f":       Build(.812, 1.19, 1.34, 1.39, 1.24, 1.63, 1.25, 1.17),
}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t*t*(3 - 2*t)


def fit(body, p, w, col, old, new, neck):
    """Map height and cross sections separately. Keep the actual ankle,
    elbow and wrist of each side, even on asymmetrical rigs."""
    b = SHAPES[body]
    x, y, z = p.T
    ax = np.abs(x)
    nx, nz, radius = neck
    female = body.endswith("_f")
    short = body.startswith("halfling")
    shoulder = new["ArmR"][1] - (.004 if short else .036)
    head = new["Head"][1]
    hip = b.fork + .104
    waist = hip + .082
    span = shoulder - hip
    breast = hip + span * .77
    ankle = .016 + b.foot * (old["BootR"][1] - .016)
    knee = .5 * (new["ShinL"][1] + new["ShinR"][1]) + .018
    # The small of the back, ribs and shoulders move together. Don't pull
    # their surface towards a moving bone according to its animation weight.
    sy = [0.016, old["BootR"][1], old["ShinR"][1], .84, .94, 1.115, 1.29, 1.365, 1.51, 1.64]
    ty = [0., ankle, knee, b.fork, hip, hip + .38*span, breast, shoulder, head, head + .13]
    height = PchipInterpolator(sy, ty)(y.clip(0., 1.65))
    girth = PchipInterpolator([.80, .95, 1.115, 1.27, 1.39],
                              [b.pelvis, b.pelvis, b.waist, b.ribs, b.ribs])(y.clip(.80, 1.39))
    q = np.column_stack([x*girth, height, (z+.018)*b.depth - .012])
    belly = np.exp(-((y-1.09)/.145)**2)
    q[:, 2] -= b.belly * belly * smooth(.01, -.065, z)
    # Anchor the base of the throat to the common collar of the five faces.
    throat = smooth(1.38, 1.52, y) * smooth(.153, .055, ax)
    scale = radius / (.049 if female else .056)
    q[:, 0] += (nx + x*scale - q[:, 0]) * throat
    q[:, 2] += (nz + (z + .022)*scale - q[:, 2]) * throat

    for s, sign in (("L", -1), ("R", 1)):
        # Below the fork, move the centre of each leg separately. Preserve
        # the angle of the instep and all five toes down to the ground.
        foot, shin = new["Boot"+s], new["Shin"+s]
        side = (x*sign > 0) * smooth(.854, .605, y)
        lower = smooth(.37, .12, y)
        width = b.leg + lower * (b.foot - b.leg)
        width *= 1. - .14*smooth(1.1, 1.5, b.leg)*np.exp(-((y-.40)/.092)**2)
        source = [old[n+s] for n in ("Boot", "Shin", "Thigh")]
        for dim in (0, 2):
            h = [v[1] for v in source]
            origin = np.interp(y, h, [v[dim] for v in source])
            aim = np.interp(y, h, [foot[dim], shin[dim], b.pelvis*source[-1][dim]])
            # A little more space for the inside of the knee and the toes.
            if dim == 0:
                aim = sign*np.maximum(aim*sign, width*.088)
                # Bring the shin under the thigh. The dwarf boot pivot is
                # deliberately wide to clear the leather in the walking clip.
                aim -= sign * (.033 if body.startswith("dwarf") else .009) * np.exp(-((y-.49)/.20)**2)
                aim += sign * np.maximum(0., -z)*.13*lower
            else:
                # Keep the knee cap just forward of the shin, even on rigs
                # whose lower leg was positioned for a thick boot.
                aim += .032 * np.exp(-((y-.55)/.187)**2)
            leg = aim + (p[:, dim] - origin) * width
            q[:, dim] += side * (leg - q[:, dim])

        # Arms include the shoulder cap. Start them a little outside the
        # coat's shoulder pivot, then meet the figure's original hand.
        bones = ["Hand"+s, "Elbow"+s, "Arm"+s]
        src = np.array([old[n] for n in bones])
        dst = np.array([new[n] for n in bones])
        dst[2, 1] = shoulder
        dst[2, 0] += sign * (.010 if female else .014)
        dst[1, 0] += sign * .008
        arm = sum(w[:, col[n]] for n in bones)
        limb = np.empty_like(q)
        mass = b.arm * (1.14 - .06*smooth(1.15, 1.32, y))
        mass *= 1. - .09*np.exp(-((y-1.105)/.055)**2)
        for dim in (0, 2):
            origin = np.interp(y, src[:, 1], src[:, dim])
            aim = np.interp(y, src[:, 1], dst[:, dim])
            limb[:, dim] = aim + mass*(p[:, dim] - origin)
        limb[:, 1] = PchipInterpolator(src[:, 1], dst[:, 1])(y.clip(.64, 1.49))
        q += (limb - q) * arm[:, None]
    # Rise from the deltoid to the neck in two planes. On the shorter
    # rigs keep the shoulders out of the throat, particularly in profile.
    cap = smooth(.065, .143, ax) * np.exp(-((y-1.426)/.09)**2)
    q[:, 1] += (.037 if short else .018) * cap
    return q, waist, b.fork - .111, (breast - .079, breast + .079)


def sculpt(body, p, source, w, col):
    """Small volumes on the template. Paint and relief use the same landmarks
    as the surface, so the shading follows each body through the fit."""
    b = SHAPES[body]
    x, y, z = source.T
    ax = abs(x)
    arm = sum(w[:, col[a+s]] for a in ("Arm", "Elbow", "Hand") for s in "LR")
    strength = .6 if body.startswith("halfling") else min(1.3, b.arm)
    front = smooth(.018, -.05, z)*(1-arm)
    back = smooth(-.015, .045, z)*(1-arm)
    def swell(dx, dy, width, height):
        return np.exp(-((ax-dx)/width)**2 - ((y-dy)/height)**2)

    # Clavicle and hollow beneath. Keep the centre of the sternum inset.
    line = 1.41 + .022*smooth(0., .132, ax)
    chest = .005*swell(.073, line, .073, .012) - .004*swell(.07, line-.028, .061, .018)
    chest -= .005*swell(0., 1.405, .015, .027)
    if body.endswith("_m"):
        pec = 1.274 + .25*(ax-.07)**2 + .018*smooth(.105, .15, ax)
        chest += .016*swell(.076, 1.327, .073, .067)
        chest -= .009*swell(.071, pec, .063, .014) + .006*swell(.0, 1.32, .012, .076)
        # Pairs of shallow volumes, softer towards the lower abdomen.
        for h in (1.229, 1.17, 1.11):
            chest += .008*swell(.039, h, .031, .032)
        chest -= .004*swell(.081, 1.155, .016, .100)
    # Round the linen front across the chest.
    else:
        chest -= .017*swell(.065, 1.278, .048, .045)
    spine = .012*swell(.067, 1.33, .064, .11) - .007*swell(.0, 1.24, .021, .19)
    p[:, 2] += strength * (back*spine - front*chest)
    # Deltoid cap, biceps, and inner forearm. Work away from the wrist.
    p[:, 0] += np.sign(x)*arm*strength*(.018*np.exp(-((y-1.361)/.069)**2)
                                        + .008*np.exp(-((y-1.218)/.065)**2))
    p[:, 2] -= arm*strength*smooth(-.015, -.060, z)*(.015*np.exp(-((y-1.227)/.075)**2)
                                                    + .009*np.exp(-((y-1.052)/.061)**2))
    return front*chest + back*spine


def occlusion(p, n, tris):
    """Bake soft contact shadows at armholes, between legs and around toes.
    Treat nearby faces as small discs, bounded by their solid angle."""
    from scipy.spatial import cKDTree
    a, b, c = p[tris].transpose(1, 0, 2)
    area = np.linalg.norm(np.cross(b-a, c-a), axis=1) * .5
    disks = np.bincount(tris.ravel(), np.repeat(area/3., 3), minlength=len(p))
    tree = cKDTree(p)
    shade = np.zeros(len(p))
    for i in range(0, len(p), 256):
        section = slice(i, i+256)
        dist, j = tree.query(p[section], k=128)
        d = p[j] - p[section, None]
        into = np.maximum(0., np.einsum("ijk,ik->ij", d, n[section]))
        facing = np.maximum(0., -np.einsum("ijk,ijk->ij", d, n[j]))
        denom = np.maximum(dist**2, .000001)
        angle = disks[j]/(np.pi*denom+disks[j])
        shade[section] = (into*facing/denom*angle*smooth(.18, .04, dist)).sum(1)
    return np.clip(shade, 0., .85)
