#!/bin/sh
# Builds the three new heads and their review hair from nothing: sh tools/looks/face_build.sh <scratch folder>
# Then the boards: GODOT=<4.7.2 editor> python3 tools/looks/face_board.py (import the project once first).
# Needs python3 with bpy 5.3.1, numpy, scipy, Pillow, numba and opencv-python-headless. About ten minutes on four cores.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"; work=$(cd "$1" && pwd)
export MAKEHUMAN="$work/makehuman" FACES_CACHE="$work/cache"
python3 "$here/face_shape.py"
python3 "$here/face_mesh.py"
for man in human_m_1 human_m_2 human_m_3; do
	python3 "$here/face_build.py" $man
	python3 "$here/face_hair.py" $man
done
