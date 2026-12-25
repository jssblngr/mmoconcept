#!/bin/sh
# What a crowd costs the server, without a network, and which functions the
# time goes to (tests/weigh.gd, where the options are explained).
#   sh tools/weigh.sh [many=100] [way=mixed|crowd|hunt] [ticks=600] [top=45]
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
port=$((6200 + $$ % 3000))
godot --headless -s tests/weigh.gd -- "$@" 2>&1 | grep -E "a tick|ERROR"
godot --headless -s tests/weigh_ear.gd -- "port=$port" "$@" 2>&1 | grep -v "^Godot\|^$" &
ear=$!
sleep 2
godot --headless --remote-debug "tcp://127.0.0.1:$port" --ignore-error-breaks -s tests/weigh.gd -- "$@" >/dev/null 2>&1 || true
wait "$ear"
