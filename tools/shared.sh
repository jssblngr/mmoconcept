#!/bin/sh
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((33000 + $$ % 10000))
# NETEM="delay_ms jitter_ms loss" routes clients through tools/netem.py,
# for example NETEM="40 10 0.01" for a typical home internet path.
client_port=$port
proxy=""
if [ -n "${NETEM:-}" ]; then
    client_port=$((port + 1))
    python3 ../tools/netem.py "$client_port" "$port" $NETEM >"$XDG_DATA_HOME/netem.txt" 2>&1 &
    proxy=$!
fi
run_peer() {
    godot --headless -s tests/peers.gd -- "port=$client_port" "$@"
}
# The hour is held, so the villagers stand in the same places on every run.
start() {
    godot --headless -s tests/peers.gd -- "port=$port" server dev hour=12 "stop=$XDG_DATA_HOME/$1" "$1" >"$XDG_DATA_HOME/$1.log" 2>&1 &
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
trap 'touch "$XDG_DATA_HOME/stage" "$XDG_DATA_HOME/restart"; [ -n "$proxy" ] && kill "$proxy" 2>/dev/null; true' EXIT
start stage
run_peer client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
run_peer client name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 &
second=$!
wait "$first"
wait "$second"
stop stage
start restart
run_peer client name=Mara resume >"$XDG_DATA_HOME/resume.log" 2>&1
run_peer client name=Thorn resume >"$XDG_DATA_HOME/healer.log" 2>&1
stop restart
if [ -n "$proxy" ]; then kill "$proxy"; wait "$proxy" 2>/dev/null || true; cat "$XDG_DATA_HOME/netem.txt"; proxy=""; fi
cat "$XDG_DATA_HOME"/*.log
# Over an impaired link the server logs DTLS handshakes that failed on lost
# or reordered packets. Clients retry them; every other error still fails.
if [ -n "${NETEM:-}" ]; then
    if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log | grep -v 'TLS handshake error'; then exit 1; fi
elif grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
godot --headless -s tests/shared.gd
