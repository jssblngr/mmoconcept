#!/bin/sh
# Try the pull (docs/pull.md) outside the game.
#
#   sh tools/pull.sh turn          a Fighter who becomes a healer
#   sh tools/pull.sh random 7      240 travellers doing whatever comes to mind, seed 7
#
# Needs Godot 4.7.2 on PATH or in GODOT. Copies the game's scripts into a
# temporary folder and changes one thing there: whoever teaches a lesson
# teaches it to everybody. The game itself is never touched.
set -eu
[ $# -gt 0 ] || { sed -n '2,/^set -eu/p' "$0" | sed '$d'; exit 2; }
here="$(cd "$(dirname "$0")" && pwd)"
copy="$(mktemp -d /tmp/pull.XXXXXXXX)"
trap 'rm -rf "$copy"' EXIT
mkdir "$copy/game"
(cd "${GAME:-$here/../game}" && find . -type f \( -name '*.gd' -o -name '*.uid' -o -name '*.json' -o -name '*.gdshader*' -o -name '*.tres' -o -name '*.tscn' -o -name project.godot -o -path './world/*' \) -print0 | tar cf - --null -T -) | tar xf - -C "$copy/game"
sed -i 's/if skill in course.skills and course.role in \["",role\]:/if skill in course.skills:/' "$copy/game/training.gd"
grep -q '^		if skill in course.skills:$' "$copy/game/training.gd" || { echo "training.gd has changed: teacher() looks different now"; exit 1; }
XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"; export XDG_DATA_HOME
cd "$copy/game" && "${GODOT:-godot}" --headless -s "$here/pull.gd" -- "$@"
