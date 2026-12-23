#!/usr/bin/env python3
"""The sounds of fishing (game/making/fishing_view.gd), made here from noise and
sine waves. Nothing is recorded or downloaded. Needs NumPy and ffmpeg:

    python3 tools/fishing_sounds.py      writes game/audio/fishing/*.ogg
"""
import subprocess
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parent.parent / "game/audio/fishing"
rng = np.random.default_rng(1623)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(x, low, high):
    """Keep only what lies between two pitches, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * keep, len(x))


def noise(seconds, low, high):
    x = band(rng.standard_normal(int(RATE * seconds)), low, high)
    return x / np.abs(x).max()


def drop(seconds, start, end, fall):
    """A bubble closing: a tone that slides and dies."""
    s = t(seconds)
    pitch = end + (start - end) * np.exp(-s * 18)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-s * fall)


def fade(x, a=.004, b=.03):
    n, m = int(RATE * a), int(RATE * b)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def circle(x, seconds):
    """Join the end to the start so that it can go round for ever."""
    n = int(RATE * seconds)
    ramp = np.linspace(0, np.pi / 2, n)
    x[:n] = x[:n] * np.sin(ramp) + x[-n:] * np.cos(ramp)
    return x[:-n]


def save(name, x, loud):
    x = x / np.abs(x).max() * loud
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "3", str(OUT / (name + ".ogg"))],
                   input=x.astype("<f4").tobytes(), check=True)


def main():
    # The rod comes over and the line runs out.
    s = t(.75)
    swish = noise(.75, 500, 3200) * np.exp(-((s - .14) / .07) ** 2)
    run = noise(.75, 2200, 5200) * np.clip((s - .18) * 9, 0, 1) * np.exp(-np.maximum(s - .25, 0) * 6) * .35
    save("cast", fade(swish + run), .6)
    # A float lands.
    s = t(.45)
    save("plop", fade(drop(.45, 720, 330, 13) + .35 * noise(.45, 700, 4000) * np.exp(-s * 30)), .6)
    # It trembles: a small tick of water.
    s = t(.16)
    save("dip", fade(drop(.16, 1150, 780, 34) + .15 * noise(.16, 1500, 5000) * np.exp(-s * 60)), .45)
    # It goes under, and stays there.
    s = t(.7)
    low = drop(.7, 190, 430, 7) + .6 * np.roll(drop(.7, 260, 560, 9), int(.11 * RATE))
    save("gulp", fade(low + .25 * noise(.7, 300, 1800) * np.exp(-s * 9)), .8)
    # Something turns at the surface.
    s = t(.95)
    shape = np.exp(-s * 6) + .5 * np.exp(-((s - .22) / .09) ** 2)
    drips = sum(np.roll(np.pad(drop(.2, 1500 * k, 900 * k, 30), (0, len(s) - int(.2 * RATE))), int(RATE * at))
                for k, at in [(1, .4), (1.2, .52), (.85, .61)]) * .12
    save("splash", fade(noise(.95, 350, 5200) * shape + drips), .75)
    # The hook goes home: a thump in the hands, and water.
    s = t(.8)
    thump = np.sin(2 * np.pi * 88 * s) * np.exp(-s * 16)
    creak = np.sign(np.sin(2 * np.pi * (170 + 60 * s) * s)) * np.exp(-((s - .12) / .08) ** 2) * .12
    save("heave", fade(thump + band(creak, 150, 1500) + .7 * noise(.8, 400, 4800) * np.exp(-s * 7)), .85)
    # The line parts.
    s = t(.5)
    save("snap", fade(noise(.5, 900, 9000) * np.exp(-s * 55) + .5 * np.sin(2 * np.pi * (900 * np.exp(-s * 9) + 120) * s) * np.exp(-s * 14)), .8)
    # A wet fish against boards.
    s = t(.8)
    slaps = sum(np.exp(-np.maximum(s - at, 0) * 38) * (s >= at) * loud for at, loud in [(0, 1), (.17, .7), (.3, .8), (.52, .4)])
    save("slap", fade(noise(.8, 180, 2600) * slaps), .8)
    # The reel gives line: a ratchet that is sped up and slowed down in play.
    s = t(1.0)
    clicks = np.zeros_like(s)
    for k in range(18):
        at = int(RATE * k / 18)
        tick = (noise(.02, 1800, 7000) * np.exp(-t(.02) * 260)) * (.8 + .4 * rng.random())
        clicks[at:at + len(tick)] += tick
    save("reel", clicks, .5)
    # A line under strain: a thin note with its own beat.
    s = t(2.25)
    note = sum(np.sin(2 * np.pi * f * s + p) / k for f, k, p in [(392, 1, 0), (395, 1.2, 1), (784, 2.4, 2), (1181, 4, 0), (1573, 6, 1)])
    save("hum", circle(note * (1 + .15 * np.sin(2 * np.pi * 8 * s)) + .05 * noise(2.25, 1500, 5000), .25), .5)


if __name__ == "__main__":
    main()
