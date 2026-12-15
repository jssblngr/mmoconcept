#!/bin/bash
# Double-click from Finder. Leave this Terminal window open during the visit.
set -eu
cd "$(dirname "$0")/game"
engine="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$engine" ]; then
    for candidate in "$HOME"/Applications/Godot*.app/Contents/MacOS/Godot /Applications/Godot*.app/Contents/MacOS/Godot "$(command -v godot || true)"; do
        if [ -x "$candidate" ]; then engine="$candidate"; break; fi
    done
fi
if [ ! -x "$engine" ] || ! "$engine" --version | grep -q '^4\.7\.2\.'; then
    echo "Place Godot 4.7.2 in Applications as Godot.app, then try again."
    exit 1
fi
visit=$(mktemp -d /tmp/kettlewick-visit.XXXXXXXX)
echo "Opening Kettlewick. Logs are in $visit"
if [ ! -f .godot/global_script_class_cache.cfg ]; then
    "$engine" --headless --import >"$visit/import.log" 2>&1
fi
"$engine" --headless -- server "stop=$visit/close" >"$visit/world.log" 2>&1 &
server=$!
close_world() {
    touch "$visit/close"
    wait "$server" || true
}
trap close_world EXIT
trap 'exit' INT TERM HUP
until grep -q 'Kettlewick listening' "$visit/world.log"; do
    if ! kill -0 "$server" 2>/dev/null; then
        cat "$visit/world.log"
        echo "Check whether another Kettlewick window is already running."
        exit 1
    fi
    sleep 1
done
traveler() {
    "$engine" --resolution 800x450 --position "$2" --max-fps 60 -- client "name=$1" >"$visit/$1-$$-$RANDOM.log" 2>&1 &
}
traveler Mara 20,45
traveler Thorn 585,340
echo "Choose a name in each window. Enter speaks. P swaps places with a neighbor."
echo "After closing a window, type 1 or 2 here and press Return to reopen it."
echo "To finish, close both windows, then type q and press Return here."
while read -r choice; do
    case "$choice" in
        1) traveler Mara 20,45 ;;
        2) traveler Thorn 585,340 ;;
        q|Q) break ;;
    esac
done
