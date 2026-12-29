#!/usr/bin/env python3
"""The voices of the Upper Lakes, into game/audio/weather (soundscape.gd):

    loon_wail_1..3, loon_laugh_1..2     a loon by night, over the water
    loon_wail_far_1..3, loon_laugh_far_1..2   the same from the next lake
    slap_1..2                           a beaver's tail on the water
    jay_1..3                            a camp jay, to itself

    python3 tools/lake_sounds.py

Made here from sines, noise and an echo, with no recording behind it. A loon's
wail is two or three long notes with hardly an overtone in them, and it breaks
from one to the next as a boy's voice breaks. What makes it a lake is what comes
back from the far shore. Needs NumPy and ffmpeg with libvorbis.
"""
import subprocess
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent/"game"/"audio"/"weather"


def curve(points, n):
    """Pitch or loudness through [seconds, value] points, eased between them."""
    t = np.arange(n)/SR
    out = np.full(n, float(points[-1][1]))
    for (a, x), (b, y) in zip(points, points[1:]):
        m = (t >= a) & (t < b)
        w = (t[m]-a)/(b-a)
        out[m] = x+(y-x)*w*w*(3-2*w)
    out[t < points[0][0]] = points[0][1]
    return out


def slow(rng, n, rate):
    """A wandering line, about -1 to 1, that turns so many times a second."""
    k = max(4, int(n/SR*rate)+3)
    return np.interp(np.arange(n)/SR*rate, np.arange(k), rng.normal(size=k)*.5)


def low(a, hz, order=2):
    f = np.fft.rfftfreq(len(a), 1/SR)
    return np.fft.irfft(np.fft.rfft(a)/np.sqrt(1+(f/hz)**(2*order)), len(a))


def high(a, hz, order=2):
    f = np.fft.rfftfreq(len(a), 1/SR)
    return np.fft.irfft(np.fft.rfft(a)/np.sqrt(1+(hz/np.maximum(f, 1))**(2*order)), len(a))


def voice(rng, pitch, loud, breath=.05):
    """One throat: a flute with a little reed in it when it is loud."""
    n = len(pitch)
    pitch = pitch*(1+.0035*slow(rng, n, 7)+.0025*np.sin(2*np.pi*5.4*np.arange(n)/SR+rng.uniform(0, 6)))
    phase = 2*np.pi*np.cumsum(pitch)/SR
    hard = np.clip(loud, 0, 1)**1.6
    tone = np.sin(phase)+(.05+.13*hard)*np.sin(2*phase+.4)+.055*hard*np.sin(3*phase+1.1)+.018*hard*np.sin(4*phase)
    air = high(low(rng.normal(size=n), 2600), 700)
    return (tone+breath*air/np.abs(air).max()*2)*loud*(1+.05*slow(rng, n, 11))


def wail(rng, high_note, last):
    """oo-OOOO-ooo. last: whether it falls again at the end, or stays up."""
    a, b, c = high_note*rng.uniform(.60, .64), high_note, high_note*rng.uniform(.74, .79)
    p = [[0, a*.93], [.16, a], [.50, a*1.03], [.55, b*.97], [.80, b], [1.42, b*1.015]]
    l = [[0, 0], [.13, .42], [.44, .55], [.525, .34], [.62, .95], [1.15, 1.0], [1.44, .72]]
    if last:
        p += [[1.50, c*1.02], [2.05, c], [2.45, c*.90]]
        l += [[1.49, .42], [1.60, .62], [2.0, .46], [2.48, 0]]
    else:
        p += [[1.95, b*.95]]
        l += [[1.98, 0]]
    n = int(SR*(l[-1][0]+.02))
    return voice(rng, curve(p, n), curve(l, n))


def laugh(rng, top):
    """The mad one: a wavering run, up and over."""
    n = int(SR*rng.uniform(1.25, 1.5))
    t = np.arange(n)/SR
    rate = rng.uniform(8.2, 9.2)
    beat = .5+.5*np.sin(2*np.pi*rate*t-1.2)
    arc = np.sin(np.pi*np.clip(t/t[-1], 0, 1)**.8)
    pitch = top*(.70+.13*arc+.17*beat**1.4)
    return voice(rng, pitch, (.16+.84*beat**1.2)*arc**.6, .04)


def shore(rng, a, far):
    """Over water: the sound, the far bank a little later, and the woods after that."""
    n = len(a)+int(SR*2.6)
    out = np.zeros(n)
    out[:len(a)] = a*(.55 if far else 1.0)
    for late, much in ((.38, .16), (.61, .20), (.97, .12), (1.36, .06)):
        k = int(SR*(late+rng.uniform(-.03, .03)))
        back = low(a, 1500 if far else 2100)*much*(1.35 if far else 1.0)
        out[k:k+len(a)] += back[:n-k]
    m = int(SR*2.4)
    tail = low(rng.normal(size=m), 1900)*np.exp(-np.arange(m)/SR*(1.9 if far else 2.4))*np.minimum(1, np.arange(m)/(SR*.05))
    size = len(a)+m
    wet = np.fft.irfft(np.fft.rfft(a, size)*np.fft.rfft(tail, size), size)[:n]
    wet = np.pad(wet, (0, n-len(wet)))
    out += wet/np.abs(wet).max()*(.42 if far else .17)*np.abs(a).max()
    out = high(low(out, 1900 if far else 5200, 1), 250)
    return finish(out, .5)


def finish(a, top):
    a = a*top/np.abs(a).max()
    a[-4000:] *= np.linspace(1, 0, 4000)
    return a


def slap(rng):
    """The flat of a tail: a crack, the hollow it makes, and the water coming down."""
    n = int(SR*1.3)
    t = np.arange(n)/SR
    crack = high(rng.normal(size=n), 900)*np.exp(-t*85)
    hollow = np.sin(2*np.pi*np.cumsum(62+95*np.exp(-t*24))/SR)*np.exp(-t*15)*1.5
    body = low(rng.normal(size=n), 900)*np.exp(-t*26)*2.2
    spray = high(low(rng.normal(size=n), 5200), 1100)*np.minimum(1, t/.05)*np.exp(-t*6.0)*.20
    drops = np.zeros(n)
    for _ in range(26):
        i = int(SR*(.12+rng.exponential(.22)))
        k = int(SR*.035)
        if i+k < n:
            u = np.arange(k)/SR
            drops[i:i+k] += np.sin(2*np.pi*(rng.uniform(700, 1700)*u+9000*u*u))*np.exp(-u*110)*rng.uniform(.05, .22)
    out = crack*.55+hollow+body+spray+drops
    k = int(SR*.31)
    out[k:] += low(out, 1500)[:-k]*.12
    return finish(low(out, 7000), .6)


def jay(rng, which):
    """Soft: two falling whistles, a chuckle, or one asking."""
    if which == 0:
        p, l = [[0, 2500], [.10, 2750], [.26, 2050], [.33, 2050], [.40, 2450], [.62, 1750]], [[0, 0], [.05, .8], [.22, .6], [.29, 0], [.34, 0], [.40, .7], [.58, .3], [.64, 0]]
    elif which == 1:
        p, l = [[0, 1500], [.05, 1900], [.10, 1500], [.15, 1500], [.20, 2000], [.25, 1500], [.31, 1500], [.36, 1850], [.42, 1400]], \
            [[0, 0], [.03, .8], [.09, 0], [.14, 0], [.18, .9], [.24, 0], [.30, 0], [.34, .7], [.42, 0]]
    else:
        p, l = [[0, 1800], [.12, 2000], [.30, 2850]], [[0, 0], [.08, .6], [.22, .8], [.32, 0]]
    n = int(SR*(l[-1][0]+.25))
    a = voice(rng, curve(p, n), curve(l, n), .10)
    k = int(SR*.09)
    a[k:] += low(a, 2500)[:-k]*.10
    return finish(high(a, 500), .42)


def write(name, a):
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0",
                    "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT/f"{name}.ogg")],
                   input=(np.clip(a, -1, 1)*32767).astype("<i2").tobytes(), check=True)
    print(f"{name:18s} {len(a)/SR:4.1f} s")


if __name__ == "__main__":
    for i, (note, last) in enumerate([(1080, True), (1150, False), (1000, True)]):
        call = wail(np.random.default_rng(70+i), note, last)
        for far in (False, True):
            write(f"loon_wail{'_far' if far else ''}_{i+1}", shore(np.random.default_rng(80+i), call, far))
    for i, top in enumerate((1420, 1300)):
        call = laugh(np.random.default_rng(75+i), top)
        for far in (False, True):
            write(f"loon_laugh{'_far' if far else ''}_{i+1}", shore(np.random.default_rng(85+i), call, far))
    for i in range(2):
        write(f"slap_{i+1}", slap(np.random.default_rng(90+i)))
    for i in range(3):
        write(f"jay_{i+1}", jay(np.random.default_rng(95+i), i))
