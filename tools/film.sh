#!/bin/sh
# Film a work being played (game/tests/making/film.gd), in disposable storage.
# Needs xvfb. Without a graphics card a second of film takes about ten.
#   sh tools/film.sh /tmp/forge.avi work=yard_anvil mind=smiths way=careful seconds=50
set -eu
film=$1
shift
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --write-movie "$film" --fixed-fps 12 -s tests/making/film.gd -- "$@"
