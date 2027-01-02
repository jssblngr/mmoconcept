#!/bin/sh
# A book read in shared play: a real headless server and two real clients
# (tests/books_peers.gd). Disposable storage. About half a minute.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
port=$((21000 + $$ % 6000))
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
godot --headless -s tests/books_peers.gd -- "port=$port" server dev hour=12 "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
status=0
for who in Mara Thorn; do
    godot --headless -s tests/books_peers.gd -- "port=$port" client "name=$who" >"$XDG_DATA_HOME/$who.log" 2>&1 &
    eval "$who=\$!"
done
wait "$Mara" || status=1
wait "$Thorn" || status=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || status=1
cat "$XDG_DATA_HOME"/*.log
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
# What the server wrote down, and for whom.
if [ "$(grep -rls --include='*.json' '"read":\["first_winter"\]' "$XDG_DATA_HOME" | wc -l)" != 1 ]; then echo "FAIL not in Mara's save, or not only there"; exit 1; fi
echo "Books peers failures 0"
exit $status
