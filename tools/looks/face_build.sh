#!/bin/sh
# Builds every new face and its own hair from nothing: sh tools/looks/face_build.sh <scratch folder> [body ...]
# Then, with the project imported once: the mirror's likenesses (face_portraits.gd) and the boards (face_board.py).
# Needs python3 with bpy 5.3.1, numpy, scipy, Pillow, numba and opencv-python-headless. About five minutes a face, one after another.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"; work=$(cd "$1" && pwd); shift
export MAKEHUMAN="$work/makehuman" FACES_CACHE="$work/cache"
python3 "$here/face_shape.py"
python3 "$here/face_mesh.py"
for name in $(python3 "$here/face_bodies.py" "$@"); do
	python3 "$here/face_build.py" "$name"
	case "$name" in human_m_[123]) python3 "$here/face_hair.py" "$name";; esac
done
python3 "$here/face_cut.py" "$@"
python3 "$here/face_imports.py"
