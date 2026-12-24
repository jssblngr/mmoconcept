"""A new neck that joins bare painted skin, for a body whose collar is too wide to hide where one begins.

A body asks for it with "join" in BODY (people/<body>.py): how high the join runs all round the neck, as (degrees round,
0 in front and + to +x, height in metres on the figure). There face_cut.py cuts, a little above the line, and measures
the painted skin into people/<body>.npz. Then the new neck
  - lies on the painted skin's own surface at the line, a millimetre outside it, and dives under it just below;
  - goes with the same two bones as the painted skin does there;
  - takes the painted skin's own colours as it comes down to the line, turned to this face's skin by the sum the game
    itself uses for the hands (painted_guise.gdshader), so that the two match in any skin colour chosen later.
"""
import json
from pathlib import Path

import cv2
import numpy as np

import face_field as F
from face_bodies import BODIES, measure, measured

STEP, TURN = .002, 2.0          # metres of height and degrees to each place measured
NEAR = .0012                    # how far outside the painted skin the new one lies
A = Path(__file__).resolve().parents[2] / "game/art/painted"


def bare(body):
    return "join" in BODIES[body]


def around(body, g):
    """Degrees round the neck, how far from its middle, and how far above the join, in metres."""
    x, z = BODIES[body]["neck"][:2]
    d = g[:, [0, 2]] - [x, z]
    az = np.degrees(np.arctan2(d[:, 0], -d[:, 1]))
    line = np.array(sorted(BODIES[body]["join"]), float)
    from scipy.interpolate import PchipInterpolator
    a = np.concatenate([line[:, 0] - 360, line[:, 0], line[:, 0] + 360])
    return az, np.hypot(*d.T), g[:, 1] - PchipInterpolator(a, np.tile(line[:, 1], 3))(az)


def measure_skin(body, p, tris, uv, head, picture):
    """The painted neck and shoulders laid flat: how far they stand from the middle, their colour, and how much of them
    goes with the Head bone."""
    ys = [y for _, y in BODIES[body]["join"]]
    low, high = min(ys) - .17, max(ys) + .06
    x, z = BODIES[body]["neck"][:2]
    c = p[tris].mean(1)
    tris = tris[(c[:, 1] > low - .03) & (c[:, 1] < high + .03) & (np.hypot(c[:, 0] - x, c[:, 2] - z) < .30)]
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 700)
    s, t = np.einsum("kc,tcu->tku", w, p[tris]).reshape(-1, 3), np.einsum("kc,tcu->tku", w, uv[tris]).reshape(-1, 2)
    hd = np.einsum("kc,tc->tk", w, head[tris]).ravel()
    n = picture.shape[0]
    col = picture[(t[:, 1] * (n - 1)).astype(int) % n, (t[:, 0] * (n - 1)).astype(int) % n]
    az, r, up = around(body, s)
    H, W = int(round((high - low) / STEP)), int(360 / TURN)
    i, j = ((s[:, 1] - low) / STEP).astype(int), ((az + 180) / TURN).astype(int) % W
    ok = (i >= 0) & (i < H)
    # Only what is coloured like skin, and of that the innermost: cloth lies outside it, a chin or a plait overhead too.
    red, green, blue = col[:, 0], col[:, 1], col[:, 2]
    ok &= (green / np.maximum(red, .01) < .76) & (blue / np.maximum(red, .01) < .56) & (red > .34)
    order = np.argsort(-r[ok])
    R, C, D = np.full((H, W), np.nan), np.zeros((H, W, 3)), np.zeros((H, W))
    R[i[ok][order], j[ok][order]] = r[ok][order]
    C[i[ok][order], j[ok][order]] = col[ok][order]
    D[i[ok][order], j[ok][order]] = hd[ok][order]
    y, a = np.mgrid[0:H, 0:W]
    here = np.stack([x + np.sin(np.radians(a * TURN - 180 + TURN / 2)), low + (y + .5) * STEP, z - np.cos(np.radians(a * TURN - 180 + TURN / 2))], -1).reshape(-1, 3)
    up = around(body, here)[2].reshape(H, W)
    # Colours are trusted only near the line, where all is skin. A gleam painted on it counts at the line itself, so that
    # it runs out on the new neck and doesn't stop dead, but not higher up.
    v = C.max(2)
    near = np.isfinite(R) & (up > -.012) & (up < .010)
    plain = np.isfinite(R) & (np.abs(up + .001) < .020) & (np.abs(v - np.median(v[near])) < .20) & (C[..., 1] / np.maximum(C[..., 0], .01) < .74)
    at_line = near & (np.abs(up) < .007) & (C[..., 1] / np.maximum(C[..., 0], .01) < .85) & (v > .3)
    calm = spread(C, plain)
    C = calm + (spread(C, plain | at_line) - calm) * (1 - F.step(up, .003, .020))[..., None]
    D, R = (bridge(k, np.isfinite(R)) for k in (D, R))
    soft = lambda k, s: np.stack([cv2.GaussianBlur(np.concatenate([q, q, q], 1).astype(np.float32), (0, 0), s)[:, W:2 * W] for q in np.moveaxis(np.atleast_3d(k), 2, 0)], 2).squeeze()
    measure(body, join_r=soft(R, .8).astype(np.float32), join_colour=soft(C, 1.0).astype(np.float32), join_head=soft(D, 1.5).astype(np.float32), join_low=np.array(low))
    print("   join: skin %.0f to %.0f mm from the middle at the line" % tuple(np.percentile(R[np.abs(up) < STEP], [1, 99]) * 1000))


def bridge(k, known):
    """Fills what was hidden under hair with the smoothest skin between its edges."""
    W = known.shape[1]
    out, there = np.concatenate([spread(k, known)] * 3, 1).astype(np.float32), np.concatenate([known] * 3, 1)
    kept = out.copy()
    for wide in (9, 5, 3, 3):
        for _ in range(120):
            out = np.where(there, kept, cv2.blur(out, (wide, wide)))
    return out[:, W:2 * W]


def spread(k, known):
    from scipy.ndimage import distance_transform_edt
    W = known.shape[1]
    i, j = distance_transform_edt(~np.concatenate([known] * 3, 1), return_distances=False, return_indices=True)
    return k[i[:, W:2 * W], j[:, W:2 * W] % W]


def at(body, key, az, y):
    from scipy.ndimage import map_coordinates
    k = measured(body)
    m = k[key]
    where = [np.clip((y - float(k["join_low"])) / STEP - .5, 0, m.shape[0] - 1), (az + 180) / TURN - .5]
    read = lambda q: map_coordinates(q, where, order=1, mode="grid-wrap")
    return read(m) if m.ndim == 2 else np.stack([read(m[..., i]) for i in range(m.shape[2])], 1)


def goal(body, az, y, up, r):
    """How far from the middle the new skin should be at and below the line."""
    R = at(body, "join_r", az, y)
    lean = (at(body, "join_r", az, y + .004) - at(body, "join_r", az, y - .004)) / .008
    out = np.interp(up, [-.034, -.017, -.0095, -.005], [-.014, -.0055, -.0002, NEAR]) * np.minimum(np.sqrt(1 + lean ** 2), 2.5)
    # Below the line it goes straight down inside, as the shoulders spread away from it.
    line = at(body, "join_r", az, y - up - .005)
    return np.minimum(R + out, np.where(up < -.005, line + out, 9))


def lay(body, g):
    """Brings the last of the neck on to the painted skin; g are places on the figure. Behind and at the sides, where
    the painted neck runs on up under the hair, it follows it further than at the throat, where a chin was."""
    az, r, up = around(body, g)
    reach = .020 + .030 * F.step(np.abs(az), 40, 85)
    w = (1 - F.step(up, .006, reach)) * (up < reach)
    new = r + (goal(body, az, g[:, 1], up, r) - r) * w
    x, z = BODIES[body]["neck"][:2]
    out = g.copy()
    out[:, [0, 2]] = [x, z] + (g[:, [0, 2]] - [x, z]) * (new / np.maximum(r, 1e-6))[:, None]
    return out


def base(body, g, c, hair):
    """For face_build.eased: which coarse places belong to the join, and where they go. g: on the figure. c: canon."""
    x, z = BODIES[body]["neck"][:2]
    neck = np.abs(c[:, 1] + 13) < 1.2
    off = np.array([x, z]) - g[neck][:, [0, 2]].mean(0)
    on = g + np.array([off[0], 0, off[1]])
    az, r, up = around(body, on)
    top = .004 + .024 * F.step(np.abs(az), 45, 90)
    mine = (up < top) & ~hair & ((c[:, 1] < -11.5) | (c[:, 2] < -7))
    to = on[mine].copy()
    to[:, [0, 2]] = [x, z] + (to[:, [0, 2]] - [x, z]) * (goal(body, az[mine], to[:, 1], up[mine], r[mine]) / np.maximum(r[mine], 1e-6))[:, None]
    print("neck moved %.1f mm across, %.1f back; %d places on the join" % (off[0] * 1000, off[1] * 1000, mine.sum()))
    return mine, to


def follow(body, g, head):
    """How much of each place goes with the head: as the painted skin does, near the line."""
    az, r, up = around(body, g)
    w = 1 - F.step(up, .0, .045)
    return head + (at(body, "join_head", az, g[:, 1]) - head) * w


def light_of(c):
    return c @ np.array([.299, .587, .114])


def as_hands(c, hands, was):
    """What painted_guise.gdshader makes of painted skin c when the hands are to be `hands`."""
    light, l0 = light_of(c), light_of(np.asarray(was))
    r = np.maximum(light, .004) / max(l0, .02)
    lift = np.clip((light_of(np.asarray(hands)) - l0) * 1.1, 0, .5)
    r = np.maximum(r ** (1 - lift), lift * 1.3)
    r = np.where(r < 1.25, r, 1.25 + (r - 1.25) * .35)
    out = np.asarray(hands)[None] * r[:, None]
    out = out + (1 - out) * np.clip((r - 1) * .12, 0, .35)[:, None]
    flush = (c / np.maximum(light, .02)[:, None]) / (np.asarray(was) / l0)
    return out * (1 + (np.clip(flush, .6, 1.6) - 1) * .6)


def colour(body, g, c, own, hands):
    """The face's colours `own` at places g on the figure, brought to the painted skin's towards the line."""
    az, r, up = around(body, g)
    was = json.loads((A / "looks.json").read_text())[body]["skin"]
    theirs = as_hands(at(body, "join_colour", az, g[:, 1]), hands, was)
    w = 1 - F.step(up + .006 * F.noise(c, 1.1, 91, 2), .002, .032 + .022 * F.step(np.abs(az), 45, 95))
    return own + (theirs - own) * w[:, None], w
