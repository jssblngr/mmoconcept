#!/bin/sh
# A server and two clients, one of whom falls and gets up as a small light
# (tests/wisp_peers.gd). About half a minute.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((33000 + $$ % 10000))
godot --headless -s tests/wisp_peers.gd -- "port=$port" server dev hour=12 "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
godot --headless -s tests/wisp_peers.gd -- "port=$port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
mara=$!
ok=0
godot --headless -s tests/wisp_peers.gd -- "port=$port" client name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 || ok=1
wait "$mara" || ok=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || ok=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
if [ ! -f "$XDG_DATA_HOME/doneMara" ] || [ ! -f "$XDG_DATA_HOME/doneThorn" ]; then exit 1; fi
echo "Wisp peers: no failures"
exit "$ok"
