#!/bin/sh
# Does the native part come to the same as the scripts? First the sums, thrown together at
# random (tests/melee.gd), then whole battles with all sorts of creatures, each fought with
# it and without it (tests/battle.gd): both have to end with everybody in the same place.
# Needs the native part (tools/native.sh). About a minute.
set -eu
cd "$(dirname "$0")/../game"
engine="${GODOT:-}"
if [ -z "$engine" ]; then
    for candidate in "$(command -v godot || true)" /Applications/Godot.app/Contents/MacOS/Godot "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
        if [ -n "$candidate" ] && [ -x "$candidate" ]; then engine="$candidate"; break; fi
    done
fi
if [ -z "$engine" ]; then echo "Godot 4.7.2 not found. Set GODOT=/path/to/godot."; exit 1; fi
folder="$(mktemp -d /tmp/shared.XXXXXXXX)"
export XDG_DATA_HOME="$folder/home"
"$engine" --headless -s tests/melee.gd 2>&1 | grep -E "^Melee|ERROR" | tee "$folder/sums"
if ! grep -q "failures 0\." "$folder/sums"; then exit 1; fi
fight() {
    mkdir -p "$folder/$1-$2"
    "$engine" --headless -s tests/battle.gd -- "data=$folder/$1-$2" "creature=$1" "native=$2" many=40 foes=60 warm=90 ticks=120 >"$folder/$1-$2.txt" 2>&1 || true
}
status=0
for kind in rat mill_rat stoat crab redjaw gull boar toad wolf strider; do
    fight "$kind" off &
    one=$!
    fight "$kind" on
    wait "$one"
    # The last word of the line is what everybody came to.
    script=$(sed -n 's/^.* a step .* · \([0-9a-f]*\)$/\1/p' "$folder/$kind-off.txt")
    native=$(sed -n 's/^.* a step .* · \([0-9a-f]*\)$/\1/p' "$folder/$kind-on.txt")
    if [ -n "$script" ] && [ "$script" = "$native" ] && ! grep -q "ERROR" "$folder/$kind-on.txt" "$folder/$kind-off.txt"; then
        echo "Pass 40 against 60 of $kind: $native both ways"
    else
        echo "FAIL 40 against 60 of $kind: ${script:-nothing} by script, ${native:-nothing} with the native part. See $folder"
        status=1
    fi
done
exit $status
