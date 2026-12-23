#!/usr/bin/env python3
"""The forge's sounds, made from nothing (docs/crafting/forge.md).

python3 tools/forge_sounds.py        needs numpy and ffmpeg
Original work for this game: no recording is used. Written to game/making/forge/.
"""
import subprocess, sys
from pathlib import Path
import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent/"game/making/forge"
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(round(seconds*RATE))/RATE


def band(x, low, high):
    """Keep what lies between two frequencies, with soft shoulders."""
    f = np.fft.rfftfreq(len(x), 1/RATE)
    gain = 1/(1+(low/np.maximum(f, 1))**4)/(1+(f/high)**4)
    return np.fft.irfft(np.fft.rfft(x)*gain, len(x))


def noise(seconds, low, high):
    x = band(rng.standard_normal(round(seconds*RATE)), low, high)
    return x/np.abs(x).max()


def ring(seconds, partials):
    """An anvil is a bell that doesn't want to be one: a few unrelated notes."""
    s = t(seconds)
    return sum(a*np.sin(2*np.pi*f*s+rng.random()*6)*np.exp(-s/d) for f, a, d in partials)


def start(x, seconds=.0012):
    n = int(seconds*RATE)
    x[:n] *= np.linspace(0, 1, n)
    return x


def end(x, seconds=.03):
    n = int(seconds*RATE)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(name, x, peak, tail=.03):
    if tail:
        x = end(x, tail)
    x = x*(10**(peak/20)/np.abs(x).max())
    raw = (np.clip(x, -1, 1)*32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT/(name+".ogg"))], input=raw, check=True)
    print("%-14s %.2f s  peak %.0f dB" % (name, len(x)/RATE, peak))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    s = t(1.1)
    # A full blow: a thump through the block, soft metal giving, then the ring.
    blow = 1.1*np.sin(2*np.pi*(62+70*np.exp(-s/.02))*s)*np.exp(-s/.07)
    blow += .5*noise(1.1, 300, 2600)*np.exp(-s/.018)
    blow += ring(1.1, [(612, .30, .22), (1488, .26, .30), (2391, .16, .24), (3710, .07, .12)])
    save("blow", start(blow), -5)
    # A light one: hardly any thump, a clean small bell.
    s = t(.8)
    tap = .25*np.sin(2*np.pi*190*s)*np.exp(-s/.03)+.22*noise(.8, 1500, 7000)*np.exp(-s/.006)
    tap += ring(.8, [(1488, .20, .16), (2391, .34, .26), (3710, .20, .16), (5240, .08, .08)])
    save("tap", start(tap), -10)
    # Cold iron: it jars. A hard clank with nothing after it.
    s = t(.5)
    dull = .8*np.sin(2*np.pi*140*s)*np.exp(-s/.035)+.7*noise(.5, 700, 3200)*np.exp(-s/.014)
    dull += ring(.5, [(873, .5, .045), (931, .5, .05), (2010, .25, .03)])
    save("dull", start(dull), -7)
    # It gives way: a snap, and two small pieces of it.
    s = t(.6)
    crack = noise(.6, 1200, 9000)*np.exp(-s/.008)
    for late, loud in [(.055, .5), (.13, .3)]:
        n = int(late*RATE)
        crack[n:] += loud*(noise(.6, 2500, 11000)*np.exp(-s/.005))[:len(s)-n]
    crack += ring(.6, [(431, .4, .06), (1130, .3, .05)])
    save("crack", start(crack, .0003), -5)
    # The quench. All three plunge the same way, and only then tell.
    s = t(2.6)
    plunge = .7*np.sin(2*np.pi*(150-60*s)*s)*np.exp(-s/.09)
    roar = noise(2.6, 900, 7000)*(1-np.exp(-s/.03))*np.exp(-s/.75)
    boil = noise(2.6, 180, 700)*(.6+.4*np.sin(2*np.pi*13*s+3*np.sin(2*np.pi*3.1*s)))*np.exp(-s/.6)
    sing = ring(2.6, [(987, .20, 1.3), (1481, .15, 1.1), (1975, .07, .8)])*np.clip((s-.55)/.5, 0, 1)
    save("quench_good", start(plunge+roar+.5*boil+1.5*sing), -7)
    # Too hot: it screams, and ticks as it pulls itself about.
    scream = noise(2.6, 3200, 12000)*(1-np.exp(-s/.01))*np.exp(-s/.95)*(.7+.3*np.sin(2*np.pi*31*s))
    hot = plunge+1.2*scream+.3*boil
    for late in [.62, .95, 1.12, 1.6]:
        n = int(late*RATE)
        hot[n:] += (.8*noise(2.6, 2500, 9000)*np.exp(-s/.004)+ring(2.6, [(2790, .35, .05)]))[:len(s)-n]
    save("quench_hot", start(hot), -6)
    # Too cold: it only sinks and bubbles.
    s = t(1.6)
    cold = .7*np.sin(2*np.pi*(150-60*s)*s)*np.exp(-s/.09)+.18*noise(1.6, 900, 4000)*np.exp(-s/.12)
    for late in [.22, .36, .47, .66, .92]:
        n = int(late*RATE)
        f = 210+rng.random()*160
        cold[n:] += (.35*np.sin(2*np.pi*(f+f*1.6*s)*s)*np.exp(-s/.045))[:len(s)-n]
    save("quench_cold", start(cold), -12)
    # The fire, to go round and round: its end runs into its own beginning.
    long, lap = 5.0, .6
    fire = .8*noise(long+lap, 60, 420)+.12*noise(long+lap, 1500, 6000)
    s = t(long+lap)
    fire *= .8+.2*np.sin(2*np.pi*.6*s)
    for i in range(38):
        n = int(rng.random()*(long+lap-.05)*RATE)
        snap = noise(.04, 900, 8000)*np.exp(-t(.04)/.004)*rng.uniform(.1, .5)
        fire[n:n+len(snap)] += snap
    n = round(lap*RATE)
    fade = np.linspace(0, 1, n)
    loop = fire[:round(long*RATE)].copy()
    loop[:n] = loop[:n]*np.sqrt(fade)+fire[round(long*RATE):round(long*RATE)+n]*np.sqrt(1-fade)
    save("fire", loop, -12, tail=0)
    # One breath of the bellows.
    s = t(.9)
    breath = noise(.9, 250, 1700)*np.sin(np.pi*np.clip(s/.8, 0, 1))**1.5
    save("breath", breath, -14)


if __name__ == "__main__":
    sys.exit(main())
