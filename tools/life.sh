#!/bin/sh
set -eu
cd "$(dirname "$0")/../game"
export LIFE_TEST="$(mktemp -d /tmp/kettlewick.XXXXXXXX)"
export XDG_DATA_HOME="$LIFE_TEST"
for phase in hunt resume fallen; do
    godot --headless -s tests/life.gd -- "$phase" --ashore
done
