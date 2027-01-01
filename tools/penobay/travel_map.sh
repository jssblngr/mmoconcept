#!/bin/sh
# Draws docs/art/travel-map.jpg and travel-map-secrets.jpg: everywhere a
# traveller can walk, over the real world seen from straight above. Run it
# again whenever the land changes, and painted_maps.py after it, for the painted
# ones. About eight minutes without a graphics card.
#   sh tools/penobay/travel_map.sh
# Needs the project imported, Godot 4.7.2 on PATH (or GODOT=/path/to/godot),
# xvfb, DejaVu fonts, and Python with numpy, scipy, numba and Pillow.
# "Illegal instruction" in the logs on another machine than last time: the graphics
# driver kept shaders made for the old one. Set MESA_SHADER_CACHE_DISABLE=true.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
godot="${GODOT:-godot}"
work="$(mktemp -d /tmp/shared.XXXXXXXX)"
export XDG_DATA_HOME="$work/storage"
mkdir "$XDG_DATA_HOME"
cd "$here/../../game"
"$godot" --headless -s "$here/travel_map.gd" -- dump "$work"
python3 "$here/travel_map.py" routes "$work"
"$godot" --headless -s "$here/travel_map.gd" -- walk "$work"
python3 "$here/travel_map.py" record "$work"
shoot() {
    xvfb-run -a -s "-screen 0 1900x2600x24" "$godot" --audio-driver Dummy --rendering-driver opengl3 -s "$here/travel_map.gd" -- "$@" > "$work/$1$3.log" 2>&1
}
export LP_NUM_THREADS=1
shoot far "$work" ""
pids=""
for n in 0 1 2 3; do
    shoot shoot "$work" "$n" 4 &
    pids="$pids $!"
    sleep 1
done
for pid in $pids; do
    wait "$pid"
done
python3 "$here/travel_map.py" draw "$work"
rm -r "$work"
