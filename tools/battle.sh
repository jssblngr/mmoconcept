#!/bin/sh
# What a big battle costs the server: the same fights every time (tests/battle.gd,
# where the options are explained). Works on a Mac too. About a minute and a half.
#   sh tools/battle.sh                              a giant twice, and a horde three times
#   sh tools/battle.sh many=150 foes=80 creature=wolf     one of your own
#   sh tools/battle.sh where many=100 foes=300      and which functions the time goes to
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
count=0
battle() {
    count=$((count + 1))
    mkdir -p "$folder/$count"
    "$engine" --headless -s tests/battle.gd -- "data=$folder/$count" "$@" 2>&1 | grep -E "a step|ERROR" || true
}
if [ "${1:-}" = where ]; then
    shift
    port=$((6200 + $$ % 3000))
    mkdir -p "$folder/where"
    battle "$@"
    "$engine" --headless -s tests/weigh_ear.gd -- "port=$port" ticks=180 "$@" 2>&1 | grep -v "^Godot\|^$" &
    ear=$!
    sleep 2
    "$engine" --headless --remote-debug "tcp://127.0.0.1:$port" --ignore-error-breaks -s tests/battle.gd -- "data=$folder/where" "$@" >/dev/null 2>&1 || true
    wait "$ear"
elif [ $# -gt 0 ]; then
    battle "$@"
else
    battle many=100 foes=1
    battle many=200 foes=1
    battle many=100 foes=100
    battle many=100 foes=300
    battle many=200 foes=300
fi
