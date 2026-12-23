"""Fetches and checks the CC0 photographs the flora tools start from. What
each is, who made it and its SHA-256 are in tools/flora_sources.json. The
downloads stay in ~/.cache/mmoconcept/flora (or MMO_CACHE), out of Git.

    python tools/flora/sources.py            # download what is missing, check all
    python tools/flora/sources.py --record   # fill in the list from Poly Haven
"""
import hashlib
import json
import os
import pathlib
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
LIST = ROOT / "tools/flora_sources.json"
CACHE = pathlib.Path(os.environ.get("MMO_CACHE", pathlib.Path.home() / ".cache/mmoconcept")) / "flora"
AGENT = {"User-Agent": "Mozilla/5.0"}


def fetch(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT)) as r:
        return r.read()


def path(name):
    """The checked local copy of one source."""
    entry = json.loads(LIST.read_text())["assets"][name]
    file = CACHE / (name + ".jpg")
    if not file.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        file.write_bytes(fetch(entry["url"]))
    if hashlib.sha256(file.read_bytes()).hexdigest() != entry["sha256"]:
        raise SystemExit(f"{file} is not the recorded picture")
    return file


def record():
    data = json.loads(LIST.read_text())
    for name, entry in data["assets"].items():
        info = json.loads(fetch("https://api.polyhaven.com/info/" + name))
        files = json.loads(fetch("https://api.polyhaven.com/files/" + name))
        key = "Diffuse" if "Diffuse" in files else next(k for k in files if "diff" in k.lower())
        pick = files[key]["1k"]["jpg"]
        body = fetch(pick["url"])
        entry.update(name=info["name"], authors=sorted(info["authors"]), page="https://polyhaven.com/a/" + name,
                     licence="CC0 1.0", url=pick["url"], size=len(body), sha256=hashlib.sha256(body).hexdigest())
    LIST.write_text(json.dumps(data, indent=1) + "\n")


if __name__ == "__main__":
    if "--record" in sys.argv:
        record()
    for n in json.loads(LIST.read_text())["assets"]:
        print(n, path(n).stat().st_size)
