#!/bin/sh
# Animation library trial, end to end. See docs/animation-trial.md.
#
#   sh tools/animation_trial.sh <universal_animation_librarystandard.zip> <work dir> [out dir]
#
# Needs: bpy 5.3.1 in /tmp/bpyenv (or BPY=python with bpy), Godot 4.7.2 as $GODOT,
# Pillow, ffmpeg, and xvfb-run when there is no display. Nothing is written into
# game/: the game is copied into <work dir>/game and only that copy gets the
# one-line stride hook the probe needs. The pack is never copied into the repository.
set -eu
ZIP=$1
WORK=$2
OUT=${3:-$WORK/assembled}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BPY=${BPY:-/tmp/bpyenv/bin/python}
GODOT=${GODOT:-godot}
SHA=18ff1a7215f4852b320203e8aaf02a1578b5c8eef9027fbaedfcedc7b85a3ac2

case "$WORK" in "$ROOT"/game*) echo "work dir must be outside game/"; exit 1;; esac
echo "$SHA  $ZIP" | sha256sum -c -
mkdir -p "$WORK/pack" "$WORK/trial" "$WORK/frames"
python3 -I -c "import sys, zipfile; z = zipfile.ZipFile(sys.argv[1]); assert all('..' not in n and not n.startswith('/') for n in z.namelist()); z.extractall(sys.argv[2])" "$ZIP" "$WORK/pack"
GLB="$WORK/pack/Animation Library[Standard]/Godot/AnimationLibrary_Godot_Standard.glb"

# 1. Retarget and measure in Blender.
"$BPY" -I "$ROOT/tools/animation_trial.py" -- "$GLB" "$WORK/trial"

# 2. A scratch copy of the game with the stride hook, imported once.
rm -rf "$WORK/game"
cp -r "$ROOT/game" "$WORK/game"
sed -i 's/	var gait: Array = Character.GAIT\[body\]/	var gait: Array = gait_override if gait_override else Character.GAIT[body]/' "$WORK/game/traveler.gd"
sed -i 's/^var previous_flash := 0.0$/var previous_flash := 0.0\nvar gait_override: Array = []/' "$WORK/game/traveler.gd"
grep -q "gait_override if gait_override" "$WORK/game/traveler.gd"
cp "$ROOT/tools/animation_trial_probe.gd" "$ROOT/tools/animation_trial_render.gd" "$WORK/game/tests/"
"$GODOT" --headless --path "$WORK/game" --import >/dev/null 2>&1 || true

# 3. Measurements through the game's driver, then the review frames.
"$GODOT" --headless --path "$WORK/game" -s tests/animation_trial_probe.gd -- "$WORK/trial"
RUN=""
[ -z "${DISPLAY:-}" ] && RUN="xvfb-run -a -s '-screen 0 1280x720x24'"
eval $RUN "$GODOT" --audio-driver Dummy --rendering-driver opengl3 --resolution 1280x720 \
    --path "$WORK/game" -s tests/animation_trial_render.gd -- "$WORK/trial" "$WORK/frames"

# 4. Sheets and videos.
python3 "$ROOT/tools/animation_trial_assemble.py" "$WORK/frames" "$OUT"
