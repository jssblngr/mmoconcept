#!/usr/bin/env python3
"""The sounds of a canoe (game/canoe/trip.gd), made from the steps in a puddle that
are already in the game (tools/puddle_sounds.py, a CC0 recording), slowed down and
laid over each other. Only the bump is made from noise. Needs NumPy and ffmpeg:

    python3 tools/paddle_sounds.py      writes game/audio/canoe/*.ogg
"""
import subprocess
from pathlib import Path

import numpy as np

SR = 32000
AUDIO = Path(__file__).resolve().parent.parent / "game/audio"
OUT = AUDIO / "canoe"
rng = np.random.default_rng(1724)


def step(n):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", str(AUDIO / f"weather/step_wet_{n}.ogg"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], stdout=subprocess.PIPE, check=True)
    x = np.frombuffer(p.stdout, "<f4").astype(float)
    return x / np.abs(x).max()


def slow(x, times):
    return np.interp(np.arange(0, len(x), 1 / times), np.arange(len(x)), x)


def band(x, low, high):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * keep, len(x))


def lay(seconds, parts):
    out = np.zeros(int(SR * seconds))
    for x, at, loud in parts:
        a = int(SR * at)
        x = x[:len(out) - a]
        out[a:a + len(x)] += x * loud
    return out


def soft(x, rise, fall):
    x = x.copy()
    n, m = int(SR * rise), int(SR * fall)
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x


def save(name, x, loud):
    OUT.mkdir(parents=True, exist_ok=True)
    x = x / np.abs(x).max() * loud
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "3", str(OUT / (name + ".ogg"))],
                   input=x.astype("<f4").tobytes(), check=True)


def main():
    steps = [step(n) for n in range(1, 7)]
    # The blade goes in without a slap, and the water swirls after it.
    for i in range(4):
        a, b, c = steps[i], steps[(i + 2) % 6], steps[(i + 3) % 6]
        x = lay(.95, [(soft(slow(a, 1.7), .05, .3), 0, .8), (soft(slow(b, 2.2), .16, .4), .10, .7), (soft(slow(c, 1.9), .2, .3), .32, .4)])
        save(f"stroke_{i + 1}", soft(band(x, 160, 2600), .03, .35), .6)
    # It comes out, and runs off.
    for i in range(2):
        x = lay(.7, [(soft(slow(steps[4 - i], 1.25), .04, .2), 0, .7), (soft(steps[i], .03, .2), .2, .22), (soft(steps[i + 2], .03, .2), .36, .13)])
        save(f"out_{i + 1}", soft(band(x, 420, 5200), .02, .3), .5)
    # Water along the bark: many of them, long and low, going round for ever.
    long = 5.0
    out = np.zeros(int(SR * long))
    for _ in range(120):
        x = soft(slow(steps[rng.integers(6)], rng.uniform(1.8, 3.2)), .2, .4) * rng.uniform(.3, 1)
        at = rng.integers(len(out))
        np.add.at(out, (np.arange(len(x)) + at) % len(out), x)
    save("glide", band(out, 180, 1500), .5)
    # Bark on sand and roots.
    s = np.arange(int(SR * .4)) / SR
    x = np.sin(2 * np.pi * 82 * s) * np.exp(-s * 17) + band(rng.standard_normal(len(s)), 200, 1100) * np.exp(-s * 13) * .5
    save("bump", soft(x, .004, .1), .6)
    # A river all about: the same, thicker and brighter, and never quite even.
    long = 7.0
    out = np.zeros(int(SR * long))
    for _ in range(420):
        x = soft(slow(steps[rng.integers(6)], rng.uniform(1.2, 2.6)), .15, .35) * rng.uniform(.3, 1)
        at = rng.integers(len(out))
        np.add.at(out, (np.arange(len(x)) + at) % len(out), x)
    save("river", band(out, 140, 2600), .5)


if __name__ == "__main__":
    main()
