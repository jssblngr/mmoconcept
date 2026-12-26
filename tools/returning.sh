#!/bin/sh
# The server is closed and started again, and then killed and started again,
# while somebody plays. They must be back in the world by themselves.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((43000 + $$ % 10000))
start() {
    rm -f "$XDG_DATA_HOME/stop"
    # After a crash the lock has to go stale first.
    for i in $(seq 1 40); do
        godot --headless -- server dev "port=$port" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/$1.log" 2>&1 &
        server=$!
        while kill -0 "$server" 2>/dev/null; do
            if grep -q listening "$XDG_DATA_HOME/$1.log"; then return; fi
            sleep .5
        done
        sleep 1
    done
    cat "$XDG_DATA_HOME/$1.log"
    exit 1
}
await() {
    for i in $(seq 1 200); do
        if [ -e "$XDG_DATA_HOME/$1" ]; then return; fi
        if ! kill -0 "$player" 2>/dev/null; then break; fi
        sleep .5
    done
    cat "$XDG_DATA_HOME/player.log"
    exit 1
}
trap 'touch "$XDG_DATA_HOME/stop"; kill "$player" 2>/dev/null || true' EXIT
player=""
start first
godot --headless -s tests/returning.gd -- client name=Mara "port=$port" >"$XDG_DATA_HOME/player.log" 2>&1 &
player=$!
await in-closed
touch "$XDG_DATA_HOME/stop"
wait "$server"
start second
await in-killed
kill -9 "$server"
wait "$server" 2>/dev/null || true
start third
await in-done
touch "$XDG_DATA_HOME/stop"
wait "$server"
status=0
wait "$player" || status=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'SCRIPT ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
exit $status
