"""What the files in people/ are written with."""
import numpy as np

# Red and yellow (Lab a, b) in the dark, middle and light parts of a face, as the painted people have them: the painted
# Halflings (15, 24), (22, 30), (20, 30), the painted Human man (14, 20), (20, 26), (18, 25).
WARM = {"dark": ((15, 20), (20, 27), (19, 27)), "brown": ((17, 24), (21, 30), (20, 30)), "tan": ((16, 25), (21, 30), (19, 30)), "fair": ((17, 23), (21, 28), (18, 27))}


def person(who, sex, kind, shape, mood, push=(), lines=(), **more):
    """One face. who: a few words for the boards. kind: what all of this people have; shape: what is this one's own,
    and wins over it. Weights on MakeHuman's targets, {} for both sides. mood: its expression units.
    push: (where, how wide, which way), canon centimetres. lines: folds of its own, (points, depth, width).
    more, all with a use in face_men.py, face_paint.py or face_build.py:
      people, age (0 young, 1 old), muscle, weight, drop (eyes to chin, metres, on a Human's scale), shut (lips);
      folds "young", "firm", "middle" or "old", deep, how much of them, and inked, how dark they are painted (1);
      skin: base colour, like (which of the first three men it behaves as), hair, blush, mottle ...;
      freckles, spots (of age), moles, hoary (white hair), dusk (dark skin), wiry (brows);
      brows (tail: how far they thin out at the outer end, .6), lash, lashes, stubble (how many, how long, how curled),
      fade (1: it thins out up the cheek and has no edge), shadow (under shaved skin),
      burns (whiskers before the ears: how many, how long);
      lid (a brown upper lid, 0 to 1: without it a woman may look tired), shine (light on moist skin, 0 to 1);
      iris (dark, light), white, glint (its height), bright (the face in the picture), warm;
      slim (the neck in the collar, 1.06 of the body's own);
      own: the hairstyle it comes with and its colour; even=False keeps the painting's lopsided skull."""
    return dict(who=who, sex=sex, shape={**kind, **shape}, mood=mood, push=list(push), lines=list(lines), **more)


def by_colour(neck, brow, throat, tails=9, locks=9, cloth=None):
    """A cut (face_cut.py) for a neck that touches its collar: below the brow line skin, hair and kerchief are told from
    wool and linen by their colour. Above it there is no cloth. tails: how far down a kerchief (or a knot of hair) hangs outside the cloak.
    locks: above here, dark is hair and not a fold. cloth: which colours are cloth, of (red, green, blue), if not
    ochre, olive or linen."""
    def rule(c, tint, head):
        r, g, b = tint.T
        wool = cloth(r, g, b) if cloth else (g / r > .725) | (b / r < .36) & (r > .22)
        wool = wool & ~((c[:, 1] > locks) & (r < .32))
        near = np.hypot(c[:, 0] - .02, c[:, 2] - .02) < .10
        red = (~wool if cloth else (g / r < .60) & (r > .16)) & (c[:, 1] > tails) & (c[:, 2] > .085)
        inner = np.hypot(c[:, 0] - neck[0], c[:, 2] - neck[1]) < neck[2]          # a lid of cloth across the neck
        return (c[:, 1] > brow) | (c[:, 1] > throat) & (near & ~wool | inner) | red
    return rule
