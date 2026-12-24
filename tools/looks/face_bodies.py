"""What each painted body needs of a new head: where its eyes go. Its skull and hairline are in face_skulls.npz."""
BODIES = {
    # eyes: the point between them on the painted figure, metres, as the game has it (facing -z).
    "human_m": dict(eyes=(.008, 1.692, -.0715), faces=3),
}


def body_of(name):
    return name.rsplit("_", 1)[0]


if __name__ == "__main__":
    import sys
    for b in sys.argv[1:] or BODIES:
        print("\n".join("%s_%d" % (b, k + 1) for k in range(BODIES[b]["faces"])))
