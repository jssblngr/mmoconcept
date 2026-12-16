"""Tiling surface detail for character materials. NumPy only, deterministic.

Writes one 256 x 256 RGBA PNG. Each channel is a height field that tiles:
  R  wool    : a soft 2/2 twill with fibre noise and a little felting
  G  linen   : plain weave with uneven, slubbed threads
  B  leather : pebbled grain broken by fine creases
  A  wear    : large, soft blotches for uneven dye, wear and dirt

game/art/character.gdshader samples it in the bind pose (so it never slides on
the cloth), shades albedo with it and bends the normal with its slope.

    python3 tools/fabric.py game/art/character/fabric.png
"""

import struct
import sys
import zlib
from pathlib import Path

import numpy as np

N = 256
rng = np.random.default_rng(1307)
y, x = np.mgrid[0:N, 0:N] / N          # 0..1, tiles at 1


def periodic_noise(scale, power=2.0):
    """Tileable noise: white noise filtered in the Fourier domain."""
    f = np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None, :] ** 2
    f = np.sqrt(f) * N
    spectrum = np.fft.fft2(rng.normal(size=(N, N)))
    spectrum *= np.exp(-(f / scale) ** power)
    spectrum[0, 0] = 0
    out = np.real(np.fft.ifft2(spectrum))
    return (out - out.min()) / (out.max() - out.min())


def norm(a):
    return (a - a.min()) / (a.max() - a.min())


def wool():
    period = 32                                     # twill ribs across the tile
    rib = .5 + .5 * np.cos(2 * np.pi * (x + y) * period)
    fibre = periodic_noise(60, 1.5)
    felt = periodic_noise(10)
    return norm(.45 * rib ** 1.5 + .35 * fibre + .25 * felt)


def linen():
    threads = 64                                    # a power of two: mips average cleanly
    u, v = x * threads, y * threads
    # Each thread wanders in thickness: slubs.
    warp_w = .55 + .35 * periodic_noise(8)[0][np.newaxis, :].repeat(N, 0)
    weft_w = .55 + .35 * periodic_noise(8)[:, 0][:, np.newaxis].repeat(N, 1)
    warp = np.clip(1 - np.abs(np.cos(np.pi * u)) / warp_w, 0, 1)
    weft = np.clip(1 - np.abs(np.cos(np.pi * v)) / weft_w, 0, 1)
    over = (np.floor(u) + np.floor(v)) % 2           # which thread is on top
    weave = np.where(over == 0, .6 + .4 * warp, .6 + .4 * weft) * np.maximum(warp, weft)
    return norm(weave + .25 * periodic_noise(40))


def leather():
    # Worley cells on a torus: small rounded pebbles with soft seams between them,
    # crossed by a few long creases where the hide has flexed.
    points = rng.random((520, 2))
    d1 = np.full((N, N), 9.0)
    d2 = np.full((N, N), 9.0)
    for px, py in points:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
        d2 = np.where(d < d1, d1, np.minimum(d2, d))
        d1 = np.minimum(d1, d)
    pebble = 1 - np.exp(-(d2 - d1) * 90)
    lines = np.abs(np.sin(np.pi * (x * 2 + y + 1.5 * periodic_noise(3))))
    crease = 1 - .45 * np.clip(1 - lines / .06, 0, 1)
    return norm(.7 * pebble * crease + .3 * periodic_noise(24))


def wear():
    return norm(periodic_noise(4) + .4 * periodic_noise(9))


def write_png(path, rgba):
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[r].tobytes() for r in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "game/art/character/fabric.png")
    image = np.stack([wool(), linen(), leather(), wear()], -1)
    write_png(out, (image * 255 + .5).astype(np.uint8))
    print(out)
