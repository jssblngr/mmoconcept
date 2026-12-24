#!/usr/bin/env python3
"""Build the steps in a puddle, game/audio/weather/step_wet_*.ogg.

    python3 tools/puddle_sounds.py          the light kit, which the game uses
    python3 tools/puddle_sounds.py full     or another: light, full or deep

Real splashes, cut into single footsteps. Three sets made from noise came
before: a slap that did not splash, one that played a tune, and one that sounded
like snow. Water swells and then spatters unevenly, and noise does neither.

One CC0 download from OpenGameArt, checked by SHA-256 and kept outside the
repository: "40 CC0 water / splash / slime SFX" by rubberduck,
https://opengameart.org/content/40-cc0-water-splash-slime-sfx. docs/sound.md
records the source. Needs NumPy and ffmpeg with libvorbis.
"""
import hashlib, io, os, subprocess, sys, urllib.request, zipfile
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent / "game" / "audio" / "weather"
CACHE = Path(os.environ.get("MMO_SOUND_CACHE", Path.home() / ".cache" / "mmoconcept-sounds")) / "originals"
NAME = "water-splash-slime-sfx.zip"
URL = "https://opengameart.org/sites/default/files/" + NAME
SHA = "7cd39abb49d4362a37ba18dc0e454c7dc1d08029d4e5b683149046bc237b2eba"
LOUD = -14.0        # dB, the loudest tenth of a second of every step

# lowest and highest pitch kept, then each step: which splash, where it begins,
# seconds, semitones. "on" is where the water first stirs, "lead" just ahead of
# the second and larger of two splashes, "slap" the slap itself.
KITS = {
    "light": (250, 8500, [(12, "slap", .42, 0), (14, "slap", .42, 0), (5, "slap", .42, -1),
                          (12, "slap", .42, -2.5), (14, "slap", .42, 2), (5, "slap", .42, 2)]),
    "full": (170, 7000, [(13, "on", .56, 0), (8, "lead", .54, 0), (2, "on", .56, 0),
                         (13, "on", .58, -2), (8, "lead", .56, -2), (2, "on", .54, 1.5)]),
    "deep": (120, 4200, [(13, "on", .66, -5), (8, "lead", .62, -5), (2, "on", .66, -4),
                         (13, "on", .68, -7), (8, "lead", .64, -7), (2, "on", .68, -6)]),
}


def fetch():
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / NAME
    if not path.exists():
        with urllib.request.urlopen(URL, timeout=120) as r:
            path.write_bytes(r.read())
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != SHA:
        sys.exit("SHA-256 mismatch for " + str(path))
    return zipfile.ZipFile(io.BytesIO(data))


def decode(data):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(SR), "-f", "f32le", "pipe:1"], input=data, stdout=subprocess.PIPE, check=True)
    return np.frombuffer(p.stdout, "<f4").astype(float)


def level(x, seconds):
    n = int(seconds * SR)
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "same"))


def step(x, begins, long, semitones, low, high):
    x = np.interp(np.arange(0, len(x) - 1, 2 ** (semitones / 12)), np.arange(len(x)), x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    x = np.fft.irfft(np.fft.rfft(x) / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4), len(x))
    e = level(x, .01)
    at = {"on": np.argmax(e > e.max() * .12) - .008 * SR, "lead": e.argmax() - .07 * SR, "slap": e.argmax() - .022 * SR}[begins]
    n = int(long * SR)
    x = x[max(0, int(at)):][:n]
    x = np.concatenate([x, np.zeros(n - len(x))])
    a, b = int((.045 if begins == "lead" else .006) * SR), int(n * .6)
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    if begins == "slap":        # its first click is what turns to crunch
        e = level(x, .005)
        x *= np.minimum(1, np.percentile(e[e > e.max() * .05], 88) / np.maximum(e, 1e-9)) ** .6
    return x * 10 ** (LOUD / 20) / level(x, .1).max()


def main(kit):
    splashes = fetch()
    low, high, steps = KITS[kit]
    for k, (which, begins, long, semitones) in enumerate(steps):
        x = step(decode(splashes.read("splash_%02d.ogg" % which)), begins, long, semitones, low, high)
        x *= min(1, .9 / np.abs(x).max())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        "-c:a", "libvorbis", "-q:a", "4", str(OUT / ("step_wet_%d.ogg" % (k + 1)))],
                       input=x.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "light")
