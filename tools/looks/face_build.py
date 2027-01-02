"""Builds a new head: bones, folds, paint, light, then the small game model.

    MAKEHUMAN=<checkout>/makehuman/data FACES_CACHE=<scratch folder> python3 tools/looks/face_build.py human_m_1 look

Steps: "form" shapes and paints the fine head, "look" also takes quick pictures of it, "bake" lights it into the
game's picture, "game" writes the model. With no step it does form, bake and game. See docs/art/looks/faces.
"""
import json
import math
import os
import sys
import warnings
from pathlib import Path
import time

import bpy
import cv2
import numpy as np
from mathutils import Matrix, Vector

import face_field as F
import face_fold as Fold
import face_join as J
import face_men as H
import face_mesh as M
import face_paint as K
import face_shape as S
from face_bodies import BODIES, body_of, measured
from face_ears import leaf
from face_skin import Surface
from face_skull import TURN, Skull, axis, flat, ray
from scipy.spatial import cKDTree

warnings.filterwarnings("ignore")
T0 = time.time()


def say(*a):
    print("%5.1fs" % (time.time() - T0), *a, flush=True)


def bones(name):
    """The man's coarse shape on the shared quads and his eyeballs, in centimetres from between his eyes."""
    man = H.MEN[name]
    v = M.canon(S.compose(man))
    L = M.build()
    c = L["canon"]
    p = v[L["use"]].copy()
    for at, wide, way in man.get("push", []):
        for side in ((1, -1) if at[0] else (1,)):
            q = np.array([at[0] * side, at[1], at[2]])
            w = np.exp(-((c - q) ** 2).sum(1) / wide ** 2)
            p += w[:, None] * np.array([way[0] * side, way[1], way[2]])
    # The crown a little lower, as the painted people have it, and a neck that fits inside the collar.
    if "neck" in BODIES[body_of(name)]:
        return jawed(name, p, c), M.eyes(v)
    p[:, 1] -= .55 * np.exp(-((c - [0, 10.5, -6]) ** 2).sum(1) / 5.5 ** 2)
    low = F.step(-c[:, 1], 10.5, 14)
    wide = 6.7 + 2.4 * F.step(-c[:, 1], 14.5, 20) * F.step(c[:, 2], -12, -7)
    x, z = wide * np.tanh(p[:, 0] / wide * 1.08), np.maximum(p[:, 2], -14.6 + .4 * np.tanh(p[:, 2] + 14.6))
    p[:, 0] += (x - p[:, 0]) * low
    p[:, 2] += (z - p[:, 2]) * low
    p[:, 2] += 1.9 * F.step(-c[:, 1], 14.5, 20) * np.exp(-(p[:, 0] / 4.5) ** 2) * F.step(c[:, 2], -9, -5)     # breastbone
    hem = F.step(-c[:, 1], 21.2, 23.5) * F.step(c[:, 2], -9, -6)        # tucked down behind the cloth
    p[:, 1] -= 3.0 * hem
    p[:, 2] -= .8 * hem
    return p, M.eyes(v)


# The lower edge of the jaw on the average man, from the nape round to the chin: how far forward, how high.
JAW = ([-15, -10.5, -8.5, -7.0, -5.6, -4.0, -2.0, 0, 2.0], [-5.5, -4.6, -5.0, -6.2, -8.0, -9.4, -10.4, -11.2, -11.7])


def jawed(name, p, c):
    """A neck that leaves the head from under the jaw and not in one line with it ("jaw" in BODY, or a person's own): how wide
    and how deep it is there, of what it was. Without it a slim jaw runs straight down into the collar, and has no corner."""
    how = {**BODIES[body_of(name)].get("jaw", {}), **H.trait(name, "jaw", {})}
    if not how:
        return p
    below = np.interp(c[:, 2], *JAW) - c[:, 1]
    w = F.step(below, how.get("from", .1), how.get("soft", 2.2))
    ring = (np.abs(c[:, 1] + 12.5) < 1.2) & (w > .5)
    mid = np.array([0, (p[ring, 2].max() + p[ring, 2].min()) / 2])
    p = p.copy()
    p[:, 0] *= 1 + (how["wide"] - 1) * w
    z = p[:, 2] - mid[1]
    # The throat goes back further than the nape comes forward, or the head would slide off its neck.
    p[:, 2] = mid[1] + z * (1 + (np.where(z > 0, how["deep"], how.get("nape", 1)) - 1) * w)
    return p


def ears(c):
    """How far each place on the average man is from the nearer ear, in centimetres; 0 on the ear itself."""
    L = M.build()
    e = np.zeros(20000)
    for side in "lr":
        i, d = S.target("ears/%s-ear-wing-incr" % side)
        e[i] = np.linalg.norm(d, axis=1)
    on = (e[L["use"]] > .012).astype(float)
    whole = F.fine(np.c_[on, on * 0, on * 0], "ears")[0][:, 0]        # the same quads, finely divided
    fine = F.fine(L["canon"], "canon")[0]
    return cKDTree(fine[whole > .98]).query(c, distance_upper_bound=4, workers=-1)[0].clip(0, 4)


def to_game(name, p, s):
    return p * s * np.array([-1, 1, -1.]) + np.array(BODIES[body_of(name)]["eyes"])


def skull_of(name):
    return Skull(body_of(name), H.trait(name, "even", "neck" in BODIES[body_of(name)]))


def hang(name):
    """How hair cut for this body goes on this head: a move of the figure's own places, as three rows of four."""
    k = skull_of(name)
    a = np.radians(k.yaw)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    m = k.move[:, :3] @ turn
    return np.c_[m, k.C + aside(name) + k.move[:, 3] * k.scale - m @ k.C]


def aside(name):
    """How far the head is moved from the painted one's place, to stand straight over its collar."""
    body = BODIES[body_of(name)]
    return np.array([body["over"] - Skull(body_of(name)).C[0], 0, 0]) if "over" in body else np.zeros(3)


def on_body(name, g):
    """From the worked head to its place on the figure."""
    k = Skull(body_of(name))
    return k.C + aside(name) + (g - k.C) * k.scale


def off_body(name, g, s):
    """on_body and to_game the other way."""
    k = Skull(body_of(name))
    return (k.C + (g - aside(name) - k.C) / k.scale - np.array(BODIES[body_of(name)]["eyes"])) / (s * np.array([-1, 1, -1.]))


def collared(name, p, c, s):
    """The neck brought inside its body's collar."""
    body = BODIES[body_of(name)]
    if "neck" not in body:
        return p
    if J.bare(body_of(name)):
        g = J.lay(body_of(name), on_body(name, to_game(name, p, s)))
        return off_body(name, g, s)
    from scipy.ndimage import gaussian_filter, map_coordinates
    x, z, thick = body["neck"]
    kept = measured(body_of(name))
    room, low = gaussian_filter(kept["collar"], .8, mode=("nearest", "wrap")), float(kept["collar_low"])
    k = Skull(body_of(name))
    g = on_body(name, to_game(name, p, s))
    under = F.step(-c[:, 1], 9.0, 14.5)                  # the neck and what is below it, never the jaw
    if body.get("chin"):                                 # nor the chin, where it hangs far out over a high collar
        under = under * (1 - F.step(c[:, 2], -3.2, -.6) * F.step(c[:, 1], -13.0, -11.6))
    # Its middle first: over the collar's own middle by the time it is inside.
    neck = (np.abs(c[:, 1] + 15) < 1)
    off = np.array([x, z]) - g[neck][:, [0, 2]].mean(0)
    g[:, [0, 2]] += off * under[:, None]
    d = g[:, [0, 2]] - [x, z]
    r = np.hypot(*d.T)
    turn = np.degrees(np.arctan2(d[:, 0], -d[:, 1]))
    lim = map_coordinates(room, [(g[:, 1] - low) / .003 - .5, (turn + 180) / 5 - .5], order=1, mode="grid-wrap") - .004
    lim = np.where(g[:, 1] > low + .308, .2, lim)
    # No shoulders behind or at the sides: a round neck goes down into the cloth. The open throat may widen.
    lim = np.minimum(lim, thick * H.trait(name, "slim", 1.06) + .15 * (1 - F.step(np.abs(turn), 45, 85)))
    soft = .008
    new = np.where(r > lim - soft, lim - soft * np.exp(-(r - lim + soft) / soft), r)
    g[:, [0, 2]] = [x, z] + d * (1 + (new / np.maximum(r, 1e-6) - 1) * under)[:, None]
    print("neck moved %.1f mm across, %.1f back; drawn in by up to %.1f mm" % (off[0] * 1000, off[1] * 1000, ((r - new) * under).max() * 1000))
    g = k.C + (g - aside(name) - k.C) / k.scale
    return (g - np.array(body["eyes"])) / (s * np.array([-1, 1, -1.]))


def eased(name, coarse, s):
    """seat() for a skull far from this one's own: skull, ears and face are each put where they belong, and all the skin
    between them (brow, temples, round the ears) is bent as little as it can be. Returns the coarse shape."""
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.linalg import spsolve
    L, skull = M.build(), skull_of(name)
    c, q, n = L["canon"], L["quads"], len(L["canon"])
    g = to_game(name, coarse, s)
    az, rho, r = flat(g, skull.C)
    into, ear = skull.under(g), ears(c)
    o, way = ray(az, rho, skull.C)
    move = way * (skull.radius(az, rho) - .0004 - r)[:, None]
    hair = (into > .1) & (ear > 1.3)
    face = (c[:, 2] > -3.6) & (c[:, 1] < 1.2) | (c[:, 1] < -9.5) & ~hair
    whole, most = np.zeros(n, bool), BODIES[body_of(name)].get("slide", .012)       # how far an ear may go to meet the hair
    for side in (-1, 1):
        mine = (ear < .12) & (np.sign(g[:, 0] - skull.C[0]) == side)
        root = mine & (ear > .02) if (mine & (ear > .02)).sum() > 6 else mine
        near = hair & (np.sign(g[:, 0] - skull.C[0]) == side) & (ear < 2.6)
        across = move[near].mean(0)[0] * .6
        at = g[mine].mean(0)
        goal = axis(np.array([skull.C[1] + TURN - skull.ear[1]]), skull.C)[0]
        turn = np.radians(skull.ear[0] + EAR_BACK)
        rr = np.hypot(at[0] + across - goal[0], at[2] - goal[2])
        goal = goal + rr * np.array([np.sin(turn) * side, 0, -np.cos(turn)])
        slide = np.clip(goal - at, -most, most) * [0, 1, 1]
        print("ear moves in %.1f mm, slides %.1f up, %.1f back" % (-across * side * 1000, slide[1] * 1000, slide[2] * 1000))
        move[mine] = slide + [across, 0, 0]
        whole |= mine
    if J.bare(body_of(name)):
        face = (c[:, 2] > -3.6) & (c[:, 1] < 1.2) & (c[:, 1] > -11.2) & ~hair
    move[face & ~whole] = 0
    held = hair | face | whole
    if J.bare(body_of(name)):
        mine, to = J.base(body_of(name), on_body(name, g), c, held)
        k = Skull(body_of(name))
        move[mine] = k.C + (to - aside(name) - k.C) / k.scale - g[mine]
        held = held | mine
    i, j = np.concatenate([q[:, [k, (k + 1) % 4]] for k in range(4)]).T
    w = ((coo_matrix((np.ones(2 * len(i)), (np.r_[i, j], np.r_[j, i])), (n, n)).tocsr()) > 0).astype(float)
    lap = diags(np.ones(n)) - diags(1 / np.asarray(w.sum(1)).ravel()) @ w
    a = (lap.T @ lap).tocsr()
    free = np.nonzero(~held)[0]
    held = np.nonzero(held)[0]
    move[free] = spsolve(a[free][:, free].tocsc(), -(a[free][:, held] @ move[held]))
    return long_ears(name, coarse + move / (s * np.array([-1, 1, -1.])))


def long_ears(name, p):
    """A body whose ears are long like a leaf ("leaf" in BODY, or a person's own) has them drawn out where they stand."""
    how = {**BODIES[body_of(name)].get("leaf", {}), **H.trait(name, "leaf", {})}
    if not how:
        return p
    L, e = M.build(), np.zeros(20000)
    for side in "lr":
        i, d = S.target("ears/%s-ear-wing-incr" % side)
        e[i] = np.linalg.norm(d, axis=1)
    return leaf(L["canon"], L["quads"], p, e[L["use"]] > .012, **how)


def seat(name, p, c, s):
    """Gives the head the skull and ears' place its body's hair is cut for. Returns the places and, for each,
    how many centimetres it is inside the hairline."""
    skull = skull_of(name)
    g = to_game(name, p, s)
    az, rho, r = flat(g, skull.C)
    d = skull.under(g)
    ear = ears(c)
    # Whole under the hair, fading out over the brow, the temples and the nape.
    w = F.step(d, -2.6, .2)
    o, way = ray(az, rho, skull.C)
    want = skull.radius(az, rho) - .0004
    move = way * ((want - r) * w)[:, None]
    # An ear is one piece: it goes with the skin round it, and slides to where the hair leaves room for it.
    stays = 1 - F.step(ear, .0, 1.1)
    if "neck" in BODIES[body_of(name)]:                 # placed already (eased); only the last of the way for the skull
        back = p + move * (F.step(d, -.2, .8) * F.step(ear, 1.6, 3.2))[:, None] / (s * np.array([-1, 1, -1.]))
        return back, skull.under(to_game(name, back, s))
    for side in (-1, 1):
        mine = np.sign(g[:, 0] - skull.C[0]) == side
        ring = mine & (ear > .25) & (ear < 1.0)
        lobe = mine & (ear < .05)
        whole = move[ring].mean(0)
        at = g[lobe].mean(0) + whole
        goal = axis(np.array([skull.C[1] + TURN - skull.ear[1]]), skull.C)[0]
        rr = np.hypot(at[0] - goal[0], at[2] - goal[2])
        turn = np.radians(skull.ear[0] + EAR_BACK)
        goal = goal + rr * np.array([np.sin(turn) * side, 0, -np.cos(turn)])
        slide = np.clip(goal - at, -.012, .012) * [0, 1, 1]
        print("ear moves in %.1f mm, slides %.1f up, %.1f back" % (-whole[0] * side * 1000, slide[1] * 1000, slide[2] * 1000))
        move[mine] = (move * (1 - stays[:, None]) + (whole + slide) * stays[:, None])[mine]
    g2 = g + move
    back = (g2 - np.array(BODIES[body_of(name)]["eyes"])) / (s * np.array([-1, 1, -1.]))
    return back, skull.under(g2)


EAR_BACK = 6        # the middle of an ear lies this many degrees behind its root


def shut(p, c, more=.03):
    """Brings the lips together. MakeHuman leaves them a little apart."""
    line, up, low = H.lip_edges(c[:, 0])
    lip = (np.abs(c[:, 0]) < 2.45) & (c[:, 2] > .4) & (c[:, 1] < up + .4) & (c[:, 1] > low - .4)
    above = c[:, 1] > -7.215 + .0 * line
    bins = np.linspace(p[lip, 0].min(), p[lip, 0].max(), 41)
    mid, top, bot = (bins[1:] + bins[:-1]) / 2, np.full(40, np.nan), np.full(40, np.nan)
    SEEN = .55
    for i in range(40):
        m = lip & (p[:, 0] >= bins[i]) & (p[:, 0] < bins[i + 1])
        if (m & above).any() and (m & ~above).any():
            # Only what can be seen from in front: the lips also turn inward behind this.
            u, l = p[m & above], p[m & ~above]
            top[i], bot[i] = u[u[:, 2] > u[:, 2].max() - SEEN, 1].min(), l[l[:, 2] > l[:, 2].max() - SEEN, 1].max()
    ok = np.isfinite(top)
    from scipy.ndimage import gaussian_filter1d
    top, bot = (gaussian_filter1d(np.interp(mid, mid[ok], v[ok]), 1.2) for v in (top, bot))
    gap, meet = np.interp(p[:, 0], mid, top - bot), np.interp(p[:, 0], mid, (top + bot) / 2)
    print("lips were %.3f cm apart" % (top - bot)[5:-5].mean())
    w = np.exp(-((p[:, 1] - meet) / .55) ** 2) * (np.abs(c[:, 0]) < 3) * (c[:, 2] > .2) * F.step(np.abs(rim((0, -7.2, 2.4), 3.2)[:, 0]).max() - np.abs(c[:, 0]), .02, .40)
    out = p.copy()
    out[:, 1] += np.where(above, -1, 1) * w * np.maximum(gap / 2 + more, 0)
    return out


def rim(at, reach):
    """The open edge of the mesh round one place, in order."""
    L = M.build()
    q, c = L["quads"], L["canon"]
    e = np.sort(np.concatenate([q[:, [i, (i + 1) % 4]] for i in range(4)]), 1)
    e, n = np.unique(e, axis=0, return_counts=True)
    e = e[n == 1]
    e = e[np.linalg.norm(c[e[:, 0]] - at, axis=1) < reach]
    near = {}
    for a, b in e:
        near.setdefault(a, []).append(b), near.setdefault(b, []).append(a)
    ring, last = [e[0, 0]], None
    while len(ring) < len(near):
        go = [x for x in near[ring[-1]] if x != last]
        last = ring[-1]
        ring.append(go[0])
    return c[ring]


def rims():
    """Where the skin turns in to each eyeball on the average man, his left eye first."""
    return [rim((2.93 * side, 0, .5), 2.2) for side in (1, -1)]


def form(name):
    L = M.build()
    cf, q, uv = F.fine(L["canon"], "canon")
    nf = F.normals(cf, q)
    dots = F.Dots(q, uv)
    c = dots.of(cf)
    surface = Surface(cf, nf)
    say("surface")
    lines = H.folds(name, surface)
    coarse, eyes = bones(name)
    p, _, _ = F.fine(coarse)
    p = shut(p, cf, H.MEN[name].get("shut", .03))
    size = scale_of(name, p, cf)
    if "neck" in BODIES[body_of(name)]:
        p = shut(F.fine(eased(name, coarse, size))[0], cf, H.MEN[name].get("shut", .03))
    p, into = seat(name, p, cf, size)
    into_v = into
    p = collared(name, p, cf, size)
    h, _ = H.sculpt(name, lines, cf)
    h = h * (1 - .85 * F.step(into, -.8, .6))        # hair lies on a smooth skull
    if J.bare(body_of(name)):
        h = h * F.step(J.around(body_of(name), on_body(name, to_game(name, p, size)))[2], .001, .02)
    p = p + F.normals(p, q) * h[:, None]
    say("sculpted")
    _, d = H.sculpt(name, lines, c)
    skin = K.paint(name, c, d)
    skin = K.lids(name, skin, c, rims())
    skin = K.inside(skin, c, rim((0, -7.2, 2.4), 3.2))
    into = dots.of(into)
    skin = K.scalp(name, skin, c, into)
    r = np.random.default_rng(7)
    hairs = K.Hairs(dots, c)
    bristles = K.Hairs(dots, c)             # kept out of the picture, so that a chin can be clean or bearded
    K.stubble(name, surface, bristles, c, r)
    K.brows(name, surface, hairs, r)
    K.lashes(name, surface, hairs, rims(), r)
    if "crown" in BODIES[body_of(name)]:
        K.fringe(name, hairs, c, skull_of(name).edge(to_game(name, dots.of(p), size), BODIES[body_of(name)]["crown"]))
    say("hairs")
    relief = H.grain(name, c, d) + 0
    pic = dots.picture(skin.astype(np.float32))
    a = hairs.a[..., None]
    # Hair is composited over the skin; its colour buffer is already premultiplied along the strokes.
    pic = pic * (1 - a) + hairs.rgb
    height = dots.picture(relief.astype(np.float32)) + hairs.h
    # What the light may do: lips and lids are moist, brows are matt.
    on, s, _ = H.lips(c)
    gloss = np.full(len(c), .43)
    gloss += -.16 * on - .10 * H.ellipse(c, (0, -3.8, 3.4), (1.6, 1.6, 2), False) - .06 * H.ellipse(c, (0, 4.0), (3, 2), False) * H.front(c) + .10 * F.step(-6 - c[:, 1], 0, 3)
    gloss = dots.picture(gloss.astype(np.float32)) + .2 * hairs.a
    out = M.CACHE / name
    out.mkdir(exist_ok=True)
    np.savez(out / "form.npz", p=p, q=q, uv=uv, eye=np.array([[*e[0], e[1]] for e in eyes]), scale=size, into=into_v)
    cv2.imwrite(str(out / "skin.png"), (np.clip(pic, 0, 1)[..., ::-1] * 65535).astype(np.uint16))
    cv2.imwrite(str(out / "height.png"), (np.clip(height / .1 + .5, 0, 1) * 65535).astype(np.uint16))
    # What the barber may change (painted_guise.gdshader): red hair, green skin; the eyes are added later.
    inner = K.inside(np.zeros((len(c), 3)), c, rim((0, -7.2, 2.4), 3.2)).max(1) > .05
    hair = np.clip(hairs.a * 1.15, 0, 1)
    flesh = dots.picture((1 - inner).astype(np.float32)) * (1 - hair)
    cv2.imwrite(str(out / "parts.png"), (np.dstack([np.zeros_like(hair), flesh, hair]) * 255 + .5).astype(np.uint8))
    grown = 1 - (1 - np.clip(bristles.a, 0, 1)) * (1 - dots.picture(K.shadow_of_beard(name, c).astype(np.float32)))
    cv2.imwrite(str(out / "stubble.png"), (np.clip(grown, 0, 1) * 255 + .5).astype(np.uint8))
    cv2.imwrite(str(out / "gloss.png"), (np.clip(gloss, 0, 1) * 65535).astype(np.uint16))
    say("form done")


# ---- eyes --------------------------------------------------------------------------------------------------------
IRIS = {"human_m_1": ((.20, .105, .055), (.36, .20, .10)), "human_m_2": ((.155, .085, .05), (.30, .175, .10)), "human_m_3": ((.17, .225, .25), (.40, .47, .47))}
WHITE = {"human_m_1": (.66, .59, .52), "human_m_2": (.70, .65, .58), "human_m_3": (.71, .65, .59)}
IRIS_R = .64


def told(table, key):
    """Adds what the people say of themselves (people/) to a table of the three men's."""
    table.update({who: m[key] for who, m in H.MEN.items() if key in m})


told(IRIS, "iris"), told(WHITE, "white")


def eye_picture(name, n=512, half=1.45):
    """One eye seen from in front, `half` centimetres to each edge."""
    y, x = np.mgrid[0:n, 0:n]
    x, y = (x + .5) / n * 2 * half - half, half - (y + .5) / n * 2 * half
    r, a = np.hypot(x, y), np.arctan2(y, x)
    g = np.random.default_rng(4)
    old = H.MEN[name].get("age", 0)
    white = np.array(WHITE[name])[None, None] * np.ones((n, n, 1))
    # Whites are never white: yellow and pink toward the corners, with threads of blood.
    red = F.step(np.abs(x), .75, 1.35)[..., None]
    white = white * (1 - red * np.array([.06, .24, .26]))
    q = np.stack([x, y, x * 0], -1).reshape(-1, 3)
    vein = np.abs(F.noise(q * [1, 2.2, 1], .34, 9, 3)).reshape(n, n)
    white *= 1 - (.30 * F.bump(vein, .05) * F.step(np.abs(x), .65, 1.2))[..., None] * np.array([.1, 1, 1])
    dark, light = (np.array(v) for v in IRIS[name])
    t = r / IRIS_R
    ray = F.noise(np.stack([np.cos(a) * 3, np.sin(a) * 3, t * .35], -1).reshape(-1, 3), .32, 12, 3).reshape(n, n)
    # Light gathers in the lower half of an iris, opposite the window it reflects.
    pool = np.clip(.5 - .55 * y / IRIS_R + .25 * x / IRIS_R, 0, 1)
    m = np.clip(.25 + .65 * pool + .38 * ray, 0, 1)[..., None]
    iris = dark + (light - dark) * m
    iris = iris * (1 - .72 * F.step(t, .74, 1.0))[..., None]
    iris = iris * (1 - .35 * F.bump(t - .42, .1))[..., None]
    if old > .8:    # the pale ring of age
        iris = iris + (np.array([.62, .68, .68]) - iris) * (.45 * F.bump(t - .93, .09))[..., None]
    pupil = 1 - F.step(t, .36, .43)
    iris = iris * (1 - pupil)[..., None] + .012 * pupil[..., None]
    w = 1 - F.step(t, .955, 1.05)
    return white * (1 - w[..., None]) + iris * w[..., None]


def ball(centre, radius, rings=5, spokes=14, half=1.45):
    """The front of an eyeball as a small dome, with its picture places (0..1 across the eye picture)."""
    v, t, f = [(0, 0, 1.)], [(.5, .5)], []
    for i in range(1, rings + 1):
        ang = math.radians(66) * (i / rings)
        for j in range(spokes):
            b = 2 * math.pi * j / spokes
            v.append((math.sin(ang) * math.cos(b), math.sin(ang) * math.sin(b), math.cos(ang)))
            t.append((.5 + v[-1][0] * radius / 2 / half, .5 + v[-1][1] * radius / 2 / half))
    for j in range(spokes):
        f.append((0, 1 + j, 1 + (j + 1) % spokes))
        for i in range(rings - 1):
            a, b = 1 + i * spokes + j, 1 + i * spokes + (j + 1) % spokes
            f += [(a, a + spokes, b + spokes), (a, b + spokes, b)]
    return np.array(v) * radius + centre, np.array(t), np.array(f)


# ---- a small studio ----------------------------------------------------------------------------------------------
def studio(samples=24):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    n = w.node_tree.nodes["Background"]
    n.inputs[0].default_value = (.74, .67, .60, 1)
    n.inputs[1].default_value = .30

    def lamp(at, size, power, colour):
        l = bpy.data.lights.new("l", "AREA")
        l.size, l.energy, l.color = size, power, colour
        o = bpy.data.objects.new("l", l)
        o.location = at
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = (Vector((0, -.03, 0)) - Vector(at)).to_track_quat("-Z", "Y")
        s.collection.objects.link(o)
    lamp((-.85, .95, .85), .36, 27, (1, .87, .72))
    lamp((1.1, .2, .7), .9, 3.0, (1, .90, .80))
    lamp((.2, .6, -1.2), .8, 5, (1, .90, .80))
    return s


def solid(name, v, f, uv=None):
    m = bpy.data.meshes.new(name)
    m.from_pydata((v * .01).tolist(), [], f.tolist())
    if uv is not None:
        m.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    return o


def picture(path, data=False):
    i = bpy.data.images.load(str(path))
    i.colorspace_settings.name = "Non-Color" if data else "sRGB"
    return i


def fine_head(name):
    """The painted fine head with living skin, and his eyes, in the studio."""
    z = np.load(M.CACHE / name / "form.npz")
    o = solid("head", z["p"], z["q"], z["uv"])
    m = bpy.data.materials.new("skin")
    m.use_nodes = True
    t, l = m.node_tree.nodes, m.node_tree.links
    b = t["Principled BSDF"]

    def tex(file, data):
        n = t.new("ShaderNodeTexImage")
        n.image = picture(M.CACHE / name / file, data)
        return n
    l.new(tex("skin.png", False).outputs[0], b.inputs["Base Color"])
    l.new(tex("gloss.png", True).outputs[0], b.inputs["Roughness"])
    bump = t.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .001
    bump.inputs["Strength"].default_value = .8
    l.new(tex("height.png", True).outputs[0], bump.inputs["Height"])
    l.new(bump.outputs[0], b.inputs["Normal"])
    b.inputs["Subsurface Weight"].default_value = 1
    b.inputs["Subsurface Radius"].default_value = (1, .32, .16)
    b.inputs["Subsurface Scale"].default_value = .0035 if not H.trait(name, "dusk", name == "human_m_1") else .0028
    b.inputs["Specular IOR Level"].default_value = .5
    o.data.materials.append(m)
    pic = eye_picture(name)
    cv2.imwrite(str(M.CACHE / name / "eye.png"), (np.clip(pic, 0, 1)[..., ::-1] * 255).astype(np.uint8))
    em = bpy.data.materials.new("eye")
    em.use_nodes = True
    n = em.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = picture(M.CACHE / name / "eye.png")
    e = em.node_tree.nodes["Principled BSDF"]
    em.node_tree.links.new(n.outputs[0], e.inputs["Base Color"])
    e.inputs["Roughness"].default_value = .06
    balls = []
    for at in z["eye"]:
        v, uv, f = ball(at[:3], at[3], 16, 40)
        x = solid("ball", v, f, uv[f])
        x.data.materials.append(em)
        balls.append(x)
    return o, balls


def shoot(path, turn, pitch=0, size=640, at=(0, -1.5, -4), wide=.30):
    s = bpy.context.scene
    if not s.camera:
        o = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
        s.collection.objects.link(o)
        s.camera = o
    s.camera.data.lens = 36 / wide * 1.5
    t, p = math.radians(turn), math.radians(pitch)
    d = Vector((math.sin(t) * math.cos(p), math.sin(p), math.cos(t) * math.cos(p)))
    s.camera.location = Vector(at) * .01 + d * 1.5
    s.camera.rotation_mode = "QUATERNION"
    x = Vector((0, 1, 0)).cross(d).normalized()
    s.camera.rotation_quaternion = Matrix((x, d.cross(x), d)).transposed().to_quaternion()
    s.render.resolution_x = s.render.resolution_y = size
    s.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def look(name, size=520, turns=((0, 0), (-38, 0)), samples=10):
    studio(samples)
    fine_head(name)
    out = []
    for i, (a, b) in enumerate(turns):
        f = M.CACHE / name / ("look%d.png" % i)
        shoot(f, a, b, size)
        out.append(cv2.imread(str(f)))
    cv2.imwrite(str(M.CACHE / name / "look.png"), np.concatenate(out, 1))
    say("looked")


# ---- light into the picture --------------------------------------------------------------------------------------
PAGE = 1024
EYES_AT = ((.744, .074), (.256, .074))      # his left eye, his right; middle of each patch, v upward
EYE_HALF = .068
MOUTH_AT = (.5, .02)                         # a dark dab for the inside of the mouth


def bake(name, samples=int(os.environ.get("FACES_SAMPLES", 40))):
    s = studio(samples)
    s.cycles.use_denoising = False
    head, balls = fine_head(name)
    s.render.bake.margin = 0
    s.render.bake.use_clear = False
    img = bpy.data.images.new("lit", PAGE, PAGE, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    for ob in [head] + balls:
        for m in ob.data.materials:
            t = m.node_tree.nodes.get("lit") or m.node_tree.nodes.new("ShaderNodeTexImage")
            t.name, t.image = "lit", img
            m.node_tree.nodes.active = t
    for i, ob in enumerate(balls):
        ob.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0
        uv = np.zeros(len(ob.data.loops) * 2, np.float32)
        ob.data.uv_layers[0].data.foreach_get("uv", uv)
        uv = (uv.reshape(-1, 2) - .5) * 2 * EYE_HALF + EYES_AT[i]
        l = ob.data.uv_layers.new(name="page")
        l.data.foreach_set("uv", uv.astype(np.float32).ravel())
        ob.data.uv_layers.active = l
        ob.data.uv_layers["UVMap"].active_render = True
    for ob in [head] + balls:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="COMBINED", margin=0, use_clear=False)
    out = np.zeros(PAGE * PAGE * 4, np.float32)
    img.pixels.foreach_get(out)
    np.save(M.CACHE / name / "lit.npy", out.reshape(PAGE, PAGE, 4)[::-1])
    say("lit")


def to_light(c):
    return np.where(c <= .04045, c / 12.92, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4)


def to_picture(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def brushed(c, radius=3, sharp=9):
    """Kuwahara's filter in eight soft wedges: each dot takes the calmest neighbouring dab of colour."""
    n = radius * 2 + 1
    y, x = np.mgrid[-radius:radius + 1, -radius:radius + 1].astype(np.float32)
    r = np.hypot(x, y)
    disc = np.exp(-(r / (radius * .62)) ** 2 / 1.2) * (r <= radius + .3)
    top, low = 0, 0
    for k in range(8):
        ang = np.arctan2(y, x) - k * np.pi / 4
        w = np.exp(-(np.abs((ang + np.pi) % (2 * np.pi) - np.pi) / .52) ** 2) + (r < .5)
        w = (disc * w).astype(np.float32)
        w /= w.sum()
        m = cv2.filter2D(c, -1, w, borderType=cv2.BORDER_REPLICATE)
        v = np.maximum(cv2.filter2D(c * c, -1, w, borderType=cv2.BORDER_REPLICATE) - m * m, 0).sum(2)
        q = 1 / (1 + (np.sqrt(v) * 255 / 4) ** (sharp / 2))
        top, low = top + m * q[..., None], low + q[..., None]
    return top / low


def on_eyes():
    y, x = np.mgrid[0:PAGE, 0:PAGE]
    u, v = (x + .5) / PAGE, 1 - (y + .5) / PAGE
    return np.any([(np.abs(u - a) < EYE_HALF + .002) & (np.abs(v - b) < EYE_HALF + .002) for a, b in EYES_AT], 0)


def painted(pic, grain=.14):
    """Broad strokes first, finer ones over them, and only a little of the skin's own grain left on top."""
    broad = brushed(pic, 6, 10)
    fine = brushed(pic, 3, 9)
    # Finer work where there is something to draw: eyes, brows, lips, folds.
    g = cv2.cvtColor(np.clip(pic, 0, 1).astype(np.float32), cv2.COLOR_RGB2GRAY)
    busy = cv2.GaussianBlur(np.abs(cv2.GaussianBlur(g, (0, 0), 1.2) - cv2.GaussianBlur(g, (0, 0), 5)), (0, 0), 4)
    w = F.step(busy, .008, .030)[..., None]
    out = broad * (1 - w) + fine * w
    return out * (1 - grain - .10 * w) + pic * (grain + .10 * w)


def spread(pic, hit):
    from scipy.ndimage import distance_transform_edt
    i = distance_transform_edt(~hit, return_distances=False, return_indices=True)
    return pic[i[0], i[1]]


# How bright each man's cheek and brow should be in the picture, and how hard the painted light falls.
FACE = {"human_m_1": .40, "human_m_2": .53, "human_m_3": .56}


def eye_page(name, ex, ey):
    """The unlit eye at places given in centimetres from its middle."""
    pic = cv2.imread(str(M.CACHE / name / "eye.png"))[..., ::-1].astype(np.float32) / 255
    n = pic.shape[0]
    a = ((ex / 1.45 + 1) / 2 * n - .5).astype(np.float32)
    b = ((1 - ey / 1.45) / 2 * n - .5).astype(np.float32)
    return to_light(cv2.remap(pic, a, b, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE))


# The painted people keep their colour in the shadows. Red and yellow (Lab a, b) each man should have in the dark,
# middle and light parts of his face; the painted man's own are (15, 21), (18, 25), (18, 24).
WARM = {"human_m_1": ((14, 18), (18, 24), (18, 25)), "human_m_2": ((16, 22), (19, 28), (18, 29)), "human_m_3": ((19, 21), (20, 26), (17, 26))}


told(FACE, "bright"), told(WARM, "warm")


def grade(name, pic, face, hit):
    """Bring the colour to the painted people's warmth and give the forms their bite."""
    lab = cv2.cvtColor(np.clip(spread(pic, hit), 0, 1), cv2.COLOR_RGB2LAB)
    L = lab[..., 0]
    v = L[face]
    cuts = np.percentile(v, [0, 25, 38, 62, 80, 99])
    at, move = [], []
    for (a, b), want in zip(((0, 1), (2, 3), (4, 5)), WARM[name]):
        m = face & (L >= cuts[a]) & (L <= cuts[b])
        at.append(np.median(L[m])), move.append(np.array(want) - np.median(lab[m][:, 1:], 0))
    print("colour moves", np.round(move, 1).tolist())
    for i in (0, 1):
        lab[..., i + 1] += np.interp(L, at, [m[i] for m in move]) * F.step(L, 3, 14)
    # Clarity: broad forms first, then the fine edges.
    for wide, much in ((24, .50), (7, .30)):
        lab[..., 0] += much * np.clip(L - cv2.GaussianBlur(L, (0, 0), wide), -8, 14)
    return np.clip(cv2.cvtColor(lab.astype(np.float32), cv2.COLOR_LAB2RGB), 0, 1)


def through_ears(light):
    """A long ear is thin all over. Light that gets through it comes out blue on one side and white at the rim, with specks
    it never reached: there only how bright it is counts, and its colour is that of the ear's thicker parts."""
    y, x = np.mgrid[0:PAGE, 0:PAGE] / PAGE
    for left, low, right, high in M.EARS:
        m = (x > left - .006) & (x < right + .006) & (y > 1 - high - .006) & (y < 1 - low + .006)
        box = np.ix_(np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0])
        q = light[box].copy()
        much = q @ np.float32([.3, .59, .11])
        mid = np.median(much)
        lost = cv2.dilate((much < .22 * mid).astype(np.uint8), np.ones((5, 5), np.uint8))
        much = cv2.inpaint(np.clip(much / mid * 90, 0, 255).astype(np.uint8), lost, 5, cv2.INPAINT_TELEA).astype(np.float32) * mid / 90
        much = mid * np.where(much > mid, 1 + .55 * np.tanh((much / mid - 1) / .8), much / mid)
        hue = np.median(q / np.maximum(q @ np.float32([.3, .59, .11]), 1e-4)[..., None], (0, 1))
        light[box] = .85 * much[..., None] * hue + .15 * np.minimum(q, much[..., None] * 1.3 * hue)
    return light


def shine(name, pic, d, c):
    """Light on moist skin, painted in on the lamp's side as a painter sets it: along the nose and at its tip, on the
    cheekbones, the lower lip and the chin. The shader itself stays matt, so that nothing glitters at play size."""
    much = H.trait(name, "shine", 0)
    if not much:
        return pic
    z = np.load(M.CACHE / name / "form.npz")
    n = d.of(F.normals(z["p"], z["q"]))
    way = np.array([-.34, .30, 1.])
    e = lambda at, r, both=True: H.ellipse(c, at, r, both)
    on, s, _ = H.lips(c)
    where = .8 * e((0, -1.6, 2.6), (.75, 1.9, 2.2), False) + .75 * e((3.7, -2.5), (1.9, .75)) \
        + 1.1 * on * F.bump(s + .5, .32) * F.bump(c[:, 0] + .2, 1.2) + .85 * e((-.2, -9.5), (1.3, .8), False) \
        + .35 * e((-.8, 4.2), (3.0, 1.8), False) + .3 * e((3.2, 2.3), (1.6, .45))
    w = np.clip(n @ (way / np.linalg.norm(way)), 0, 1) ** 11 * np.clip(where, 0, 1.2)
    w = w + 1.1 * e((-.32, -3.25, 3.7), (.55, .34, 1.4), False)
    w = cv2.GaussianBlur(d.picture(w.astype(np.float32)), (0, 0), 1.5)[..., None] * much
    return pic + (np.array([1, .86, .72], np.float32) - pic) * np.clip(w * .55, 0, .6)


def at_corners(c):
    """How much of corners() each place gets, and how far it is from the parting of the lips."""
    ring = rim((0, -7.2, 2.4), 3.2)
    far = cKDTree(np.concatenate([ring + (np.roll(ring, -1, 0) - ring) * t for t in np.linspace(0, 1, 8, False)])).query(c, workers=-1)[0]
    return F.step(np.abs(c[:, 0]), 1.75, 2.35) * F.step(-far, -.55, -.30), far


def corners(pic, d, c):
    """The inner edge of the lips is painted dark and no light reaches it. The small model stands a little open at the corners
    of the mouth and shows it there as a black speck: there it is no darker than a shadow on the skin beside it."""
    share, far = at_corners(c)
    x, v = np.abs(c[:, 0]), d.take(pic)
    out = v.copy()
    for side in (1, -1):
        mine = c[:, 0] * side > 0
        skin = np.median(v[mine & (far > .30) & (far < .60) & (x > 2.35) & (c[:, 2] > -1)], 0)
        out += (np.maximum(v, skin * [.60, .50, .47]) - v) * (share * mine)[:, None]
    pic = pic.copy()
    pic[d.hit] = out
    return pic


def as_skin(green, red, pic, d, c):
    """The inner edge of the lips takes a new skin colour too. Left out, it kept the old one: in a dark skin a pale line
    between the lips, and a pale dot where corners() lightens it. But what is nearly black there stays so, or a pale skin
    would wash out the line of the mouth. green and red: of the look picture, 0 to 1. pic: the finished colours."""
    share, far = at_corners(c)
    light = d.take(pic) @ [.299, .587, .114]
    skin = np.median(light[(far > .6) & (far < 1.4) & (c[:, 2] > 0)])
    more = np.clip(F.step(-far, -.55, -.30) * 6, 0, 1) * np.maximum(F.step(light / skin, .14, .38), np.clip(share * 6, 0, 1))
    more = d.picture(more.astype(np.float32), False)
    return np.maximum(green, more * (1 - red))


def finish(name):
    """The game's colour picture: calm the grain, set the brightness, brush it, and light the eyes."""
    z = M.build()
    d = F.Dots(*F.fine(z["canon"], "canon")[1:], PAGE)
    c = d.of(F.fine(z["canon"], "canon")[0])
    skin = cv2.imread(str(M.CACHE / name / "skin.png"), -1)[..., ::-1].astype(np.float32) / 65535
    skin = to_light(cv2.resize(skin, (PAGE, PAGE), interpolation=cv2.INTER_AREA)).astype(np.float32)
    lit = np.load(M.CACHE / name / "lit.npy")[..., :3].astype(np.float32)
    light = np.minimum(lit / np.maximum(skin, .004), 6)
    light = spread(light, d.hit)
    if "leaf" in BODIES[body_of(name)]:
        light = through_ears(light)
    # Light through thin skin is red, but not a lamp.
    g = light[..., 1:2]
    light[..., 0:1] = np.minimum(light[..., 0:1], g * 1.45 + .06)
    light = np.minimum(light, 2.6 * np.median(light[d.hit], 0))
    for _ in range(3):
        light = cv2.bilateralFilter(light, 9, .20, 2.8)
    light = .7 * light + .3 * cv2.GaussianBlur(light, (0, 0), 2)
    where = d.picture((((np.abs(c[:, 0]) < 4) & (c[:, 1] > -5) & (c[:, 1] < 6) & (c[:, 2] > 0))[:, None]).astype(np.float32), False)[..., 0] > .5
    pic = skin * light
    now = np.median(to_picture(pic[where]) @ [.299, .587, .114])
    gain = to_light(np.float32(FACE[name])) / to_light(np.float32(now))
    print("%s: face %.3f, gain %.2f" % (name, now, gain))
    pic = to_picture(pic * gain).astype(np.float32)
    pic = grade(name, pic, where, d.hit)
    pic = shine(name, pic, d, c).astype(np.float32)
    pic = painted(pic, .14 if "neck" not in BODIES[body_of(name)] else .24)
    pic = corners(pic, d, c)
    # The eyes: their own light, then the glints that make them alive.
    y, x = np.mgrid[0:PAGE, 0:PAGE]
    u, v = (x + .5) / PAGE, 1 - (y + .5) / PAGE
    for i, (a, b) in enumerate(EYES_AT):
        ex, ey = (u - a) / EYE_HALF * 1.45, (v - b) / EYE_HALF * 1.45
        m = (np.abs(ex) < 1.5) & (np.abs(ey) < 1.5)
        e = to_picture(lit * gain * 1.0)
        bare = to_picture(eye_page(name, ex, ey) * gain)
        e = np.maximum(e, bare * .30)
        e = cv2.bilateralFilter(e.astype(np.float32), 5, .08, 1.2)
        e = e * (1 - .55 * F.step(ey, GLINT[name] - .12, GLINT[name] + .22))[..., None]        # the lid's shadow
        q = np.exp(-(((ex + .20) / .085) ** 2 + ((ey - GLINT[name]) / .075) ** 2) ** 2)
        q2 = .22 * np.exp(-(((ex - .24) / .12) ** 2 + ((ey + .27) / .07) ** 2))
        wet = .16 * np.exp(-((ey + .46 + .05 * ex * ex) / .045) ** 2) * (np.abs(ex) < .8)
        for w, col in ((q * .93, (1, .97, .91)), (q2, (.8, .78, .74)), (wet, (.9, .8, .75))):
            e = e + (np.array(col) - e) * w[..., None]
        pic[m] = e[m]
    pic = np.where((d.hit | on_eyes())[..., None], pic, spread(pic, d.hit))
    dab = (np.abs(u - MOUTH_AT[0]) < .012) & (np.abs(v - MOUTH_AT[1]) < .012)
    pic[dab] = np.array([.33, .15, .12]) * (.8 if H.trait(name, "dusk", name == "human_m_1") else 1)
    fold = BODIES[body_of(name)].get("fold")
    if fold:
        where_, wool = Fold.cloth(body_of(name), fold, PAGE)
        pic[where_] = wool
    cv2.imwrite(str(M.CACHE / name / "color.png"), (np.clip(pic, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
    parts = cv2.resize(cv2.imread(str(M.CACHE / name / "parts.png")), (PAGE, PAGE), interpolation=cv2.INTER_AREA)[..., ::-1].astype(np.float32) / 255
    on = on_eyes()
    parts[..., 1] = as_skin(parts[..., 1], parts[..., 0], pic, d, c)
    parts[on] = 0
    if fold:
        parts[where_] = 0
    iris = np.zeros((PAGE, PAGE), np.float32)
    for a, b in EYES_AT:
        rr = np.hypot(u - a, v - b) / EYE_HALF * 1.45
        iris = np.maximum(iris, F.step(IRIS_R * 1.04 - rr, 0, .06) * F.step(rr, IRIS_R * .36, IRIS_R * .46))
    glint = F.step(pic.max(2), .62, .80)
    parts[..., 2] = np.where(on, iris * (1 - glint), 0)
    look = parts[..., ::-1]
    if name in K.STUBBLE:
        grown = cv2.resize(cv2.imread(str(M.CACHE / name / "stubble.png"), 0), (PAGE, PAGE), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        look = np.dstack([look, np.where(on, 0, grown)])
    cv2.imwrite(str(M.CACHE / name / "parts_small.png"), (look * 255 + .5).astype(np.uint8))
    face = where & (parts[..., 1] > .9)
    if J.bare(body_of(name)):
        full = np.load(M.CACHE / name / "form.npz")
        g = on_body(name, to_game(name, d.of(full["p"]), float(full["scale"])))
        own = H.trait(name, "own", {}).get("hands") or [float(x) for x in np.median(pic[face], 0)]
        mixed, _ = J.colour(body_of(name), g, c, d.take(pic), own)
        done = np.zeros_like(pic)
        done[d.hit] = mixed
        pic = np.where((d.hit & ~on)[..., None], done, pic)
        pic = np.where((d.hit | on | dab)[..., None], pic, spread(pic, d.hit)).astype(np.float32)
        cv2.imwrite(str(M.CACHE / name / "color.png"), (np.clip(pic, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
    tone = lambda m: [round(float(x), 4) for x in np.median(pic[m], 0)]
    brow = parts[..., 0] > .8
    was = {"hair": tone(brow), "skin": tone(face), "eyes": tone((parts[..., 2] > .8) & (pic.max(2) > .08))}
    (M.CACHE / name / "was.json").write_text(json.dumps(was))
    print(name, "as painted", was)
    say("finished")


GLINT = {"human_m_1": -.06, "human_m_2": -.04, "human_m_3": -.14}
told(GLINT, "glint")


# ---- the game's model ---------------------------------------------------------------------------------------------
ROOT = Path(__file__).resolve().parents[2]
OUT = Path(os.environ.get("FACES_OUT", ROOT / "game/art/painted/faces"))
BUDGET = 4150                       # skin triangles, before the eyes


def small(name):
    """The fine head brought down to the budget: places, triangles, picture corners."""
    L = M.build()
    z = np.load(M.CACHE / name / "form.npz")
    n = len(L["canon"])
    p, c, q = z["p"][:n], L["canon"], L["quads"]        # subdivision keeps the first vertices first
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("low")
    me.from_pydata(p.tolist(), [], q.tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", L["uv"].astype(np.float32).ravel())
    ob = bpy.data.objects.new("low", me)
    bpy.context.scene.collection.objects.link(ob)
    x, y, zz = c.T
    a = np.abs(x)
    # What must stay sharp: lids, lips, nose, and the edges of the picture's patches.
    keep = .30 * np.exp(-((a - 3.1) ** 2 / 3 + (y ** 2) / 1.6)) * (zz > -1)
    keep += .22 * np.exp(-(x ** 2 / 7 + (y + 7.2) ** 2 / 2)) * (zz > 0) + .18 * np.exp(-(x ** 2 / 4 + (y + 4) ** 2 / 3)) * (zz > 0)
    keep += .06 * (zz > -2) + .02
    ear = np.zeros(20000)
    for side in "lr":
        i, d = S.target("ears/%s-ear-wing-incr" % side)
        ear[i] = np.linalg.norm(d, axis=1)
    keep = np.where(ear[L["use"]] > .012, .035, keep)
    if J.bare(body_of(name)):
        up = J.around(body_of(name), on_body(name, to_game(name, p, float(z["scale"]))))[2]
        keep = np.where((y > 6.5) & (keep < 1), .07, keep)        # their crowns are bare, and seen against the sky
        keep = np.where((up > -.008) & (up < .025), np.maximum(keep, .30), np.where(up < -.03, .005, keep))
    uv = L["uv"].reshape(-1, 2).round(5)
    corner = np.unique(np.c_[q.ravel(), uv], axis=0)
    ids, count = np.unique(corner[:, 0].astype(int), return_counts=True)
    keep[ids[count > 1]] = 1
    e = np.sort(np.concatenate([q[:, [i, (i + 1) % 4]] for i in range(4)]), 1)
    e, count = np.unique(e, axis=0, return_counts=True)
    keep[np.unique(e[count == 1])] = np.maximum(keep[np.unique(e[count == 1])], .5)
    g = ob.vertex_groups.new(name="free")
    for i, w in enumerate(np.clip(keep, 0, 1)):
        g.add([i], float(w), "REPLACE")
    t = ob.modifiers.new("t", "TRIANGULATE")
    t.quad_method = "SHORTEST_DIAGONAL"
    d = ob.modifiers.new("d", "DECIMATE")
    d.ratio = BUDGET / (2 * len(q))
    d.vertex_group, d.vertex_group_factor, d.invert_vertex_group = "free", 6, True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v = np.zeros(len(ev.vertices) * 3)
    ev.vertices.foreach_get("co", v)
    f = np.zeros(len(ev.loops), int)
    ev.loops.foreach_get("vertex_index", f)
    uv = np.zeros(len(ev.loops) * 2)
    ev.uv_layers[0].data.foreach_get("uv", uv)
    return v.reshape(-1, 3), f.reshape(-1, 3), uv.reshape(-1, 3, 2), z["eye"]


def tangents(v, f, uv, normal):
    """Blender's own tangents for each corner, given smooth normals at the vertices."""
    me = bpy.data.meshes.new("t")
    me.from_pydata(v.tolist(), [], f.tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.normals_split_custom_set_from_vertices(normal.tolist())
    me.calc_tangents()
    t, s, n = np.zeros(len(f) * 9), np.zeros(len(f) * 3), np.zeros(len(f) * 9)
    me.loops.foreach_get("tangent", t), me.loops.foreach_get("bitangent_sign", s), me.loops.foreach_get("normal", n)
    return np.c_[t.reshape(-1, 3), s].reshape(-1, 3, 4), n.reshape(-1, 3, 3)


def smooth_normals(v, f):
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    out = np.zeros_like(v)
    for i in range(3):
        for a in range(3):
            out[:, a] += np.bincount(f[:, i], n[:, a], len(v))
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


def covered(name, g):
    """How far below the upper edge of the cloth that lies close on it each place of the neck is, in metres. Loose cloth
    does not count: from above one looks down between it and the neck."""
    import face_cut as C
    body = body_of(name)
    body = BODIES[body].get("figure", body)
    uv, _, _, tris, _, p = C.pm.load(C.A / (body + ".glb"))
    gone = cv2.imread(str(C.A / "faces" / (body + "_cut.png")), 0)
    at = (uv[tris].mean(1) * gone.shape[0]).astype(int).clip(0, gone.shape[0] - 1)
    x, z, _ = BODIES[body]["neck"]
    s = p[tris[gone[at[:, 1], at[:, 0]] < 128]]
    s = s[np.hypot(s[..., 0] - x, s[..., 2] - z).min(1) < .16]
    s = np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 40), s).reshape(-1, 3)
    round_ = lambda q: (np.arctan2(q[:, 0] - x, z - q[:, 2]), np.hypot(q[:, 0] - x, q[:, 2] - z))
    (a, r), (b, far) = round_(g), round_(s)
    out = np.zeros(len(g))
    for i in range(len(g)):
        over = (np.abs(np.angle(np.exp(1j * (b - a[i])))) < .10) & (far > r[i] - .004) & (far < r[i] + .02)
        out[i] = max(s[over, 1].max() - g[i, 1], 0) if over.any() else 0
    return out


def drawn_in(name, P, skin):
    """In front the neck runs far down under the cloth, and comes through it when the arms swing. What is well covered lies
    a little further in."""
    x, z, _ = BODIES[body_of(name)]["neck"]
    d = P[:skin][:, [0, 2]] - [x, z]
    r = np.hypot(*d.T)
    front = 1 - F.step(np.abs(np.degrees(np.arctan2(d[:, 0], -d[:, 1]))), 60, 90)
    low = np.nonzero((front > 0) & (P[:skin, 1] < P[:skin, 1].min() + .07))[0]
    more = .020 * F.step(covered(name, P[low]), .008, .035) * front[low]
    P = P.copy()
    P[low[:, None], [0, 2]] -= (d[low] / r[low, None]) * np.minimum(more, r[low] * .4)[:, None]
    say("%d places of the neck drawn in, by up to %.0f mm" % ((more > .001).sum(), more.max() * 1000))
    return P


def hem(name, P, f, uv, nor, skin):
    """The neck carried on down inside the clothes. The borrowed anatomy ends in an edge with a notch at either side, and an
    open collar shows it. So a strip hangs from every piece of that edge, never nearer to the cloth than the neck may be.
    It is painted like the neck above it, turned over. Gives the new places, the ones above that each goes with, the new
    triangles, which corners of the skin they take after (three to a triangle, counted through), and where they are in the
    picture."""
    from scipy.ndimage import gaussian_filter, map_coordinates
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    e = np.concatenate([f[:skin][:, [i, (i + 1) % 3]] for i in range(3)])
    of = np.concatenate([np.arange(skin)[:, None] * 3 + [i, (i + 1) % 3] for i in range(3)])
    _, i, count = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
    once = count[i.ravel()] == 1
    e, of = e[once], of[once]
    k, piece = connected_components(coo_matrix((np.ones(len(e)), e.T), (len(P), len(P))), False)
    mine = piece[e[:, 0]] == piece[e[np.argmin(P[e[:, 0], 1]), 0]]
    e, of = e[mine], of[mine]
    flat = nor[:skin].reshape(-1, 3)
    x, z, _ = BODIES[body_of(name)]["neck"]
    sewn, sewn_of = [], []
    while True:                                          # the notches first, sewn up from the inside
        after = np.argsort(e[:, 0])[np.searchsorted(np.sort(e[:, 0]), e[:, 1])]
        u, v, w = P[e[:, 0]], P[e[:, 1]], P[e[after, 1]]
        face = np.cross(v - w, u - w)
        angle = np.degrees(np.arccos(np.clip(((u - v) * (w - v)).sum(1) / np.linalg.norm(u - v, axis=1) / np.linalg.norm(w - v, axis=1), -1, 1)))
        beside = np.abs(np.abs(np.degrees(np.arctan2(v[:, 0] - x, z - v[:, 2]))) - 70) < 25
        i = np.where(beside & ((face * flat[of[:, 1]]).sum(1) > 0), angle, 999).argmin()
        if angle[i] > 150 or (face[i] * flat[of[i, 1]]).sum() <= 0 or len(sewn) > 30:
            break
        j = after[i]
        sewn.append([e[j, 1], e[i, 1], e[i, 0]]), sewn_of.append([of[j, 1], of[i, 1], of[i, 0]])
        e[i, 1], of[i, 1] = e[j, 1], of[j, 1]
        e, of = np.delete(e, j, 0), np.delete(of, j, 0)
    sewn, sewn_of = np.array(sewn, int).reshape(-1, 3), np.array(sewn_of, int).reshape(-1, 3)
    say("%d stitches in the neck's edge" % len(sewn))
    rim, at = np.unique(e, return_inverse=True)
    n, (a, b) = len(rim), at.reshape(-1, 2).T
    up = np.zeros((n, 3))
    np.add.at(up, a, flat[of[:, 0]])
    lean = np.clip(up[:, 1] / np.maximum(np.hypot(up[:, 0], up[:, 2]), 1e-6), 0, 1.2)
    kept = measured(body_of(name))
    room, low = gaussian_filter(kept["collar"], .8, mode=("nearest", "wrap")), float(kept["collar_low"])
    d = P[rim][:, [0, 2]] - [x, z]
    r = np.hypot(*d.T)
    turn = np.degrees(np.arctan2(d[:, 0], -d[:, 1]))
    flank = F.step(np.abs(turn), 45, 85)                 # the open throat widens, and is nearly under the cloth already
    lean *= 1 - flank
    y = (P[rim, 1].min() - .030) * flank + (P[rim, 1] - np.clip(.020 - covered(name, P[rim]), .002, .020)) * (1 - flank)
    lim = map_coordinates(room, [np.maximum(y - low, 0) / .003 - .5, (turn + 180) / 5 - .5], order=1, mode="grid-wrap") - .004
    to = np.minimum(r + lean * (P[rim, 1] - y), np.maximum(lim, r * .6))
    below = np.c_[x + d[:, 0] * to / r, y, z + d[:, 1] * to / r]
    # What is as far above the edge as this is below it, on the same side of the seam at the back.
    near = np.nonzero(P[f[:skin]][..., 1].min(1) < P[rim, 1].max() + .05)[0]
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 60)
    spot, there = (np.einsum("kc,tcu->tku", w, q[near]).reshape(-1, q.shape[2]) for q in (P[f[:skin]], uv[:skin]))

    def over(v, own):
        want = P[rim[v]] + [0, 1, 0] * np.minimum(P[rim[v], 1] - y[v], .045)[:, None]
        out = np.empty_like(own)
        for i in range(len(v)):
            same = np.linalg.norm(there - own[i], axis=1) < .2
            out[i] = there[same][np.linalg.norm(spot[same] - want[i], axis=1).argmin()]
        return out
    # The picture is a little dark at its very edge: the edge itself takes its colour from 5 mm higher.
    t, i = np.nonzero(np.isin(f[:skin], rim))
    v = np.searchsorted(rim, f[t, i])
    uv[t, i] += (over(v, uv[t, i]) - uv[t, i]) * (.005 / np.minimum(P[rim[v], 1] - y[v], .045))[:, None]
    ua, ub = uv.reshape(-1, 2)[of.T]
    la, lb = over(a, ua), over(b, ub)
    # The seam has no skin of its own in the picture: it borrows some from the throat beside it.
    q = P[sewn].reshape(-1, 3) - [x, 0, z]
    turn = np.arctan2(q[:, 0], -q[:, 2])
    turn = np.sign(turn) * np.radians(110) - turn
    q = np.c_[x + np.hypot(q[:, 0], q[:, 2]) * np.sin(turn), q[:, 1] + .012, z - np.hypot(q[:, 0], q[:, 2]) * np.cos(turn)]
    lent = np.array([there[np.linalg.norm(spot - k, axis=1).argmin()] for k in q]).reshape(-1, 3, 2)
    ca, cb = of.T
    new = np.r_[np.c_[b, a, a + n], np.c_[b, a + n, b + n]] + len(P)
    return (np.r_[P[rim], below], np.tile(rim, 2), np.r_[sewn, new], np.r_[sewn_of, np.c_[cb, ca, ca], np.c_[cb, ca, cb]],
            np.r_[lent, np.stack([ub, ua, la], 1), np.stack([ub, la, lb], 1)])


def game(name):
    from face_glb import write
    v, f, uv, eye = small(name)
    say("%d skin triangles" % len(f))
    # The relief: the fine head's own shape, as the small one needs it told.
    z = np.load(M.CACHE / name / "form.npz")
    fine_n = F.normals(z["p"], z["q"])
    dots = F.Dots(z["q"], z["uv"], PAGE)
    n = dots.of(fine_n)
    h = cv2.imread(str(M.CACHE / name / "height.png"), -1).astype(np.float32) / 65535 * .1
    h = cv2.resize(h, (PAGE, PAGE), interpolation=cv2.INTER_AREA)
    at = dots.picture(dots.of(z["p"]).astype(np.float32))
    gx, gy = np.gradient(at, axis=1), np.gradient(at, axis=0)
    hx, hy = np.gradient(h, axis=1), np.gradient(h, axis=0)
    gx, gy, hx, hy = (dots.take(k) for k in (gx, gy, hx, hy))
    a, b, c = (gx * gx).sum(1), (gx * gy).sum(1), (gy * gy).sum(1)
    det = np.maximum(a * c - b * b, 1e-10)
    slope = ((c * hx - b * hy) / det)[:, None] * gx + ((a * hy - b * hx) / det)[:, None] * gy
    n = n - np.clip(slope, -.6, .6) * .8
    n /= np.linalg.norm(n, axis=1)[:, None]
    world = dots.picture(n.astype(np.float32))
    flat = smooth_normals(v, f)
    tan, nor = tangents(v, f, uv, flat)
    q = np.arange(len(f) * 3).reshape(-1, 3)

    class Low(F.Dots):
        def __init__(self):
            t = uv.copy()
            t[..., 1] = 1 - t[..., 1]
            tri = np.full((PAGE, PAGE), -1, np.int32)
            wa, wb = np.zeros((PAGE, PAGE), np.float32), np.zeros((PAGE, PAGE), np.float32)
            F._raster(t * PAGE, PAGE, tri, wa, wb)
            self.size, self.hit = PAGE, tri >= 0
            self.y, self.x = np.nonzero(self.hit)
            self.v = q[tri[self.hit]]
            b1, c1 = wa[self.hit], wb[self.hit]
            self.w = np.stack([1 - b1 - c1, b1, c1], 1)
    low = Low()
    N, T, sgn = low.of(nor.reshape(-1, 3)), low.of(tan.reshape(-1, 4)[:, :3]), tan.reshape(-1, 4)[low.v[:, 0], 3]
    B = np.cross(N, T) * sgn[:, None]
    want = low.take(world)
    r = np.stack([(want * T).sum(1), (want * B).sum(1), (want * N).sum(1)], 1)
    r[:, 2] = np.maximum(r[:, 2], .15)
    r /= np.linalg.norm(r, axis=1)[:, None]
    relief = low.picture((r * .5 + .5).astype(np.float32))
    relief[on_eyes()] = (.5, .5, 1)
    if J.bare(body_of(name)):
        v = off_body(name, J.lay(body_of(name), on_body(name, to_game(name, v, float(z["scale"])))), float(z["scale"]))
    # Eyes join the skin as one piece with one picture.
    V, FF, UV, NN, TT = [v], [f], [uv], [nor], [tan]
    for i, e in enumerate(eye):
        ev, et, ef = ball(e[:3], e[3], 4, 12)
        eu = ((et - .5) * 2 * EYE_HALF + EYES_AT[i])[ef]
        en = (ev - e[:3]) / e[3]
        tt, nn = tangents(ev, ef, eu, en)
        FF.append(ef + sum(len(k) for k in V)), V.append(ev), UV.append(eu), NN.append(nn), TT.append(tt)
    v, f = np.concatenate(V), np.concatenate(FF)
    uv, nor, tan = np.concatenate(UV), np.concatenate(NN), np.concatenate(TT)
    # Behind the parting of the lips, a dark strip, so that no gap can ever show: past both corners, and following the
    # small model's own lips, which stand a little otherwise than the fine ones.
    cf = F.fine(M.build()["canon"], "canon")[0]
    line, _, _ = H.lip_edges(cf[:, 0])
    part = (np.abs(cf[:, 1] - line) < .12) & (cf[:, 2] > .6)
    n, xs, strip = 15, np.linspace(-2.55, 2.55, 15), []
    for x in xs:
        m = part & (np.abs(cf[:, 0] - x) < .15)
        strip.append(z["p"][m].mean(0) if m.any() else strip[-1])
    strip = np.array(strip)
    # It keeps the curve of the mouth, and lies behind it along the way the lips face.
    along = np.gradient(strip, axis=0)
    back = np.cross(along, [0, 1, 0])
    back *= (np.sign(back[:, 2]) * -1 / np.linalg.norm(back, axis=1))[:, None]
    high = np.interp(np.abs(xs), [0, 1.8, 2.55], [.34, .28, .12])[:, None] * [0, 1, 0]
    deep = np.interp(np.abs(xs), [0, 1.8, 2.3, 2.55], [.24, .20, .26, .42])[:, None]
    sv = np.concatenate([strip + high + back * deep, strip + back * deep * .8, strip - high + back * deep])
    sf = np.concatenate([[(i, i + n, i + 1), (i + 1, i + n, i + n + 1)] for k in range(2) for i in range(k * n, k * n + n - 1)])
    su = np.tile(np.array(MOUTH_AT), (len(sf), 3, 1)) + (sv[sf][..., :2] * .0004)
    tt, nn = tangents(sv, sf, su, np.tile([0, 0, 1.], (3 * n, 1)))
    FF.append(sf + sum(len(k) for k in V)), V.append(sv), UV.append(su), NN.append(nn), TT.append(tt)
    v, f = np.concatenate(V), np.concatenate(FF)
    uv, nor, tan = np.concatenate(UV), np.concatenate(NN), np.concatenate(TT)
    # Into the game: metres, turned to face -z, eyes where the painted man's are.
    L = M.build()
    s = float(z["scale"])
    turn = np.array([-1, 1, -1.])
    P = on_body(name, to_game(name, v, s))
    canon_y = np.r_[nearest(v[: len(V[0])], z["p"], F.fine(L["canon"], "canon")[0]), np.zeros((len(v) - len(V[0]), 3))]
    head = F.step(canon_y[:, 1], -15.2, -11.2)
    if J.bare(body_of(name)):
        n = len(V[0])
        head[:n] = J.follow(body_of(name), P[:n], head[:n])
    tuck = tucked(name, v, len(V[0]), z["p"], s)
    if "neck" in BODIES[body_of(name)] and not J.bare(body_of(name)) and BODIES[body_of(name)].get("hem", True):
        P = drawn_in(name, P, len(V[0]))
        more, rim, tri, of, at = hem(name, P, f, uv, nor * turn, len(FF[0]))
        f = np.concatenate([f, tri])
        P, head, tuck = np.concatenate([P, more]), np.r_[head, head[rim]], np.concatenate([tuck, tuck[rim]])
        uv, (nor, tan) = np.concatenate([uv, at]), (np.concatenate([k, k.reshape(-1, k.shape[2])[of]]) for k in (nor, tan))
    tan = tan.copy()
    tan[..., :3] *= turn
    if "fold" in BODIES[body_of(name)]:                 # the cloak's own, so it stays with the chest
        fp, ff, fu, fn = Fold.around(body_of(name), BODIES[body_of(name)]["fold"])
        ft, fn = tangents(fp, ff, fu, fn)
        f, P = np.concatenate([f, ff + len(P)]), np.concatenate([P, fp])
        uv, nor, tan = np.concatenate([uv, fu]), np.concatenate([nor, fn * turn]), np.concatenate([tan, ft])
        head, tuck = np.r_[head, np.zeros(len(fp))], np.concatenate([tuck, fp * 0])
        relief[Fold.cloth(body_of(name), BODIES[body_of(name)]["fold"], PAGE)[0]] = (.5, .5, 1)
    OUT.mkdir(parents=True, exist_ok=True)
    write(OUT / (name + ".glb"), "Face", P, f, uv, nor * turn, tan, head, BODIES[body_of(name)]["rest"], tuck)
    cv2.imwrite(str(OUT / (name + "_relief.jpg")), (np.clip(relief, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    cv2.imwrite(str(OUT / (name + "_color.jpg")), cv2.imread(str(M.CACHE / name / "color.png")), [cv2.IMWRITE_JPEG_QUALITY, 93])
    was = json.loads((M.CACHE / name / "was.json").read_text())
    if name in K.STUBBLE:
        was["stubble"] = [round(float(x), 4) for x in K.SKIN[name]["stubble"]]
    known(name, dict(was, hands=was["skin"], **H.trait(name, "own", {}), **({"hang": hang(name).round(5).ravel().tolist()} if "neck" in BODIES[body_of(name)] else {})))
    cv2.imwrite(str(OUT / (name + "_look.png")), cv2.imread(str(M.CACHE / name / "parts_small.png"), -1), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    say("%d triangles in all" % len(f))


def tucked(name, v, skin, fine, s):
    """How far each place goes when a hood is raised: the ears lie flat against the head, and the scalp draws in."""
    k = skull_of(name)
    g = to_game(name, v, s)
    az, rho, r = flat(g, k.C)
    o, way = ray(az, rho, k.C)
    flat_ = k.radius(az, rho) + .002
    c = nearest(v[:skin], fine, F.fine(M.build()["canon"], "canon")[0])
    ear = ears(c)
    on = np.r_[1 - F.step(ear, 0, .9), np.zeros(len(v) - skin)]
    # The scalp gives a little too, and the skin above and behind the ear with it.
    give = .008 * np.maximum(F.step(k.under(g), -.3, 1.2), np.r_[F.step(2.6 - ear, 0, 1.2) * F.step(c[:, 1], -1.5, 1), np.zeros(len(v) - skin)])
    return -way * ((np.maximum(r - flat_, 0) * .85 * on + give * (1 - .5 * on)) * k.scale)[:, None]


def known(name, more):
    """Adds what is known of a face to its body's list, which game/face.gd reads: its colours as made, its hair."""
    import fcntl
    body, k = body_of(name), name.rsplit("_", 1)[1]
    path = OUT / (body + ".json")
    with open(path, "a+") as f:
        fcntl.flock(f, fcntl.LOCK_EX)          # several heads may be building at once
        f.seek(0)
        all_ = json.loads(f.read() or "{}")
        all_.setdefault(k, {}).update(more)
        f.seek(0), f.truncate()
        f.write("{\n" + ",\n".join("\t%s: %s" % (json.dumps(n), json.dumps(all_[n])) for n in sorted(all_, key=int)) + "\n}\n")


def scale_of(name, p, c):
    """Metres to the centimetre, so that the face is as tall from eyes to chin as its "drop" says."""
    chin = p[(np.abs(p[:, 0]) < 1) & (c[:, 2] > -.5) & (c[:, 1] < -9)]
    return H.MEN[name]["drop"] / -np.percentile(chin[:, 1], 3)


def nearest(p, fine, values):
    from scipy.spatial import cKDTree
    return values[cKDTree(fine).query(p)[1]]


if __name__ == "__main__":
    who, steps = sys.argv[1], sys.argv[2:] or ["form", "bake", "finish", "game"]
    for s in steps:
        globals()[s](who)
