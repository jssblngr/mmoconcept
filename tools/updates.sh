#!/bin/sh
# How a player's game fetches a newer version (game/client/updates.gd, game/start.gd), from
# releases that tools/packaging/update.py made. A tiny pretend game stands in for the real
# one, and a folder on this computer for the releases page. Updates go through, go back,
# and go wrong in every way we could think of.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
godot=$(command -v "${GODOT:-godot}")
work=$(mktemp -d /tmp/shared.XXXXXXXX)
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@localhost GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@localhost
page=""
trap '[ -z "$page" ] || kill "$page" 2>/dev/null || true' EXIT
trap 'exit 1' INT TERM
repo=$work/repo game=$work/repo/game pages=$work/pages packs=$work/packs
mkdir -p "$game/data" "$game/client" "$repo/tools/packaging" "$packs" "$pages/download"
cp tools/packaging/update.py "$repo/tools/packaging/"
cp game/start.gd game/start.gd.uid game/start.tscn "$game/"
cp game/client/updates.gd game/client/updates.gd.uid "$game/client/"
cp tools/updates/boot.gd "$game/"
printf 'const Updates = preload("res://client/updates.gd")\n' >"$game/updates_link.gd"
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://boot.gd" id="1"]\n\n[node name="Boot" type="Node"]\nscript = ExtResource("1")\n' >"$game/boot.tscn"
cat >"$game/export_presets.cfg" <<'P'
[preset.0]
name="Linux"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter=""
export_path=""

[preset.0.options]
binary_format/architecture="x86_64"
P
picture() {
    python3 - "$1" "$2" <<'P'
import struct, sys, zlib
side = int(sys.argv[2])
part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", side, side, 8, 2, 0, 0, 0))
    + part(b"IDAT", zlib.compress((b"\0" + b"\x80\x40\x20" * side) * side)) + part(b"IEND", b""))
P
}
words() { printf 'const SAYS = "%s"\nconst BROKEN = %s\n' "$1" "${2:-false}" >"$game/words.gd"; }
# release VERSION [BEFORE]: packs the game as it stands, and publishes what has changed since.
release() {
    printf 'config_version=5\n\n[application]\n\nconfig/name="Pretend"\nconfig/version="%s"\nrun/main_scene="res://start.tscn"\n%s' "$1" "${more:-}" >"$game/project.godot"
    # Every release is made on another computer, so nothing is kept of what Godot made before.
    rm -rf "$game/.godot"
    (cd "$game" && "$godot" --headless --import && "$godot" --headless --export-pack Linux "$packs/$1.pck") >"$work/release-$1.log" 2>&1 || true
    [ -s "$packs/$1.pck" ] || { cat "$work/release-$1.log"; echo "FAIL could not pack $1"; exit 1; }
    ln "$packs/program" "$packs/$1"
    (cd "$repo" && git add -A && git reset -q -- game/.godot && git commit -qm "$1" && git tag "v$1")
    if [ -n "${2:-}" ]; then
        mkdir -p "$pages/download/v$1"
        python3 "$repo/tools/packaging/update.py" --since "v$2" --old "$packs/$2.pck" --new "$packs/$1.pck" --out "$pages/download/v$1"
    fi
}
# As a player has it: a program, and its data under the same name beside it.
cp "$(readlink -f "$godot")" "$packs/program"
(cd "$repo" && git init -q && printf '.godot/\n*.import\n' >.gitignore)
echo '{}' >"$game/data/old.json"; echo '{"n":1}' >"$game/data/kept.json"
picture "$game/picture.png" 8; picture "$game/same.png" 32; words one
release 1.0.0
# A picture, a script and a scene with a picture of its own, and a file goes.
words two; picture "$game/picture.png" 16; picture "$game/fresh.png" 4; rm "$game/data/old.json"
printf 'class_name Fresh\n' >"$game/fresh.gd"
printf '[gd_scene format=3]\n\n[ext_resource type="Texture2D" path="res://fresh.png" id="1"]\n\n[node name="New" type="Sprite2D"]\ntexture = ExtResource("1")\n' >"$game/new.tscn"
release 1.1.0 1.0.0
words three; echo '{"n":3}' >"$game/data/more.json"
# What is only for phones is no reason to send everybody the whole game.
more='[threading]

worker_pool/low_priority_thread_ratio.ios=0.9
'
release 1.2.0 1.1.0
words "nothing" true
release 1.3.0 1.2.0
words five; more='config/description="Something in project.godot"
'
release 1.4.0 1.3.0

# The releases page. What is asked for goes into page.log.
port=$((20000 + $$ % 10000))
(cd "$pages" && exec python3 -u -m http.server --bind 127.0.0.1 "$port") >"$work/page.log" 2>&1 &
page=$!
for i in $(seq 1 50); do curl -s -o /dev/null "http://127.0.0.1:$port/" --noproxy '*' && break; sleep .1; done

status=0
fail() { echo "FAIL $1"; status=1; }
# play WHO INSTALLED SERVER [words…]: one player's start, and whatever follows by itself.
play() {
    who=$1 installed=$2 server=$3; shift 3
    mkdir -p "$work/$who"; told="$work/$who/godot/app_userdata/Pretend/told.txt"; : >>"$work/$who/all.txt"; rm -f "$told"
    (cd "$work" && XDG_DATA_HOME="$work/$who" timeout 30 "$packs/$installed" --headless -- "server=$server" "releases=http://127.0.0.1:${to:-$port}" "$@" >>"$work/$who/godot.log" 2>&1) || true
    # It may have closed to open again. Then the one that follows has the last word.
    for i in $(seq 1 100); do
        case "$(tail -n 1 "$told" 2>/dev/null || true)" in home|stuck*|broken|whole|older|same|"fell over") break ;; esac
        sleep .1
    done
    echo "-- $who has $installed, the server runs $server $*" >>"$work/$who/all.txt"; cat "$told" >>"$work/$who/all.txt" || true
}
# said WHAT [GREP…]: that it was said at the last start.
said() { grep -qF -- "$2" "$told" && echo "ok $1" || { fail "$1"; sed 's/^/     /' "$told"; }; }

(
ln -s . "$pages/forwards"; to=$port/forwards
play forwards 1.0.0 1.2.0
said "two versions in one go" "is 1.2.0 installed 1.0.0 says three picture 16 data kept.json,more.json a scene 4 class Fresh"
said "and it arrives by itself" home
before=$(grep -c "/forwards/.*Update.pck" "$work/page.log")
play forwards 1.0.0 1.2.0
said "the next start is simply the new version" "is 1.2.0"
[ "$(head -n 1 "$told" | cut -c1-8)" = "is 1.2.0" ] && echo "ok from the first moment" || fail "from the first moment"
play forwards 1.0.0 1.1.0
said "a server that went back is asked about" back
said "and then it goes back" "is 1.1.0 installed 1.0.0 says two"
play forwards 1.0.0 1.0.0
said "all the way, as it was installed" "is 1.0.0 installed 1.0.0 says one picture 8 data kept.json,old.json no scene"
play forwards 1.0.0 1.2.0
said "and forwards again" "is 1.2.0 installed 1.0.0 says three"
[ "$(grep -c "/forwards/.*Update.pck" "$work/page.log")" = "$before" ] && echo "ok without fetching anything twice" || fail "without fetching anything twice"
play forwards 1.1.0 1.2.0
said "a newer download makes do with the rest" "is 1.2.0 installed 1.1.0 says three"
[ ! -e "$work/forwards/godot/app_userdata/Pretend/updates/1.1.0.pck" ] && echo "ok and throws away what it has overtaken" || fail "and throws away what it has overtaken"
play forwards 1.2.0 1.1.0
said "a server older than the download can't be followed" older
) >"$work/forwards.out" 2>&1 & one=$!
(
# It falls over before the gate, three times. Then the game as it was installed.
for n in 1 2 3; do play broken 1.2.0 1.3.0; said "an update that won't start, $n" "fell over"; done
play broken 1.2.0 1.3.0
said "then the installed game starts" "is 1.2.0 installed 1.2.0 says three"
said "and says what happened" broken
play broken 1.2.0 1.2.0
said "a server it can play on lets it in" home
play broken 1.2.0 1.3.0 then=again
said "asked to, it tries once more" "fell over"
) >"$work/broken.out" 2>&1 & two=$!
(
play odd 1.2.0 1.4.0
said "a release that can't be an update sends them to the download page" whole
play odd 1.0.0 1.9.0
said "a version nobody published" "stuck: Version 1.9.0 hasn't been published"
play odd 1.0.0 "../../evil"
said "a server that sends nonsense gets nowhere" stuck
play odd 1.0.0 '1.1.0\n'
said "not even with a line break" "stuck: The server says that it runs a version which can't exist"
to=9 play odd 1.0.0 1.1.0
said "no way to the releases page" "stuck: The new version can't be reached right now"
play odd 1.0.0 1.0.0
said "and the game is as it was" "is 1.0.0 installed 1.0.0 says one"
play odd 1.0.0 1.0.0 then=unpublished
said "a server that is newer without saying so doesn't have them open for ever" same
[ "$(grep -c "^is " "$told")" = 1 ] && echo "ok not once again" || fail "not once again"
play odd 1.0.0 1.9.0 fix
said "what they can do without and nobody published is no matter" home
play odd 1.2.0 1.4.0 fix
said "nor is one that would take the whole game" home
play odd 1.0.0 1.1.0 fix
said "but it is fetched where it can be" "is 1.1.0 installed 1.0.0 says two"
) >"$work/odd.out" 2>&1 & three=$!
# What was downloaded isn't what was published.
(
mkdir -p "$pages/hurt/download"; cp -r "$pages/download/v1.1.0" "$pages/hurt/download/"
python3 - "$pages/hurt/download/v1.1.0/ThriceOwed-1.1.0-Update.pck" <<'P'
import sys
data = bytearray(open(sys.argv[1], "rb").read()); data[200] ^= 1; open(sys.argv[1], "wb").write(data)
P
to=$port/hurt play hurt 1.0.0 1.1.0
said "a damaged download is noticed" "stuck: What was downloaded isn't what it should be"
[ -z "$(ls "$work/hurt/godot/app_userdata/Pretend/updates" | grep -v '^trying')" ] && echo "ok and thrown away" || fail "and thrown away"
head -c 3000 "$pages/download/v1.1.0/ThriceOwed-1.1.0-Update.pck" >"$pages/hurt/download/v1.1.0/ThriceOwed-1.1.0-Update.pck"
to=$port/hurt play hurt 1.0.0 1.1.0
said "one that stopped half way too" stuck
play hurt 1.0.0 1.1.0
said "a good one afterwards goes through" "is 1.1.0 installed 1.0.0 says two"
# Somebody's disk loses half of it later.
head -c 3000 "$pages/download/v1.1.0/ThriceOwed-1.1.0-Update.pck" >"$work/hurt/godot/app_userdata/Pretend/updates/1.1.0.pck"
play hurt 1.0.0 1.1.0
said "a pack that is no longer whole isn't laid" "is 1.0.0 installed 1.0.0 says one"
said "and is fetched again" "is 1.1.0 installed 1.0.0 says two"
) >"$work/hurt.out" 2>&1
wait $one $two $three
for story in forwards broken odd hurt; do echo "== $story"; cat "$work/$story.out"; done
if grep -q "^FAIL" "$work"/*.out; then status=1; fi
if grep -hE "SCRIPT ERROR|Parse Error" "$work"/*/godot.log; then echo "FAIL a script went wrong"; status=1; fi
[ "$status" = 0 ] || echo "What they said is in $work"
exit $status
