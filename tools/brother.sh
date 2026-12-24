#!/bin/sh
# Chum's brother in shared play: a real headless server and two real clients
# beside him, one of them asking for what no client should (tests/brother_peers.gd).
# Disposable storage. About a minute.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((26000 + $$ % 6000))
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
godot --headless -s tests/brother_peers.gd -- "port=$port" server dev hour=12 "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
status=0
godot --headless -s tests/brother_peers.gd -- "port=$port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
godot --headless -s tests/brother_peers.gd -- "port=$port" client name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 &
second=$!
wait "$first" || status=1
wait "$second" || status=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || status=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
if ! cmp "$XDG_DATA_HOME/Mara heard" "$XDG_DATA_HOME/Thorn heard"; then echo "FAIL they heard different things"; exit 1; fi
echo "Both heard:"; cat "$XDG_DATA_HOME/Mara heard"
exit $status
