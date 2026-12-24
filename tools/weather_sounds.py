#!/usr/bin/env python3
"""The sounds of the weather (game/audio/soundscape.gd): rain, a hard wind,
thunder, and steps in snow and puddles, made here from noise. Nothing is recorded or downloaded. Needs
NumPy and ffmpeg:

    python3 tools/weather_sounds.py      writes game/audio/weather/*.ogg
"""
import subprocess
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parent.parent / "game/audio/weather"
rng = np.random.default_rng(59)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(x, low, high):
    """Keep only what lies between two pitches, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * keep, len(x))


def noise(seconds, low, high):
    x = band(rng.standard_normal(int(RATE * seconds)), low, high)
    return x / np.sqrt(np.mean(x * x))


def sway(seconds, slowest, quickest, count):
    """A wander between 0 and 1 that ends where it began."""
    s = t(seconds) / seconds * 2 * np.pi
    x = sum(np.sin(s * int(rng.integers(slowest, quickest)) + rng.random() * 6.28) for _ in range(count))
    return (x - x.min()) / (x.max() - x.min())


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


def rain():
    """A soft hiss far off, and the drops near by one at a time."""
    long = 17.
    x = noise(long, 500, 6000) * (.80 + .20 * sway(long, 2, 9, 5)) + .45 * noise(long, 180, 900)
    for _ in range(2600):
        n = int(RATE * rng.uniform(.004, .022))
        at = rng.integers(0, len(x) - n)
        s = np.arange(n) / RATE
        tick = np.sin(2 * np.pi * rng.uniform(1100, 4200) * s + rng.random() * 6) * np.exp(-s * rng.uniform(260, 700))
        x[at:at + n] += tick * rng.uniform(.3, 2.2) * rng.random()
    return circle(x, 1.)


def blow():
    """Wind with nothing to stop it: a low push that comes and goes, and a
    thin voice in it that never settles on a note."""
    long = 25.
    push = sway(long, 1, 7, 5)
    x = noise(long, 70, 420) * (.35 + .75 * push)
    voice = np.zeros(int(RATE * long))
    for low, high in [(430, 560), (640, 780), (900, 1080)]:
        voice += noise(long, low, high) * sway(long, 2, 11, 5) ** 2 * .22
    return circle(x + voice * (.3 + push), 1.)


def step(k):
    """Snow giving under a boot: a creak of many small breaks, closing."""
    long = .34
    s = t(long)
    x = noise(long, 700, 5200) * np.exp(-((s - .07) / .055) ** 2) * .5
    x += noise(long, 160, 900) * np.exp(-((s - .09) / .06) ** 2) * .5
    for at in np.sort(rng.uniform(.015, .22, 46)):
        n = int(RATE * .006)
        i = int(at * RATE)
        x[i:i + n] += noise(.0065, 900, 6500)[:n] * np.exp(-np.arange(n) / RATE * 700) * rng.uniform(.4, 1.5) * np.exp(-((at - .09) / .08) ** 2)
    x[-int(RATE * .05):] *= np.linspace(1, 0, int(RATE * .05))
    x[:64] *= np.linspace(0, 1, 64)
    return x


def wet_step(k):
    """A boot in a puddle: a slap, and the bubbles it leaves."""
    long = .42
    s = t(long)
    x = noise(long, 500, 4200) * np.minimum(s / .006, 1) * np.exp(-s * 26) * .8
    x += noise(long, 140, 700) * np.minimum(s / .010, 1) * np.exp(-s * 20) * .6
    for at in np.sort(rng.uniform(.03, .26, 11)):
        n = int(RATE * rng.uniform(.018, .045))
        i = int(at * RATE)
        u = np.arange(n) / n
        low = rng.uniform(420, 900)
        x[i:i + n] += np.sin(2 * np.pi * np.cumsum(low * (1 + .9 * u)) / RATE) * np.sin(np.pi * u) ** 2 * rng.uniform(.3, 1.1) * np.exp(-at * 7)
    x[-int(RATE * .06):] *= np.linspace(1, 0, int(RATE * .06))
    x[:32] *= np.linspace(0, 1, 32)
    return x


def roll(long, high, starts, dies):
    """Thunder on its way through the hills: many claps from along the bolt,
    each lower and duller than the last. Enough of it lies above 100 hertz for
    a laptop to play."""
    s = t(long)
    x = np.zeros(len(s))
    for at in np.sort(starts + rng.gamma(1.6, long * .13, 26)):
        if at > long - .8:
            continue
        i = int(at * RATE)
        n = len(s) - i
        u = np.arange(n) / RATE
        top = high * np.exp(-at * .30)
        burst = band(rng.standard_normal(n), 38, max(top, 90))
        burst /= np.sqrt(np.mean(burst * burst))
        x[i:] += burst * np.minimum(u / .05, 1) * np.exp(-u * rng.uniform(1.3, 3.2)) * rng.uniform(.25, 1.) * np.exp(-at * dies)
    ends = int(RATE * 1.6)
    x[-ends:] *= np.linspace(1, 0, ends) ** 2
    return x


def near(k):
    """Close by: it tears, it breaks, and then it rolls away."""
    long = 8.5
    x = roll(long, 420, .10, .34)
    x /= np.sqrt(np.mean(x[:RATE * 2] ** 2))
    s = t(long)
    for at, loud in [(0., .5), (.05, .8), (.10 + .04 * k, 1.), (.21, .8), (.36 + .05 * k, .55)]:
        i = int(at * RATE)
        n = int(RATE * .8)
        u = np.arange(n) / RATE
        x[i:i + n] += noise(.8, 110, 2600)[:n] * np.minimum(u / .003, 1) * np.exp(-u * 11) * loud * 1.5
    return np.tanh(x * .55)


def far(k):
    long = 7.5 + k
    x = roll(long, 210, .25, .22)
    x *= np.minimum(t(long) / .9, 1) ** 1.5
    return np.tanh(x / np.sqrt(np.mean(x * x)) * .4)


def main():
    save("bed_rain", rain(), .6)
    save("bed_blow", blow(), .7)
    for k in range(4):
        save("step_snow_%d" % (k + 1), step(k), .6)
    for k in range(4):
        save("step_wet_%d" % (k + 1), wet_step(k), .6)
    for k in range(2):
        save("thunder_near_%d" % (k + 1), near(k), .8)
    for k in range(3):
        save("thunder_far_%d" % (k + 1), far(k), .8)


if __name__ == "__main__":
    main()
