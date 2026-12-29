#!/bin/sh
# A friend who walks along in their sleep (server/lucid.gd): a real headless server
# and two clients in disposable storage. About a minute.
# Run it by itself: a crowded computer skips steps, and that looks like a fault.
# NETEM="delay_ms jitter_ms loss" sends the clients through tools/netem.py.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((26000 + $$ % 10000))
client_port=$port
proxy=""
if [ -n "${NETEM:-}" ]; then
    client_port=$((port + 1))
    python3 ../tools/netem.py "$client_port" "$port" $NETEM >"$XDG_DATA_HOME/netem.txt" 2>&1 &
    proxy=$!
fi
trap 'touch "$XDG_DATA_HOME/stop"; [ -n "$proxy" ] && kill "$proxy" 2>/dev/null; true' EXIT
godot --headless -s tests/lucid_peers.gd -- "port=$port" server dev hour=12 season=summer weather=clear "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
status=0
godot --headless -s tests/lucid_peers.gd -- "port=$client_port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
godot --headless -s tests/lucid_peers.gd -- "port=$client_port" client name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 || status=1
# They come back once the hound has fallen, and Mara is far from where they signed out.
while kill -0 "$first" 2>/dev/null && [ ! -e "$XDG_DATA_HOME/far" ] && [ ! -e "$XDG_DATA_HOME/failed" ]; do sleep 1; done
godot --headless -s tests/lucid_peers.gd -- "port=$client_port" client name=Thorn again >"$XDG_DATA_HOME/again.log" 2>&1 || status=1
wait "$first" || status=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || status=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log | grep -v 'TLS handshake error'; then exit 1; fi
exit $status
