#!/usr/bin/env python3
"""Makes the small download that takes players from the last release to this one.

    python3 tools/packaging/update.py --since v0.114.0 --old OLD --new NEW --out FOLDER

OLD and NEW are the game's data in the two: a .pck, or a program with one inside. Any
player's download will do, since those for Windows, Mac and Linux hold the same files.
Writes update.json, and ThriceOwed-X.Y.Z-Update.pck with what has changed since. Where
that can't be done, update.json says so, and the game sends players to the download page
(game/client/updates.gd reads it, game/start.gd lays the pack over what is installed).

Godot doesn't make the same file twice from the same picture or model: two builds of one
version differ in hundreds of megabytes. So what counts is whether Git says that the
source has changed, not whether the files made from it have.
"""
import argparse, hashlib, json, pathlib, re, struct, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
FORM = 1                  # of update.json, as in client/updates.gd
REMOVED = 2               # Godot's mark for a file that is gone
# Read before an update is laid over the game, so a new one would never be seen.
FIRST = ["start.gd", "start.tscn"]
# What project.godot says to phones and nobody else. They get theirs from Apple, whole.
PHONES = re.compile(r"window/handheld/|[^=]*\.(ios|android|mobile)=")


class Pack:
    """The files in a Godot pack: path -> (bytes, MD5, where)."""

    def __init__(self, path):
        self.path, self.files, self.gone = path, {}, []
        with open(path, "rb") as f:
            start = 0
            if f.read(4) != b"GDPC":
                f.seek(-12, 2)
                end = f.tell()
                length, magic = struct.unpack("<Q4s", f.read(12))
                start = end - length
                f.seek(start)
                if magic != b"GDPC" or f.read(4) != b"GDPC":
                    sys.exit(f"{path} has no Godot pack in it")
            form, *engine, flags, base = struct.unpack("<IIIIIQ", f.read(28))
            self.engine = ".".join(map(str, engine))
            if form < 3 or flags & 1:
                sys.exit(f"{path} is a kind of pack this doesn't know (format {form}, flags {flags})")
            f.seek(start + struct.unpack("<Q", f.read(8))[0])
            for _ in range(struct.unpack("<I", f.read(4))[0]):
                name = f.read(struct.unpack("<I", f.read(4))[0]).rstrip(b"\0").decode()
                where, size, md5, mark = struct.unpack("<QQ16sI", f.read(36))
                name = name.removeprefix("res://")
                if mark & REMOVED:
                    self.gone.append(name)
                else:
                    self.files[name] = (size, md5, start + base + where)

    def read(self, name):
        size, md5, where = self.files[name]
        with open(self.path, "rb") as f:
            f.seek(where)
            data = f.read(size)
        if hashlib.md5(data).digest() != md5:
            sys.exit(f"{name} in {self.path} is damaged")
        return data


def write(path, engine, files, gone):
    """A pack as Godot's own PCKPacker makes them (format 3)."""
    with open(path, "wb") as f:
        f.write(b"GDPC" + struct.pack("<IIIIIQQ", 3, *map(int, engine.split(".")), 2, 112, 0))
        f.write(b"\0" * (112 - f.tell()))
        rows = []
        for name, data in sorted(files.items()):
            f.write(b"\0" * (-f.tell() % 32))
            rows.append((name, f.tell() - 112, len(data), hashlib.md5(data).digest(), 0))
            f.write(data)
        rows += [(name, 0, 0, b"\0" * 16, REMOVED) for name in sorted(gone)]
        f.write(b"\0" * (-f.tell() % 32))
        where = f.tell()
        f.write(struct.pack("<I", len(rows)))
        for name, *rest in rows:
            word = name.encode()
            word += b"\0" * (-len(word) % 4)
            f.write(struct.pack("<I", len(word)) + word + struct.pack("<QQ16sI", *rest))
        f.seek(32)
        f.write(struct.pack("<Q", where))


def git(*words):
    return subprocess.run(["git", "-C", str(ROOT), *words], capture_output=True, text=True, check=True).stdout


def sources(revision, game):
    """path -> what Git calls its contents."""
    rows = (line.split("\t", 1) for line in git("ls-tree", "-r", "-z", "--full-tree", revision, game + "/").split("\0") if line)
    return {name[len(game) + 1:]: what.split()[2] for what, name in rows}


def settings(revision, game):
    """project.godot without its remarks, the version, and what is only for phones."""
    text = git("show", f"{revision}:{game}/project.godot")
    lines = [l for l in text.splitlines() if l.strip() and not l.startswith(";")]
    version = next(l for l in lines if l.startswith("config/version="))
    lines.remove(version)
    lines = [l for l in lines if not PHONES.match(l)]
    # A heading with nothing left under it says nothing either.
    lines = [l for l, then in zip(lines, lines[1:] + ["["]) if not (l.startswith("[") and then.startswith("["))]
    return version.split('"')[1], lines


def compare(old, new, before, after):
    """What to send, what is the same but for how it was made, and what is gone."""
    owner = {}            # a made file belongs to the source whose .import or .remap names it
    for name in new.files:
        if name.endswith((".import", ".remap")):
            owner[name] = name.rsplit(".", 1)[0]
            for made in re.findall(r'"res://(\.godot/[^"]+)"', new.read(name).decode()):
                owner[made] = owner[name]
    send, alike = [], []
    for name, (_, md5, _) in new.files.items():
        if name in old.files and old.files[name][1] == md5:
            continue
        source = owner.get(name, name)
        if source.endswith(".gdc"):
            source = source[:-1]
        same = source in after and all(before.get(s) == after.get(s) for s in (source, source + ".import"))
        if not same or name not in old.files:
            send.append(name)
        elif name == source or name.endswith(".gdc"):
            # Packed as it is, so the same source can't give another file.
            sys.exit(f"{name} differs although Git says it hasn't changed. Is OLD really {args.since}?")
        else:
            alike.append(name)
    return send, alike, [name for name in old.files if name not in new.files]


parser = argparse.ArgumentParser()
parser.add_argument("--since", required=True, help="the tag of the release players have now")
parser.add_argument("--old", required=True)
parser.add_argument("--new", required=True)
parser.add_argument("--out", required=True)
parser.add_argument("--at", default="HEAD", help="the revision NEW was made from")
parser.add_argument("--game", default="game", help="the project's folder in the repository")
args = parser.parse_args()

out = pathlib.Path(args.out)
was, had = settings(args.since, args.game)
version, have = settings(args.at, args.game)
before, after = sources(args.since, args.game), sources(args.at, args.game)
old, new = Pack(args.old), Pack(args.new)
why = ""
if old.engine != new.engine:
    why = f"Godot went from {old.engine} to {new.engine}"
elif had != have:
    why = "project.godot has changed"
else:
    why = ", ".join(n for n in FIRST if before.get(n) != after.get(n))
    why = why and why + " changed"
if why:
    told = {"form": FORM, "version": version, "why": why}
    print(f"No update from {was} to {version}: {why}. Players download the whole game.")
else:
    send, alike, gone = compare(old, new, before, after)
    pack = out / f"ThriceOwed-{version}-Update.pck"
    write(pack, new.engine, {n: new.read(n) for n in send}, gone)
    # As the game will see it.
    seen = Pack(pack)
    if set(old.files) - set(seen.gone) | set(seen.files) != set(new.files) or any(seen.read(n) != new.read(n) for n in send):
        sys.exit("The update doesn't add up to the new version.")
    told = {"form": FORM, "version": version, "from": was, "engine": new.engine,
            "size": pack.stat().st_size, "sha256": hashlib.sha256(pack.read_bytes()).hexdigest()}
    print(f"Update from {was} to {version}: {told['size'] / 1e6:.1f} MB. {len(send)} files, {len(gone)} gone, "
          f"{len(alike)} only made anew ({sum(new.files[n][0] for n in alike) / 1e6:.0f} MB).")
(out / "update.json").write_text(json.dumps(told, indent=1) + "\n")
