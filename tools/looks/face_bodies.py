"""What each painted body needs of a new head. Its skull and hairline are in face_skulls.npz, its collar in face_collars.npz.

A head is made the size of a Human's and facing straight ahead ("worked"), then put on its body: made smaller about the
middle of the skull. So one set of measures serves every body.
"""
BODIES = {
    # eyes: the point between the eyeballs on the worked head, metres, as the game has it (facing -z).
    # rest: where the figure's two bones rest. faces: how many there are.
    "human_m": dict(eyes=(.008, 1.692, -.0715), faces=3, rest={"Chest": (0, 1.0921545, .0027481), "Head": (0, 1.5730705, .0243588)}),
    # neck: the middle of the neck in the collar (x, z), and how thick it is, on the figure itself.
    "halfling_m": dict(eyes=(.013, 1.0262, -.070), faces=5, neck=(.013, .011, .052), rest={"Chest": (0, .57867, .00215), "Head": (0, .93324, -.00424)}),
    "halfling_f": dict(eyes=(.016, .9776, -.075), faces=5, neck=(.012, .002, .046), rest={"Chest": (0, .56729, .00196), "Head": (0, .86685, .03271)}),
}


def body_of(name):
    return name.rsplit("_", 1)[0]


if __name__ == "__main__":
    import sys
    for b in sys.argv[1:] or BODIES:
        print("\n".join("%s_%d" % (b, k + 1) for k in range(BODIES[b]["faces"])))
