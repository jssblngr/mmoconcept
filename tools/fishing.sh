#!/bin/sh
# Fishing in shared play (docs/crafting/fishing.md): a real headless server and two
# clients on the beach, in disposable storage. Takes about two minutes.
# NETEM="delay_ms jitter_ms loss" sends the clients through tools/netem.py.
# PICTURE=/folder has the bystander's client draw what it sees (needs xvfb-run).
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((41000 + $$ % 10000))
client_port=$port
proxy=""
if [ -n "${NETEM:-}" ]; then
    client_port=$((port + 1))
    python3 ../tools/netem.py "$client_port" "$port" $NETEM >"$XDG_DATA_HOME/netem.txt" 2>&1 &
    proxy=$!
fi
draw="godot --headless"
wants=""
if [ -n "${PICTURE:-}" ]; then
    draw="xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --rendering-driver opengl3 --resolution 1280x720"
    wants="picture=$PICTURE"
fi
trap 'touch "$XDG_DATA_HOME/stop"; [ -n "$proxy" ] && kill "$proxy" 2>/dev/null; true' EXIT
godot --headless -s tests/fishing_peers.gd -- "port=$port" server dev hour=12 "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
status=0
godot --headless -s tests/fishing_peers.gd -- "port=$client_port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
eval "$draw" -s tests/fishing_peers.gd -- "port=$client_port" client name=Thorn $wants >"$XDG_DATA_HOME/thorn.log" 2>&1 &
second=$!
wait "$first" || status=1
wait "$second" || status=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || status=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log | grep -v 'TLS handshake error'; then exit 1; fi
exit $status
