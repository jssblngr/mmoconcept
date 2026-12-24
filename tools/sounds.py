#!/usr/bin/env python3
"""Build game/audio from tools/sounds_sources.json.

Downloads each CC0 original once into a cache outside the repository, checks
its SHA-256, cuts, filters, loops and normalises it, and writes Ogg Vorbis
files plus game/audio/sounds.json (the manifest the game reads).

    python3 tools/sounds.py                     # build everything
    python3 tools/sounds.py --only=care,raise   # build just these, keep the rest
    python3 tools/sounds.py --verify            # only measure the files already built

The ember's sounds (care, raise) are synthesised here and need no download.

Needs Python 3 with NumPy and SciPy, ffmpeg with libvorbis, and 7z (p7zip)
for the .7z archives. The cache defaults to ~/.cache/mmoconcept-sounds and can
be moved with MMO_SOUND_CACHE. Nothing in the cache is committed.
"""
import hashlib, json, os, subprocess, sys, tempfile, urllib.request, zipfile
from pathlib import Path

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parent.parent
RECIPE = ROOT / "tools" / "sounds_sources.json"
OUT = ROOT / "game" / "audio"
CACHE = Path(os.environ.get("MMO_SOUND_CACHE", Path.home() / ".cache" / "mmoconcept-sounds")) / "originals"
SR = 44100
PEAK_CEILING = -1.0  # dBFS, measured on 4x oversampled audio


# ------------------------------------------------------------------ sources

def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def fetch(key, src):
    CACHE.mkdir(parents=True, exist_ok=True)
    name = src["url"].rsplit("/", 1)[1].replace("%20", "_")
    path = CACHE / name
    if not path.exists():
        print("  fetching", src["url"])
        tmp = path.with_suffix(path.suffix + ".part")
        with urllib.request.urlopen(src["url"], timeout=120) as r, open(tmp, "wb") as f:
            while True:
                block = r.read(1 << 20)
                if not block:
                    break
                f.write(block)
        tmp.rename(path)
    digest = sha256(path)
    if digest != src["sha256"]:
        sys.exit("SHA-256 mismatch for %s (%s): %s" % (key, path, digest))
    return path


def member(key, archive, name):
    folder = CACHE / ("x_" + key)
    target = folder / name
    if not target.exists():
        folder.mkdir(parents=True, exist_ok=True)
        if archive.suffix == ".zip":
            with zipfile.ZipFile(archive) as z:
                z.extract(name, folder)
        else:
            subprocess.run(["7z", "x", "-y", "-o" + str(folder), str(archive), name],
                           check=True, stdout=subprocess.DEVNULL)
    return target


# ------------------------------------------------------------------ audio

def decode(path, channels):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", str(channels), "-ar", str(SR),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, channels).astype(np.float64)


def ffilter(x, filters):
    """Run an ffmpeg audio filter chain over a float array."""
    if not filters:
        return x
    ch = x.shape[1]
    proc = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-",
                           "-af", filters + ",aresample=%d" % SR, "-ac", str(ch), "-f", "f32le", "-"],
                          input=x.astype(np.float32).tobytes(), capture_output=True, check=True)
    return np.frombuffer(proc.stdout, dtype=np.float32).reshape(-1, ch).astype(np.float64)


def circular_filter(x, filters):
    """Filter a loop as if it repeated forever, so the seam stays continuous."""
    if not filters:
        return x
    n = len(x)
    y = ffilter(np.concatenate([x, x, x]), filters)
    return y[n:2 * n]


def fade(x, fade_in, fade_out):
    x = x.copy()
    a, b = int(fade_in * SR), int(fade_out * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)[:, None]
    if b:
        x[-b:] *= np.linspace(1, 0, b)[:, None]
    return x


def k_weight(x):
    # ITU-R BS.1770 pre-filter and RLB high-pass, designed for SR.
    f0, g, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = np.tan(np.pi * f0 / SR); vh = 10 ** (g / 20); vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    b1 = [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0]
    a1 = [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
    f0, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f0 / SR)
    b2 = [1, -2, 1]
    a2 = [1, 2 * (k * k - 1) / (1 + k / q + k * k), (1 - k / q + k * k) / (1 + k / q + k * k)]
    return signal.lfilter(b2, a2, signal.lfilter(b1, a1, x, axis=0), axis=0)


def blocks(x, size=0.4, hop=0.1):
    y = k_weight(x)
    n, h = int(size * SR), int(hop * SR)
    if len(y) < n:
        y = np.pad(y, ((0, n - len(y)), (0, 0)))
    power = [np.sum(np.mean(y[i:i + n] ** 2, axis=0)) for i in range(0, len(y) - n + 1, h)]
    return np.array(power)


def lufs(power):
    return -0.691 + 10 * np.log10(power + 1e-12)


def integrated(x):
    p = blocks(x)
    p = p[lufs(p) > -70]
    if not len(p):
        return -70.0
    p = p[lufs(p) > lufs(p.mean()) - 10]
    return float(lufs(p.mean()))


def momentary_max(x):
    # Short sounds: the loudest 100 ms, so footsteps and clicks compare fairly.
    return float(lufs(blocks(x, .1, .025).max()))


def true_peak(x):
    return 20 * np.log10(np.abs(signal.resample_poly(x, 4, 1, axis=0)).max() + 1e-12)


def seam(x):
    """Jump across the loop point compared with typical sample-to-sample steps."""
    d = np.abs(np.diff(x, axis=0)).max(axis=1)
    jump = np.abs(x[0] - x[-1]).max()
    return float(jump / (np.percentile(d, 99) + 1e-12))


# ------------------------------------------------------------------ recipes

def source_audio(sources, item, channels):
    key = item["source"]
    path = fetch(key, sources[key])
    if "member" in item:
        path = member(key, path, item["member"])
    return decode(path, channels)


def build_clip(sources, spec, channels):
    x = source_audio(sources, spec, channels)
    if "start" in spec:
        x = x[int(spec["start"] * SR):int(spec.get("end", len(x) / SR) * SR)]
        x = fade(x, .06, .06)
    x = ffilter(x, spec.get("filters", ""))
    return fade(x, .003, .006)


def build_loop(sources, spec, channels):
    x = source_audio(sources, spec, channels)
    a, n, c = (int(spec[k] * SR) for k in ("start", "length", "crossfade"))
    seg = x[a:a + n + c]
    t = np.linspace(0, 1, c, endpoint=False)[:, None]
    out = seg[:n].copy()
    # The loop's last sample is seg[n-1]; its first must continue as seg[n].
    out[:c] = seg[n:n + c] * np.cos(t * np.pi / 2) + seg[:c] * np.sin(t * np.pi / 2)
    return circular_filter(out, spec.get("filters", ""))


def build_sequence(sources, spec, channels):
    n = int(spec["length"] * SR)
    wrap = spec.get("wrap", True)
    buf = np.zeros((n * 3, channels))
    for item in spec["items"]:
        x = ffilter(source_audio(sources, item, 1), item.get("filters", ""))
        x = fade(x, .002, .01) * 10 ** (item.get("gain_db", 0) / 20)
        if channels == 2:
            p = (item.get("pan", 0) + 1) * np.pi / 4
            x = np.concatenate([x * np.cos(p), x * np.sin(p)], axis=1)
        at = int(item["at"] * SR)
        buf[at:at + len(x)] += x[:len(buf) - at]
    if wrap:
        out = buf[:n] + buf[n:2 * n] + buf[2 * n:]
        return circular_filter(out, spec.get("filters", ""))
    return ffilter(buf[:n], spec.get("filters", ""))


def glide(points, t):
    """Ease between [second, value] points; flat before the first and after the last."""
    y = np.full(len(t), float(points[0][1]))
    for (a, v), (b, w) in zip(points, points[1:]):
        k = np.clip((t - a) / (b - a), 0, 1)
        y += (w - v) * (1 - np.cos(np.pi * k)) / 2
    return y


def build_moonstone(sources, spec, channels):
    """The voice of a Healer's ember (a moonstone until 0.62), made from nothing but sines.

    Three detuned, hollow hums at a low root run through a low-pass that opens
    and closes once per wub. Over them, far back in a long echo, ghost voices
    drift between two notes a semitone apart. With "wrap" every part fits the
    length a whole number of times, so the loop has no seam.
    """
    n, wrap = int(spec["length"] * SR), spec["wrap"]
    t = np.arange(n) / SR
    rng = np.random.default_rng(spec["seed"])

    def turn(freq):
        # Phase in radians of a (gliding) pitch; whole cycles when looping.
        total = freq.sum() / SR
        fit = round(total) / total if wrap else 1.0
        return 2 * np.pi * fit * (np.cumsum(freq) - freq) / SR

    # One wub per beat: it starts shut, opens quickly and closes slowly.
    beat = (t * spec["wubs"] / spec["length"]) % 1.0
    wub = ((1 - np.cos(2 * np.pi * beat ** spec["lean"])) / 2) ** spec["sharp"]
    shut, wide = glide(spec["shut"], t), glide(spec["open"], t)
    cutoff = shut * (wide / shut) ** wub

    root = spec["root"] * 2 ** (glide(spec["pitch"], t) / 12)
    hum = np.zeros(n)
    for detune, weight in spec["detune"]:
        phase, start = turn(root + detune), rng.random() * 2 * np.pi
        for k in range(1, spec["harmonics"] + 1):
            level = weight * (1.0 if k % 2 or k == 2 else spec["even"]) / k
            r = k * root / cutoff
            level = level / np.sqrt((1 - r * r) ** 2 + (r / spec["resonance"]) ** 2)
            hum += level * np.sin(k * (phase + start))
    hum *= spec["floor"] + (1 - spec["floor"]) * wub
    # Gentle overdrive: gives small speakers overtones to hear the low root by.
    hum = np.tanh(spec["drive"] * hum / np.abs(hum).max()) / np.tanh(spec["drive"])

    ghosts = np.zeros(n)
    for g in spec["ghosts"]:
        note = root * 2 ** ((g["semitones"] + glide(g["drift"], t)) / 12)
        shiver = .12 * np.sin(2 * np.pi * round(g["shiver"] * spec["length"]) / spec["length"] * t)
        voice = np.sin(turn(note * 2 ** (shiver / 12)) + rng.random() * 2 * np.pi)
        ghosts += 10 ** (g["gain_db"] / 20) * glide(g["swell"], t) * voice

    # The echo: decaying noise, darkened. Looping, its tail wraps round too.
    size = n if wrap else n + int(spec["echo"] * SR)
    m = min(size, int(spec["echo"] * SR))
    tail = rng.standard_normal(m) * 10 ** (-3 * np.arange(m) / m) * np.minimum(1, np.arange(m) / (.03 * SR))
    tail = signal.sosfilt(signal.butter(2, [120, 1600], "bandpass", fs=SR, output="sos"), tail)
    tail /= np.sqrt(np.sum(tail ** 2))
    wet = np.fft.irfft(np.fft.rfft(spec["hum_echo"] * hum + ghosts, size) * np.fft.rfft(tail, size), size)[:n]
    out = (hum + .25 * ghosts + wet) * glide(spec["level"], t)
    return np.repeat(out[:, None], channels, axis=1)


def normalise(x, sound):
    measure = integrated if sound["loudness"] == "integrated" else momentary_max
    gain = sound["target_lufs"] - measure(x)
    y = x * 10 ** (gain / 20)
    over = true_peak(y) - PEAK_CEILING
    if over > 0:
        y *= 10 ** (-over / 20)
    return y, max(0.0, over)


def encode(x, path):
    with tempfile.NamedTemporaryFile(suffix=".f32") as tmp:
        tmp.write(x.astype(np.float32).tobytes())
        tmp.flush()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[1]),
                        "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], check=True)


def measure(sound, path):
    x = decode(path, sound["channels"])
    row = {"file": path.name, "seconds": round(len(x) / SR, 3), "peak_dbtp": round(true_peak(x), 2),
           "integrated_lufs": round(integrated(x), 1), "momentary_max_lufs": round(momentary_max(x), 1),
           "bytes": path.stat().st_size}
    if sound["loop"]:
        row["seam_ratio"] = round(seam(x), 2)
    return row


def main():
    recipe = json.loads(RECIPE.read_text())
    sources = recipe["sources"]
    verify = "--verify" in sys.argv
    only = [i for a in sys.argv if a.startswith("--only=") for i in a[7:].split(",")]
    unknown = set(only) - {s["id"] for s in recipe["sounds"]}
    if unknown:
        sys.exit("No such sound: %s" % ", ".join(sorted(unknown)))
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = {"about": "Generated by tools/sounds.py from tools/sounds_sources.json. Do not edit by hand.",
                "sounds": []}
    report = []
    for sound in recipe["sounds"]:
        files, used = [], []
        print(sound["id"])
        for i, spec in enumerate(sound["files"]):
            name = "%s_%d.ogg" % (sound["id"], i + 1) if len(sound["files"]) > 1 else sound["id"] + ".ogg"
            path = OUT / name
            if not verify and (not only or sound["id"] in only):
                build = {"clip": build_clip, "loop": build_loop, "sequence": build_sequence,
                         "moonstone": build_moonstone}[spec["type"]]
                x, trimmed = normalise(build(sources, spec, sound["channels"]), sound)
                if trimmed:
                    print("    %s: lowered %.1f dB to keep peaks under %.0f dBTP" % (name, trimmed, PEAK_CEILING))
                encode(x, path)
            files.append("res://audio/" + name)
            used += [spec["source"]] if "source" in spec else [it["source"] for it in spec.get("items", [])]
            report.append(dict(id=sound["id"], **measure(sound, path)))
        provenance = []
        for key in dict.fromkeys(used):
            s = sources[key]
            provenance.append({"source": key, "title": s["title"], "author": s["author"], "page": s["page"],
                               "url": s["url"], "licence": s["licence"], "sha256": s["sha256"],
                               "fetched": s.get("fetched", recipe["fetched"])})
        if not provenance:
            provenance.append({"source": "synthesised", "title": "Synthesised for this game",
                               "author": "tools/sounds.py", "licence": "original work, no outside recording"})
        manifest["sounds"].append({
            "id": sound["id"], "kind": sound["kind"], "loop": sound["loop"], "volume_db": sound["volume_db"],
            "pitch_semitones": sound["pitch"], "describe": sound["describe"], "files": files,
            "provenance": provenance, "changes": sound["changes"]})
    if not verify:
        (OUT / "sounds.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
    total = sum(p.stat().st_size for p in OUT.glob("*.ogg"))
    print("\n%-16s %-22s %7s %8s %6s %6s %8s" % ("id", "file", "sec", "dBTP", "LUFS-I", "M-max", "seam"))
    for r in report:
        print("%-16s %-22s %7.2f %8.2f %6.1f %6.1f %8s" % (r["id"], r["file"], r["seconds"], r["peak_dbtp"],
              r["integrated_lufs"], r["momentary_max_lufs"], r.get("seam_ratio", "")))
    print("\n%d Ogg files, %.2f MB" % (len(report), total / 1e6))
    clipped = [r for r in report if r["peak_dbtp"] > -0.5]
    if clipped:
        sys.exit("Peaks above -0.5 dBTP: %s" % ", ".join(r["file"] for r in clipped))


if __name__ == "__main__":
    main()
