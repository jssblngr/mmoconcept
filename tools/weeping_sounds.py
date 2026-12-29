#!/usr/bin/env python3
"""A sorry, weeping (tall_tales.gd): game/audio/weather/weep_1..4.ogg.

    python3 tools/weeping_sounds.py

Made here, with no recording behind it. A small animal's voice with its mouth shut: four
short breaths going down, each a bit fainter, and a sniff. It should be heard as somebody
who would rather not be heard. No sob is as loud as speech, none falls lower than a voice
does, and nothing in it is a baby or a joke. Needs NumPy and ffmpeg with libvorbis.
"""
import subprocess
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent/"game"/"audio"/"weather"
STEP = .62            # seconds from breath to breath: beast.gd sob keeps the same time


def band(a, low, high, order=4):
    f = np.fft.rfftfreq(len(a), 1/SR)
    return np.fft.irfft(np.fft.rfft(a)/np.sqrt(1+(f/high)**order)/np.sqrt(1+(low/np.maximum(f, 1))**order), len(a))


def whimper(rng, high, long, strong):
    """One breath out with some voice in it."""
    n = int(SR*long)
    t = np.arange(n)/SR
    u = t/long
    # Up a little, then down and away; unsteady.
    wobble = np.cumsum(rng.normal(size=n//400+2))
    wobble = np.interp(np.arange(n), np.arange(len(wobble))*400, wobble-wobble.mean())
    f0 = high*(1+.07*np.sin(np.pi*np.clip(u*2.2, 0, 1))-.17*u**1.4+.006*wobble+.012*np.sin(2*np.pi*(6.1+rng.uniform(-.5, .5))*t)*u)
    phase = 2*np.pi*np.cumsum(f0)/SR
    voice = sum(np.sin(k*phase+rng.uniform(0, 6))*a for k, a in ((1, 1.), (2, .42), (3, .17), (4, .07), (5, .03)))
    air = band(rng.normal(size=n), 700, 2600)
    air /= np.abs(air).max()
    swell = np.sin(np.pi*np.clip(u, 0, 1)**.62)**1.5
    return (voice*(.55+.45*np.sin(np.pi*u))*.55+air*.20)*swell*strong


def sniff(rng):
    n = int(SR*.20)
    u = np.arange(n)/n
    a = band(rng.normal(size=n), 1100, 3600)
    return a/np.abs(a).max()*np.sin(np.pi*u**.8)**2*(.6+.4*np.sin(2*np.pi*31*u*.2))*.22


def make(seed):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(SR*3.6))

    def put(a, at):
        i = int(at*SR)
        out[i:i+len(a)] += a[:len(out)-i]
    high = rng.uniform(395, 440)
    for i in range(4):
        put(whimper(rng, high*(1-.045*i), rng.uniform(.34, .46)-.03*i, (1., .82, .62, .40)[i]), .03+i*STEP+rng.uniform(0, .05))
    put(sniff(rng), 2.62+rng.uniform(0, .15))
    # From under a hemlock: soft at the top, and the wood close about it.
    out = band(out, 170, 1900)
    for late, much in ((.019, .22), (.047, .14), (.088, .08)):
        k = int(late*SR)
        out[k:] += out[:-k]*much
    out *= .42/np.abs(out).max()
    out[-3000:] *= np.linspace(1, 0, 3000)
    return out


for i in range(4):
    pcm = (make(90+i)*32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0",
                    "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT/f"weep_{i+1}.ogg")], input=pcm, check=True)
print("weep_1 to 4")
