#!/bin/bash
# Double-click from Finder. Leave this Terminal window open during the visit.
#   Kettlewick.command        two windows on a private development server
#   Kettlewick.command host   the real server from source, in this window
#   Kettlewick.command join   one window that opens at the sign-in gate
#   Kettlewick.command crowd  one window with a crowd of others, to see how that runs
#   Kettlewick.command battle one window in the middle of a big battle, and what drawing it costs
#   Kettlewick.command phone  one window as an iPhone shows it, the mouse for a finger. pad: an iPad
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
mode=${1:-local}
case "$mode" in local|host|join|crowd|battle|phone|pad) ;; *) exit 1 ;; esac
visit=$(mktemp -d /tmp/kettlewick-visit.XXXXXXXX)
if [ ! -f .godot/global_script_class_cache.cfg ]; then
    "$engine" --headless --import >"$visit/import.log" 2>&1
fi

if [ "$mode" = join ]; then
    echo "Opening the gate. Logs are in $visit"
    exec "$engine" -- client >"$visit/client.log" 2>&1
fi

if [ "$mode" = phone ] || [ "$mode" = pad ]; then
    # Playing alone, with the save F5 uses.
    shape="1280x590 points=393" label=Phone
    if [ "$mode" = pad ]; then shape="1180x820 points=820" label=Pad; fi
    echo "Opening it as on an i${label}. Hold the mouse down and push to run. Logs are in $visit"
    exec "$engine" --resolution "${shape% *}" -- touch "${shape#* }" >"$visit/phone.log" 2>&1
fi

if [ "$mode" = crowd ]; then
    # Nobody else is real, there is no server, and nothing is kept.
    read -r -p "How many others? Press Return for 60: " many
    case "$many" in ''|*[!0-9]*) many=60 ;; esac
    read -r -p "In clothes and armour of their own? Press Return for yes, or type n: " plain
    case "$plain" in [nN]*) dressed=painted ;; *) dressed=dressed ;; esac
    echo "Opening the square with $many others. The frame rate is on the screen. Close the window to end."
    exec "$engine" --resolution 1280x720 -s tests/crowd_views.gd -- stay "$dressed" "many=$many" >"$visit/crowd.log" 2>&1
fi

if [ "$mode" = battle ]; then
    # A server of its own with nobody real on it, in the visit's folder, and the game in the
    # middle of it. Your own travelers, worlds and servers are not touched.
    read -r -p "How many people? Press Return for 100: " many
    case "$many" in ''|*[!0-9]*) many=100 ;; esac
    read -r -p "Against how many hounds? Press Return for 100, or type 1 for a giant: " foes
    case "$foes" in ''|*[!0-9]*) foes=100 ;; esac
    echo "Press Return to walk about in it. Or have it measured, which takes about two minutes:"
    read -r -p "m for each level of detail, n for how many figures this computer can draw: " how
    what=levels
    case "$how" in [mM]*) how=measure ;; [nN]*) how=measure; what=nearest ;; *) how=visit ;; esac
    port=$((41000 + RANDOM % 8000))
    mkdir "$visit/world"
    echo "Gathering everybody. Logs are in $visit"
    "$engine" --headless -s tests/battlefield.gd -- server dev hour=14 weather=fair "data=$visit/world" "port=$port" \
        "stop=$visit/close" "many=$many" "foes=$foes" "$how" >"$visit/world.log" 2>&1 &
    server=$!
    trap 'touch "$visit/close"; wait "$server" || true' EXIT
    trap 'exit' INT TERM HUP
    until grep -q 'Battle field ready' "$visit/world.log"; do
        if ! kill -0 "$server" 2>/dev/null; then
            cat "$visit/world.log"
            exit 1
        fi
        sleep 1
    done
    if [ "$how" = measure ]; then
        echo "Leave the window in front and touch nothing until it closes. Then copy the lines below."
    else
        echo "Walk about, fight and zoom. There is a line here every ten seconds. Close the window to end."
    fi
    "$engine" --resolution 1280x720 -s tests/battlefield.gd -- client name=Mara address=127.0.0.1 "port=$port" \
        "many=$many" "foes=$foes" "$how" "$what" 2>&1 | tee "$visit/battle.log" | grep --line-buffered '^Battle' || true
    exit 0
fi

if [ "$mode" = host ]; then
    # The real server, with its own accounts and saves, separate from the
    # development world. Type commands here: invite, who, backup, stop.
    echo "Starting the Kettlewick server. Type help for commands, stop to close."
    ( trap '' INT; exec "$engine" --headless -- server "stop=$visit/close" ) <&0 &
    server=$!
    trap 'echo; echo "Saving and closing…"; touch "$visit/close"' INT TERM HUP
    while kill -0 "$server" 2>/dev/null; do
        wait "$server" || true
    done
    exit 0
fi

# Local development: loopback only, open registration, quick sign-in. The address is said
# each time, or a window would go to whichever server was last joined from here.
echo "Opening Kettlewick. Logs are in $visit"
"$engine" --headless -- server dev "stop=$visit/close" >"$visit/world.log" 2>&1 &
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
# As a host does it, in the server's own console (docs/host-guide.md, section 6).
master() {
    "$engine" --headless -- admin dev gm mara "$@" 2>/dev/null | grep -Ev "^Godot|^World data|^$" || true
}
traveler() {
    "$engine" --resolution 800x450 --position "$2" -- client "quick=$1" address=127.0.0.1 port=32732 >"$visit/$1-$$-$RANDOM.log" 2>&1 &
}
traveler Mara 20,45
traveler Thorn 585,340
echo "Mara and Thorn sign in by themselves. Enter speaks. O lists who is online."
echo "Type 3 here and press Return to set down a practice amber by Mara, and try the draw."
echo "Type 4 here to make Mara a game master (then Shift+F12 in Mara's window), and again to end it."
echo "After closing a window, type 1 or 2 here and press Return to reopen it."
echo "To finish, close all windows, then type q and press Return here."
while read -r choice; do
    case "$choice" in
        1) traveler Mara 20,45 ;;
        2) traveler Thorn 585,340 ;;
        3) "$engine" --headless -- admin dev practice 2>/dev/null | grep -Ev "^Godot|^World data|^$" || true ;;
        4) said=$(master); case "$said" in *already*) said=$(master off) ;; esac; echo "$said" ;;
        q|Q) break ;;
    esac
done
