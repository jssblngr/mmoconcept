#!/usr/bin/env python3
"""Build the sounds of felling and splitting, game/making/felling_*.ogg.

    python3 tools/felling_sounds.py

Two CC0 downloads from OpenGameArt, checked by SHA-256 and kept outside the
repository, supply wood being struck, breaking and coming down. The creaks, the
knock on the trunk and the leaves are made here and have no recording behind
them. Needs NumPy and ffmpeg with libvorbis. docs/crafting/felling.md records
the sources.
"""
import hashlib, io, os, subprocess, sys, urllib.request, zipfile
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent / "game" / "making"
CACHE = Path(os.environ.get("MMO_SOUND_CACHE", Path.home() / ".cache" / "mmoconcept-sounds")) / "originals"
FILES = "https://opengameart.org/sites/default/files/"
SOURCES = {
    # tree chop fall thud, by kheetor. CC0 1.0
    "chop-tree-fall.ogg": "21842dd004b46315a5d52be80997773421d8b1d3a0d473ddbcad388efd93b33a",
    # 75 CC0 breaking / falling / hit sfx, by rubberduck. CC0 1.0
    "sfx_breaking_and_falling.zip": "e6ee04d91c5f4d30cfda1260d2c9d1faf96fda36319287215fbd07bcb1a80451",
}
rng = np.random.default_rng(11)


def fetch(name):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / name
    if not path.exists():
        with urllib.request.urlopen(FILES + name, timeout=120) as r:
            path.write_bytes(r.read())
    if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCES[name]:
        sys.exit("SHA-256 mismatch for " + str(path))
    return path.read_bytes()


def decode(data, speed=1.0):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(SR), "-f", "f32le", "pipe:1"], input=data, stdout=subprocess.PIPE, check=True)
    a = np.frombuffer(p.stdout, "<f4").astype(float)
    if speed != 1.0:
        a = np.interp(np.arange(0, len(a) - 1, speed), np.arange(len(a)), a)
    hot = np.flatnonzero(np.abs(a) > .02)
    return a[hot[0]:] if len(hot) else a


def band(a, low, high):
    f = np.fft.rfftfreq(len(a), 1 / SR)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 6) / (1 + (f / high) ** 6)
    return np.fft.irfft(np.fft.rfft(a) * np.sqrt(keep), len(a))


def ease(a, seconds=.05):
    a = a.copy()
    n = min(len(a), int(seconds * SR))
    a[-n:] *= np.linspace(1, 0, n)
    a[:32] *= np.linspace(0, 1, 32)
    return a


def mix(*parts):
    """(sound, gain, when) each."""
    out = np.zeros(max(int(t * SR) + len(a) for a, g, t in parts))
    for a, g, t in parts:
        i = int(t * SR)
        out[i:i + len(a)] += a / max(1e-9, np.abs(a).max()) * g
    return out


def tone(seconds, partials):
    t = np.arange(int(seconds * SR)) / SR
    return sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, g, d in partials)


def creak(seconds, start, end, rough=.25, body=(210, 480, 1150)):
    """Wood slipping and catching: a click for every slip, heard through the trunk."""
    n = int(seconds * SR)
    out = np.zeros(n)
    t = 0.0
    while t < seconds:
        x = t / seconds
        out[int(t * SR)] = (.5 + .5 * rng.random()) * np.sin(np.pi * min(1, x * 1.05)) ** .6
        t += 1 / (start + (end - start) * x) * (1 + rough * rng.standard_normal() * .5) + 1e-4
    ring = tone(.09, [(f, 1 / (k + 1), 45 + 25 * k) for k, f in enumerate(body)])
    return np.convolve(out, ring)[:n]


def rustle(seconds, low=1800, high=7500):
    n = int(seconds * SR)
    a = band(rng.standard_normal(n), low, high)
    t = np.arange(n) / SR
    gust = .55 + .45 * np.sin(2 * np.pi * 2.3 * t + 1) * np.sin(2 * np.pi * 7.1 * t)
    return a * gust * np.sin(np.pi * np.minimum(1, t / seconds)) ** .7


def thump(seconds=.5, f=58):
    t = np.arange(int(seconds * SR)) / SR
    return np.sin(2 * np.pi * (f * t + 22 * (1 - np.exp(-t * 18)) / 18)) * np.exp(-t * 7)


def write(name, a, peak):
    a = ease(a, min(.2, len(a) / SR * .3))
    a = a / np.abs(a).max() * 10 ** (peak / 20)
    path = OUT / ("felling_%s.ogg" % name)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "3", str(path)], input=a.astype("<f4").tobytes(), check=True)
    print("%-9s %.2f s  %6d bytes  rms %.1f dB" % (name, len(a) / SR, path.stat().st_size, 20 * np.log10(np.sqrt((a * a).mean()))))


def main():
    pack = zipfile.ZipFile(io.BytesIO(fetch("sfx_breaking_and_falling.zip")))
    files = {Path(n).stem.replace("bfh1_", ""): n for n in pack.namelist()}
    take = lambda name, speed=1.0: decode(pack.read(files[name]), speed)
    fall = decode(fetch("chop-tree-fall.ogg"))
    crash = fall[int(.9 * SR):]
    hit = [take("wood_hit_0%d" % i) for i in (1, 2, 3)]
    snap = [take("wood_breaking_0%d" % i) for i in (1, 2, 3, 4)]

    write("chop", mix((hit[0], .9, 0), (snap[0][:int(.3 * SR)], .45, .02), (thump(.25, 95), .5, 0)), -5)
    write("glance", mix((band(hit[1], 700, 9000), .8, 0)), -13)
    write("thud", mix((band(hit[2], 40, 700), .9, 0), (thump(.2, 110), .5, 0)), -10)
    write("stuck", mix((band(hit[2], 40, 900), .9, 0), (creak(.5, 70, 24), .45, .06)), -9)
    write("ring", mix((hit[1][:int(.05 * SR)], .35, 0), (tone(.8, [(318, 1, 7), (742, .6, 11), (1290, .35, 16)]), .9, 0)), -9)
    write("hollow", mix((band(hit[2], 40, 500)[:int(.12 * SR)], .5, 0), (tone(.4, [(104, 1, 13), (187, .5, 18)]), .9, 0)), -7)
    write("tick", mix((band(snap[1][:int(.09 * SR)], 500, 9000), .9, 0), (band(snap[2][:int(.05 * SR)], 500, 9000), .5, .21)), -10)
    write("creak", creak(1.3, 26, 62), -8)
    write("shiver", mix((creak(1.5, 40, 95), .5, 0), (rustle(1.8), .6, .1)), -8)
    groan = [(creak(3.3, 22, 130, .3), .75, 0), (rustle(3.0, 1200, 6000), .3, .6)]
    groan += [(snap[i % 4][:int(.25 * SR)], .25 + .1 * i, t) for i, t in enumerate((.35, 1.2, 1.9, 2.35, 2.7, 2.9))]
    write("groan", mix(*groan), -4)
    slow = np.interp(np.arange(0, len(crash) - 1, .78), np.arange(len(crash)), crash)
    write("crash", mix((slow, .9, 0), (thump(1.1, 44), .9, .02), (take("wood_falling_01", .8), .5, .1), (rustle(2.4, 900, 6500), .4, .05), (thump(.5, 62), .35, .48)), -1.5)
    write("cleave", mix((hit[0], .7, 0), (snap[2], .8, .05)), -7)
    write("crack", mix((snap[3][:int(.35 * SR)], .8, 0), (creak(.35, 90, 40), .3, .03)), -11)


main()
