#!/bin/sh
# The moonstone amulet of a closed beta (game/amulet.gd) in shared play: a real server with
# beta_bonus=25 and a real client who becomes a Fighter, the host's reset-ranks for one
# of them while they play and for everyone once it is stopped, and then the same world
# after the beta. Disposable storage. About half a minute.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
data="$XDG_DATA_HOME/world"
mkdir -p "$data"
port=$((23000 + $$ % 6000))
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
start() {
    printf '[server]\nbeta_bonus=%s\n' "$1" >"$data/server.cfg"
    rm -f "$XDG_DATA_HOME/stop"
    godot --headless -s tests/amulet_peers.gd -- "port=$port" "data=$data" server dev hour=12 "stop=$XDG_DATA_HOME/stop" $3 >"$XDG_DATA_HOME/$2.log" 2>&1 &
    server=$!
    for i in $(seq 1 40); do
        if grep -q listening "$XDG_DATA_HOME/$2.log"; then break; fi
        sleep 1
    done
}
stop() {
    touch "$XDG_DATA_HOME/stop"
    wait "$server" || status=1
}
admin() {
    godot --headless -- admin "data=$data" "$@" 2>/dev/null
}
expect() {
    if ! grep -q "$1" "$XDG_DATA_HOME/$2"; then echo "FAIL $2 should say: $1"; status=1; fi
}
status=0
start 25 first ""
godot --headless -s tests/amulet_peers.gd -- "port=$port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
mara=$!
for i in $(seq 1 60); do
    if [ -e "$XDG_DATA_HOME/trained" ] || ! kill -0 "$mara" 2>/dev/null; then break; fi
    sleep 1
done
admin reset-ranks everyone >"$XDG_DATA_HOME/refused.txt"
expect "Stop the server first" refused.txt
admin reset-ranks Mara >"$XDG_DATA_HOME/one.txt"
expect "Mara begins again without ranks" one.txt
wait "$mara" || status=1
stop
expect "teaches 25 times as much" first.log
admin reset-ranks everyone >"$XDG_DATA_HOME/all.txt"
expect "Without ranks again: 0. Had none: 1" all.txt
ls "$data"/backups/*ranks* >/dev/null || { echo "FAIL no backup before it"; status=1; }
start 1 second later
godot --headless -s tests/amulet_peers.gd -- "port=$port" client name=Mara later >"$XDG_DATA_HOME/again.log" 2>&1 || status=1
stop
if grep -q "Closed beta" "$XDG_DATA_HOME/second.log"; then echo "FAIL the beta goes on"; status=1; fi
cat "$XDG_DATA_HOME"/*.log "$XDG_DATA_HOME"/*.txt | grep -v "^Pass $"
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log | grep -v 'TLS handshake error'; then exit 1; fi
[ "$status" -eq 0 ] && echo "Amulet peers failures 0"
exit $status
