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
mode=${1:-local}
address=127.0.0.1
server_args=()
case "$mode" in
    host|join)
        echo "Trusted friends only. Anyone connected can open a traveler by name."
        read -r -p "Host's Tailscale or private LAN IPv4 address: " address
        if ! printf '%s\n' "$address" | awk -F '[.]' '
            NF != 4 { exit 1 }
            {
                for (i=1; i<=4; i++)
                    if ($i !~ /^(0|[1-9][0-9]?[0-9]?)$/ || $i>255) exit 1
                exit !($1==10 || ($1==172 && $2>=16 && $2<=31) ||
                       ($1==192 && $2==168) || ($1==100 && $2>=64 && $2<=127) ||
                       $0=="127.0.0.1")
            }'; then
            echo "Use a private IPv4 address, without a port."
            exit 1
        fi
        server_args=(friends)
        ;;
    local) ;;
    *) exit 1 ;;
esac
visit=$(mktemp -d /tmp/kettlewick-visit.XXXXXXXX)
echo "Opening Kettlewick. Logs are in $visit"
if [ ! -f .godot/global_script_class_cache.cfg ]; then
    "$engine" --headless --import >"$visit/import.log" 2>&1
fi
if [ "$mode" = join ]; then
    exec "$engine" --max-fps 60 -- client "address=$address" name=Thorn >"$visit/Thorn.log" 2>&1
fi
"$engine" --headless -- server "address=$address" "stop=$visit/close" "${server_args[@]:-}" >"$visit/world.log" 2>&1 &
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
    "$engine" --resolution 800x450 --position "$2" --max-fps 60 -- client "address=$address" "name=$1" >"$visit/$1-$$-$RANDOM.log" 2>&1 &
}
traveler Mara 20,45
if [ "$mode" = local ]; then traveler Thorn 585,340; fi
echo "Choose a name in each window. Enter speaks. P swaps places with a neighbor."
echo "After closing a window, type 1 or 2 here and press Return to reopen it."
echo "To finish, close all windows, then type q and press Return here."
while read -r choice; do
    case "$choice" in
        1) traveler Mara 20,45 ;;
        2) traveler Thorn 585,340 ;;
        q|Q) break ;;
    esac
done
