#!/usr/bin/env python3
"""Something on bark, above you: game/audio/weather/patter_1..3.ogg (shun.gd PATTER).

    python3 tools/bark_sounds.py

Made here from noise and damped tones, with no recording behind it. Many dry
fingertips on hollow wood, uneven, in little runs with a stop between, and a flake
of bark coming loose. Needs NumPy and ffmpeg with libvorbis.
"""
import subprocess
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent/"game"/"audio"/"weather"


def tap(rng, hard):
    """One fingertip: a dry click, and the trunk answering low."""
    n = int(SR*.09)
    t = np.arange(n)/SR
    click = rng.normal(size=n)*np.exp(-t*rng.uniform(500, 900))
    body = sum(np.sin(2*np.pi*f*t+rng.uniform(0, 6))*np.exp(-t*d)*a for f, d, a in
               ((rng.uniform(260, 330), 75, .55), (rng.uniform(620, 800), 130, .35), (rng.uniform(1500, 1900), 260, .18)))
    return (click*.45+body)*hard


def flake(rng):
    n = int(SR*.30)
    t = np.arange(n)/SR
    a = rng.normal(size=n)
    a = a-np.convolve(a, np.ones(9)/9, "same")            # only what is dry in it
    grain = (rng.random(n) < .012).astype(float)
    grain = np.convolve(grain, np.exp(-np.arange(200)/40), "same")
    return a*grain*np.sin(np.pi*t/t[-1])**2*.30


def make(seed):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(SR*2.7))

    def put(a, at):
        i = int(at*SR)
        a = a[:len(out)-i]
        out[i:i+len(a)] += a
    at = .05
    for run in range(3):
        for _ in range(rng.integers(5, 10)):
            put(tap(rng, rng.uniform(.25, 1.)*(1.-.12*run)), at)
            at += rng.uniform(.035, .11)
        at += rng.uniform(.22, .48)
        if at > 2.2:
            break
    put(flake(rng), rng.uniform(1.0, 1.9))
    # From above and a little way off: the top is gone, and the wood gives a short echo.
    f = np.fft.rfftfreq(len(out), 1/SR)
    out = np.fft.irfft(np.fft.rfft(out)/np.sqrt(1+(f/4200)**4)/np.sqrt(1+(120/np.maximum(f, 1))**4), len(out))
    for late, much in ((.041, .30), (.073, .20), (.128, .11)):
        k = int(late*SR)
        out[k:] += out[:-k]*much
    out *= .5/np.abs(out).max()
    out[-3000:] *= np.linspace(1, 0, 3000)
    return out


for i in range(3):
    pcm = (make(40+i)*32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0",
                    "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT/f"patter_{i+1}.ogg")], input=pcm, check=True)
print("patter_1 to patter_3")
