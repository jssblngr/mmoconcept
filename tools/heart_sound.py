#!/usr/bin/env python3
"""The heartbeat of a Healer giving their own Health (game/audio/soundscape.gd,
care.gd). Two soft, low thumps, "lub" and a smaller "dub", made here from sines.
Nothing is recorded or downloaded. Needs NumPy and ffmpeg:

    python3 tools/heart_sound.py          writes game/audio/heart_*.ogg
    python3 tools/heart_sound.py look     how it differs from being bitten

A laptop's speakers can't play the lowest part of a real heart, so each thump
carries its first few overtones, which the ear puts back together. It swells
in over a fortieth of a second: a blow or a bite starts at once, and this must
never make anybody look round for a creature.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parent.parent / "game/audio"


def thump(high, low, seconds, swell):
    """A falling pitch that swells and dies away, with overtones that die sooner."""
    n = int(RATE * seconds)
    s = np.arange(n) / RATE
    pitch = low + (high - low) * np.exp(-s / (seconds * .16))
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    x = np.zeros(n)
    for k, much, dies in [(1, .85, .26), (2, .95, .22), (3, .50, .16), (4, .18, .10)]:
        x += much * np.sin(k * turn) * np.exp(-s / (seconds * dies))
    x *= .5 - .5 * np.cos(np.pi * np.minimum(1, s / swell))
    return x * (.5 + .5 * np.cos(np.pi * np.clip((s / seconds - .8) / .2, 0, 1)))


def beat(tune):
    """Lub, and a fifth of a second later dub: short enough to come double."""
    x = np.zeros(int(RATE * .46))
    for at, high, low, seconds, much in [(0, 124, 68, .24, 1.), (.19, 146, 82, .19, .58)]:
        one = thump(high * tune, low * tune, seconds, .024) * much
        i = int(RATE * at)
        x[i:i + len(one)] += one
    x = np.tanh(x * .9)
    return x / np.abs(x).max() * .84


def save(name, x):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT / (name + ".ogg"))],
                   input=x.astype("<f4").tobytes(), check=True)


def read(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def look():
    print("sound            middle pitch  above 1 kHz  heard on a laptop (over 150 Hz)  to its loudest")
    for name in ["heart_1", "heart_2", "hit_1", "hit_2", "hit_3", "bristle_bite", "glance_1", "fall", "strike_1", "care"]:
        path = OUT / (name + ".ogg")
        if not path.exists():
            continue
        x = read(path)
        p = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        env = np.convolve(np.abs(x), np.ones(64) / 64, "same")
        first = np.argmax(env > .05 * env.max())
        loud = np.argmax(env > .9 * env.max())
        print("%-16s %6.0f Hz      %5.1f%%       %5.1f%%                         %4.0f ms" % (
            name, (f * p).sum() / p.sum(), 100 * p[f > 1000].sum() / p.sum(), 100 * p[f > 150].sum() / p.sum(), 1000 * (loud - first) / RATE))


if __name__ == "__main__":
    if sys.argv[1:] == ["look"]:
        look()
    else:
        for n, tune in [(1, 1.), (2, .965)]:
            save("heart_%d" % n, beat(tune))
        look()
