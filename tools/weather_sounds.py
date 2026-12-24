#!/usr/bin/env python3
"""The sounds of the weather (game/audio/soundscape.gd): rain, a hard wind,
thunder, steps in snow and puddles, and a lake's ice before it goes, made here
from noise. Nothing is recorded or downloaded. Needs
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


def ring(long, high, low, fall):
    """What a crack in a sheet of ice sounds like from far along it. High notes
    run through ice faster than low ones, so it arrives as one falling cry."""
    s = t(long)
    pitch = low + (high - low) / (1 + s / fall) ** 2
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    x = np.sin(turn) + .35 * np.sin(2.01 * turn) + .12 * np.sin(3.02 * turn)
    return x * np.minimum(s / .002, 1) * np.exp(-s / (long * .22))


def put(x, y, at, loud=1.):
    i = int(at * RATE)
    n = min(len(y), len(x) - i)
    x[i:i + n] += y[:n] * loud


def shores(x, seconds, wet):
    """The far shores answer."""
    n = int(RATE * seconds)
    tail = band(rng.standard_normal(n), 90, 1800) * np.exp(-np.arange(n) / n * 5.5)
    tail[:int(RATE * .03)] = 0
    size = len(x) + n
    back = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    out = np.concatenate([x, np.zeros(n)])
    return out + back / np.abs(back).max() * np.abs(x).max() * wet


def ends(x):
    n = int(RATE * .12)
    x[-n:] *= np.linspace(1, 0, n)
    x[:48] *= np.linspace(0, 1, 48)
    return x


def groan(k):
    """The whole sheet bending: a low complaint that slips and catches, with
    one or two cracks ringing through it from a long way off."""
    long = 2.6
    s = t(long)
    bend = 62 + 9 * k + 26 * np.sin(np.pi * s / long) ** 2 + 5 * np.interp(s, np.linspace(0, long, 14), rng.standard_normal(14))
    turn = 2 * np.pi * np.cumsum(bend) / RATE
    catch = np.abs(np.sin(2 * np.pi * np.cumsum(9 + 7 * np.interp(s, np.linspace(0, long, 9), rng.random(9))) / RATE)) ** 3
    x = sum(np.sin(h * turn + rng.random() * 6) / h ** .8 for h in range(1, 9)) * (.45 + .75 * catch)
    x += noise(long, 90, 420) * .5 * catch
    x *= np.sin(np.pi * np.minimum(s / long * 1.06, 1)) ** 1.3 * .30
    for i in range(1 + k % 2):
        put(x, ring(1.1, rng.uniform(1500, 2600), rng.uniform(120, 210), .035), .25 + i * .85 + rng.uniform(0, .25), .75 - .25 * i)
    return ends(shores(x, 1.5, .5))


def crack(k):
    """Nearer: a snap, and the cry of it running away under the snow."""
    x = np.zeros(int(RATE * .8))
    for i in range(1 + k % 3):
        at = .01 + i * rng.uniform(.06, .13)
        n = int(RATE * .05)
        snap = noise(.0502, 500, 9000)[:n] * np.exp(-np.arange(n) / RATE * 130)
        put(x, snap, at, .42 / (1 + .5 * i))
        put(x, ring(.55, rng.uniform(3200, 5200), rng.uniform(170, 320), .016), at, .8 / (1 + .5 * i))
        thud = np.sin(2 * np.pi * 74 * t(.22)) * np.exp(-t(.22) * 19)
        put(x, thud, at, .6)
    return ends(shores(x, .8, .35))


def gives():
    """And then it goes: cracks one on another, a floe turning over, water."""
    long = 2.4
    x = np.zeros(int(RATE * long))
    for i in range(9):
        put(x, crack(i)[:int(RATE * .7)], .02 + .75 * (i / 9) ** 1.3 + rng.uniform(0, .04), rng.uniform(.5, 1.))
    s = t(long)
    x += noise(long, 45, 230) * np.exp(-((s - .75) / .42) ** 2) * .55
    wash = noise(long, 350, 5200) * np.where(s < .8, np.exp(-((s - .8) / .10) ** 2), np.exp(-(s - .8) / .42))
    x += wash * .42
    for _ in range(70):
        n = int(RATE * rng.uniform(.02, .07))
        b = np.arange(n) / RATE
        f = rng.uniform(280, 900)
        put(x, np.sin(2 * np.pi * (f * b + f * 2.5 * b * b)) * np.sin(np.pi * np.arange(n) / n), rng.uniform(.95, 2.1), rng.uniform(.04, .20))
    x[-int(RATE * .6):] *= np.linspace(1, 0, int(RATE * .6)) ** 2
    return ends(shores(x, .7, .2))


def wet_step(k):
    """A boot in a puddle: the hollow plosh as it goes in, a bright sheet of
    water thrown up, and the drops of it pattering down again."""
    long = .95
    s = t(long)
    x = np.zeros(len(s))
    # In: water shoved aside, and the pocket of air behind the heel closing.
    x += noise(long, 130, 900) * np.minimum(s / .008, 1) * np.exp(-s * 17) * 1.1
    for at, low, loud in [(.012, rng.uniform(170, 230), 1.5), (.055, rng.uniform(290, 400), 1.0)]:
        n = int(RATE * .11)
        u = np.arange(n) / RATE
        put(x, np.sin(2 * np.pi * (low * u + low * 3.2 * u * u)) * np.sin(np.pi * np.arange(n) / n) ** 1.5, at, loud)
    # Up: the spray, never smooth, a flutter of a hundred little sheets.
    flutter = .35 + np.interp(s, np.linspace(0, long, 170), rng.random(170) ** 2) * 1.5
    rise = np.minimum(s / .028, 1) ** 1.5
    x += noise(long, 1500, 8500) * rise * np.exp(-s * 10.5) * flutter * 1.15
    x += noise(long, 700, 3200) * rise * np.exp(-s * 13) * flutter * .9
    # Down: each drop a tick on the water and the small bubble it leaves.
    for at in np.sort(.09 + rng.gamma(2.0, .105, 34 + 4 * (k % 3))):
        if at > long - .12:
            continue
        loud = rng.uniform(.25, 1.) * np.exp(-(at - .09) * 2.4)
        tick = noise(.0095, 2500, 9500) * np.exp(-t(.0095) * 520)
        put(x, tick, at, loud * .8)
        n = int(RATE * rng.uniform(.012, .034))
        u = np.arange(n) / n
        high = rng.uniform(900, 2600)
        put(x, np.sin(2 * np.pi * np.cumsum(high * (1 + .7 * u)) / RATE) * np.sin(np.pi * u) ** 2, at + .004, loud * .85)
    x[-int(RATE * .15):] *= np.linspace(1, 0, int(RATE * .15))
    x[:24] *= np.linspace(0, 1, 24)
    return np.tanh(x * .25)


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
    before = rng.bit_generator.state
    rng.bit_generator.advance(110060)       # where the thunder that was approved began
    for k in range(2):
        save("thunder_near_%d" % (k + 1), near(k), .8)
    for k in range(3):
        save("thunder_far_%d" % (k + 1), far(k), .8)
    # From the same place in the noise, so that neither changes the other.
    rng.bit_generator.state = before
    for k in range(3):
        save("ice_groan_%d" % (k + 1), groan(k), .75)
    for k in range(4):
        save("ice_crack_%d" % (k + 1), crack(k), .75)
    save("ice_break", gives(), .8)
    rng.bit_generator.state = np.random.default_rng(592).bit_generator.state
    for k in range(6):
        save("step_wet_%d" % (k + 1), wet_step(k), .7)


if __name__ == "__main__":
    main()
