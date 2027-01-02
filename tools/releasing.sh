#!/bin/sh
# What tools/release.py makes of a version, in a pretend repository: the number, the notes,
# where both are written, and when it says no. Needs nothing but Git and Python.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d /tmp/shared.XXXXXXXX)
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@localhost GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@localhost
status=0
fail() { echo "FAIL $1"; status=1; }
# is WHAT GOT WANTED
is() { [ "$2" = "$3" ] && echo "ok $1" || { fail "$1: $2, not $3"; }; }
# holds WHAT FILE WORDS
holds() { grep -qF -- "$3" "$2" && echo "ok $1" || fail "$1: $2 doesn't say $3"; }
# refuses WHAT WORDS KIND: and leaves everything as it is
refuses() {
    if python3 tools/release.py "$3" >"$work/said" 2>&1; then fail "$1: it went through"
    elif ! grep -qF -- "$2" "$work/said"; then fail "$1: $(cat "$work/said")"
    elif [ -n "$(git status --porcelain)" ]; then fail "$1: it changed something"; git checkout -q .
    else echo "ok $1"; fi
}
number() { sed -i "s/^config\/version=.*/config\/version=\"$1\"/" game/project.godot; }
wire() { echo "const PROTOCOL := $1" >game/protocol.gd; }
tell() { printf '<!-- how to write here -->\n\n## %s\n\n- **Something new.** {odd}\n' "$1" >docs/releases/next.md; }
keep() { git add -A; git commit -qm "$1"; }
publish() { keep "$1"; git tag "v$1"; }

mkdir -p "$work/repo/game/world/tiles" "$work/repo/docs/releases" "$work/repo/tools"
cp tools/release.py "$work/repo/tools/"; cp docs/releases/form.md "$work/repo/docs/releases/"
cd "$work/repo"
git init -q
printf 'config/name="Pretend"\nconfig/version="0.9.0"\n' >game/project.godot
wire 7; echo land >game/world/tiles/a.json
printf '# Pretend\n\n**Now: 0.9.0, 1 May 2026.** It is played.\n\nNow: nothing.\n' >README.md
printf '# News\n\nWords.\n\n## 0.9 · The last · 1 May 2026\n\nOld.\n' >docs/whats-new.md
printf '<!-- how to write here -->\n' >docs/releases/next.md
publish 0.9.0

refuses "no notes, no release" "says nothing yet" next
tell "A fine day"; sed -i 's/^- .*//' docs/releases/next.md; keep bare
refuses "nor with a title alone" "says nothing yet" next
tell "A fine day"; wire 8; keep work
refuses "a fix can't change the protocol" "from 7 to 8" fix
python3 tools/release.py next --look >/dev/null 2>&1
is "looking changes nothing" "$(git status --porcelain)" ""
is "the next one raises the middle" "$(python3 tools/release.py next --day 2026-06-02 2>/dev/null)" 0.10.0
holds "in the game" game/project.godot 'config/version="0.10.0"'
holds "in the README" README.md "**Now: 0.10.0, 2 June 2026.** It is played."
holds "in what's new" docs/whats-new.md "## 0.10 · A fine day · 2 June 2026"
is "above the last" "$(grep -n '^## ' docs/whats-new.md | cut -d' ' -f2 | tr '\n' ' ')" "0.10 0.9 "
holds "its notes have the title" docs/releases/0.10.0.md "## A fine day"
holds "and what was told, as it was written" docs/releases/0.10.0.md "- **Something new.** {odd}"
holds "and say who updates" docs/releases/0.10.0.md "must run 0.10.0** (protocol 8)"
is "nothing is left to fill in" "$(grep -oE '\{[a-z]+\}' docs/releases/0.10.0.md)" "{odd}"
is "the next notes begin empty" "$(cat docs/releases/next.md)" "<!-- how to write here -->"
keep "Pretend 0.10.0"
# The build went wrong, and the button is pressed again.
is "the same number until it is out" "$(python3 tools/release.py next --day 2026-06-02 2>/dev/null)" 0.10.0
is "and nothing to change" "$(git status --porcelain)" ""
tell "More"; keep more
refuses "what is told after that isn't lost" "written already" next
printf '<!-- how to write here -->\n' >docs/releases/next.md
publish 0.10.0

tell "Mended"; echo land2 >game/world/tiles/a.json; keep land
refuses "a fix can't change the land" "The land has changed" fix
echo land >game/world/tiles/a.json; keep back
is "a fix raises the last" "$(python3 tools/release.py fix --day 2026-06-03 2>/dev/null)" 0.10.1
holds "with a name of its own in what's new" docs/whats-new.md "## 0.10.1 · Mended"
holds "and says that they can play on" docs/releases/0.10.1.md "Players with 0.10 can play on"
publish 0.10.1

tell "By hand"; number 0.11.0; wire 9; keep hand
refuses "what was raised by hand is no fix" "no longer a fix to 0.10.1" fix
is "but the next one is that" "$(python3 tools/release.py next 2>/dev/null)" 0.11.0
git checkout -q .; git clean -qfd
number 0.10.2; keep "by hand, the last"
is "a last number raised by hand still makes a new middle" "$(python3 tools/release.py next 2>/dev/null)" 0.11.0
git checkout -q .; git clean -qfd
number 0.8.0; keep back
refuses "and never one that is behind" "is out already" next
# What is really written there has to be something it can read.
cd "$root"
python3 - <<'P' || fail "what stands in the real files"
import pathlib, re, sys
sys.argv = ["release.py", "next"]
source = pathlib.Path("tools/release.py").read_text().split("\nparser = ")[0]
it = {"__file__": str(pathlib.Path("tools/release.py").resolve()), "__name__": "release"}
exec(compile(source, "release.py", "exec"), it)
it["number"](pathlib.Path("game/project.godot").read_text())
for pattern, where in [(it["WIRE"], "game/protocol.gd"), (it["NOW"], "README.md"), (re.compile("^## ", re.M), "docs/whats-new.md")]:
    it["found"](pattern, pathlib.Path(where).read_text(), where)
text = pathlib.Path("docs/releases/next.md").read_text()
left = re.sub(r"<!--.*?-->", "", text, flags=re.S).strip()
if left and not it["notes"](text)[0]:
    sys.exit("docs/releases/next.md needs a title (## …) and something under it")
for folder in it["LAND"]:
    assert pathlib.Path(folder).is_dir(), folder
print("ok the real files are as it expects them")
P
cd "$root"
python3 -I tools/packaging/play_test.py "$root" || status=1
rm -rf "$work"
exit $status
