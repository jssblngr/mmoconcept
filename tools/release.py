#!/usr/bin/env python3
"""Makes the commit a release is built from: its number, its notes, and where both are written.

    python3 tools/release.py next          everybody updates together: 0.121.0 to 0.122.0
    python3 tools/release.py fix           for a version that is out: 0.122.0 to 0.122.1
    python3 tools/release.py next --look   says what it would do, and changes nothing

GitHub runs it when the creator presses the button (.github/workflows/release.yml, and
docs/releasing.md). It changes files in this checkout and publishes nothing itself.

The number is raised here and nowhere else. What is made in between goes under the number
there is, and is written down in docs/releases/next.md for the players. If somebody has
raised it by hand all the same, that number is taken as it is.

A fix may not touch what the server and the game have to agree on, because whoever hasn't
got it yet goes on playing with whoever has (game/protocol.gd together).
"""
import argparse, datetime, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
NUMBER = re.compile(r'^config/version="(\d+)\.(\d+)\.(\d+)"$', re.M)
WIRE = re.compile(r"^const PROTOCOL := (\d+)$", re.M)
LAND = ["game/world/tiles", "game/world/baked"]      # what Protocol.map_digest looks at
NEXT = "docs/releases/next.md"
FORM = "docs/releases/form.md"
NEWS = "docs/whats-new.md"
NOW = re.compile(r"^\*\*Now: [^*]*\*\*", re.M)


def git(*words, fine=False):
    job = subprocess.run(["git", "-C", str(ROOT), *words], capture_output=True, text=True)
    if job.returncode and not fine:
        sys.exit(job.stderr.strip() or "git " + " ".join(words) + " went wrong")
    return job.stdout


def found(pattern, text, where):
    match = pattern.search(text)
    if not match:
        sys.exit(f"{where} has no line like {pattern.pattern}")
    return match


def number(text, where="game/project.godot"):
    return tuple(map(int, found(NUMBER, text, where).groups()))


def dotted(version):
    return ".".join(map(str, version))


def last_tag():
    tags = [t for t in git("tag").split() if re.fullmatch(r"v\d+\.\d+\.\d+", t)]
    if not tags:
        sys.exit("No version has been published yet, as far as this checkout knows: git fetch --tags")
    return max(tags, key=lambda t: tuple(map(int, t[1:].split("."))))


def choose(kind, have, out):
    """The number this release gets. have: as main says. out: as players have it."""
    ahead = have[:2] > out[:2]
    if have < out:
        sys.exit(f"main says {dotted(have)}, and {dotted(out)} is out already.")
    if kind == "next":
        return have if ahead else (out[0], out[1] + 1, 0)
    if ahead:
        sys.exit(f"main is at {dotted(have)} and no longer a fix to {dotted(out)}. Release it as the next version.")
    return max(have, (*out[:2], out[2] + 1))


def notes(text):
    """The title and the rest of next.md, without what it says to whoever writes there."""
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S).strip()
    title, _, rest = text.partition("\n")
    if not title.startswith("## ") or not title[3:].strip() or not rest.strip():
        return "", ""
    return title[3:].strip(), rest.strip()


def release(kind, since, day, look):
    have = number((ROOT / "game/project.godot").read_text())
    out = number(git("show", f"{since}:game/project.godot"), since)
    version = choose(kind, have, out)
    wire = found(WIRE, (ROOT / "game/protocol.gd").read_text(), "game/protocol.gd")[1]
    wired = found(WIRE, git("show", f"{since}:game/protocol.gd"), since)[1]
    if kind == "fix":
        if wire != wired:
            sys.exit(f"The protocol went from {wired} to {wire} since {since}, so everybody has to update together. Release it as the next version.")
        if git("diff", "--name-only", since, "HEAD", "--", *LAND).strip():
            sys.exit(f"The land has changed since {since}, so everybody has to update together. Release it as the next version.")
    target = ROOT / f"docs/releases/{dotted(version)}.md"
    text = (ROOT / NEXT).read_text()
    title, told = notes(text)
    written = {}
    if target.exists():
        # Tried before, and something went wrong after this. Or written by hand.
        if told:
            sys.exit(f"{target.name} is written already, and {NEXT} has more. Put it into {target.name} and empty the other.")
        title = found(re.compile(r"^## (.+)$", re.M), target.read_text(), target.name)[1].strip()
    elif not told:
        sys.exit(f"{NEXT} says nothing yet. Write a title and what players will notice, then try again.")
    else:
        fill = {"title": title, "notes": told, "version": dotted(version), "last": dotted(out), "protocol": wire,
                "together": f"**The server and every player must run {dotted(version)}** (protocol {wire})." if kind == "next" else
                f"**Players with {out[0]}.{out[1]} can play on with this server, and it with them** (protocol {wire}). Update whenever it suits you."}
        written[target] = re.sub(r"\{(\w+)\}", lambda m: fill[m[1]], (ROOT / FORM).read_text())
        kept = re.match(r"\s*(<!--.*?-->\s*)?", text, re.S)[0]
        written[ROOT / NEXT] = kept.rstrip() + "\n"
    spoken = f"{day.day} {day:%B %Y}"
    project = ROOT / "game/project.godot"
    written[project] = NUMBER.sub(f'config/version="{dotted(version)}"', project.read_text())
    readme = ROOT / "README.md"
    found(NOW, readme.read_text(), "README.md")
    written[readme] = NOW.sub(f"**Now: {dotted(version)}, {spoken}.**", readme.read_text(), count=1)
    news = (ROOT / NEWS).read_text()
    short = dotted(version[:2] if not version[2] else version)
    if not re.search(rf"^## {re.escape(short)} · ", news, re.M):
        first = found(re.compile(r"^## ", re.M), news, NEWS).start()
        what = f"Everything from here down to {dotted(out)}, in one release. [Download](https://github.com/jssblngr/mmoconcept/releases/tag/v{dotted(version)})"
        written[ROOT / NEWS] = f"{news[:first]}## {short} · {title} · {spoken}\n\n{what}\n\n{news[first:]}"
    print(f"{dotted(version)} · {title}: {'everybody updates together' if kind == 'next' else 'a fix to ' + dotted(out)}, protocol {wire}, the last one is {since}", file=sys.stderr)
    for path, content in written.items():
        if path.exists() and path.read_text() == content:
            continue
        print(f"  {path.relative_to(ROOT)}", file=sys.stderr)
        if not look:
            path.write_text(content)
    return dotted(version)


parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("kind", choices=["next", "fix"])
parser.add_argument("--since", help="the tag of the last release that is out (otherwise the highest there is)")
parser.add_argument("--day", type=datetime.date.fromisoformat, default=datetime.date.today())
parser.add_argument("--look", action="store_true", help="change nothing")
args = parser.parse_args()
# The number alone, for whoever asks from a script. What it did goes the other way.
print(release(args.kind, args.since or last_tag(), args.day, args.look))
