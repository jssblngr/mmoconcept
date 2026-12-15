#!/bin/sh
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((33000 + $$ % 10000))
run_peer() {
    godot --headless -s tests/peers.gd -- "port=$port" "$@"
}
start() {
    run_peer server "stop=$XDG_DATA_HOME/$1" "$1" >"$XDG_DATA_HOME/$1.log" 2>&1 &
    server=$!
    for i in $(seq 1 40); do
        if grep -q listening "$XDG_DATA_HOME/$1.log"; then return; fi
        sleep 1
    done
    exit 1
}
stop() {
    touch "$XDG_DATA_HOME/$1"
    wait "$server"
}
trap 'touch "$XDG_DATA_HOME/stage" "$XDG_DATA_HOME/restart"' EXIT
start stage
run_peer client auto name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
run_peer client auto name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 &
second=$!
wait "$first"
wait "$second"
stop stage
start restart
run_peer client auto name=Mara resume >"$XDG_DATA_HOME/resume.log" 2>&1
run_peer client auto name=Thorn resume >"$XDG_DATA_HOME/healer.log" 2>&1
stop restart
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
godot --headless -s tests/shared.gd
