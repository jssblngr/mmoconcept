#!/bin/sh
# A game master in shared play (server/gm.gd): a real headless server and two clients in
# disposable storage, and the server's own console to make one and to end it. Under a minute.
# Run it by itself: a crowded computer skips steps, and that looks like a fault.
# NETEM="delay_ms jitter_ms loss" sends the clients through tools/netem.py.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
echo "Isolated results in $XDG_DATA_HOME"
data="$XDG_DATA_HOME/world"
mkdir -p "$data"
port=$((26000 + $$ % 10000))
client_port=$port
proxy=""
if [ -n "${NETEM:-}" ]; then
    client_port=$((port + 1))
    python3 ../tools/netem.py "$client_port" "$port" $NETEM >"$XDG_DATA_HOME/netem.txt" 2>&1 &
    proxy=$!
fi
trap 'touch "$XDG_DATA_HOME/stop"; [ -n "$proxy" ] && kill "$proxy" 2>/dev/null; true' EXIT
console() {
    godot --headless -- admin "data=$data" "$@" 2>/dev/null | grep -v "^Godot\|^World data\|^$" >>"$XDG_DATA_HOME/console.txt"
}
# Until there is a file of that name, or something has gone wrong.
await() {
    while [ ! -e "$XDG_DATA_HOME/$1" ] && [ ! -e "$XDG_DATA_HOME/failed" ] && kill -0 "$first" 2>/dev/null; do sleep 1; done
}
godot --headless -- server dev hour=12 season=summer weather=clear "data=$data" "port=$port" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
server=$!
for i in $(seq 1 40); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    sleep 1
done
status=0
godot --headless -s tests/gm_peers.gd -- "port=$client_port" client name=Mara >"$XDG_DATA_HOME/mara.log" 2>&1 &
first=$!
godot --headless -s tests/gm_peers.gd -- "port=$client_port" client name=Thorn >"$XDG_DATA_HOME/thorn.log" 2>&1 &
second=$!
await Mara
await Thorn
console gm mara
await away
console gm mara off
wait "$first" || status=1
wait "$second" || status=1
touch "$XDG_DATA_HOME/stop"
wait "$server" || status=1
cat "$XDG_DATA_HOME"/*.log "$XDG_DATA_HOME/console.txt"
if grep -E 'ERROR|FAIL' "$XDG_DATA_HOME"/*.log | grep -v 'TLS handshake error'; then exit 1; fi
# What was done is written down, with who did it, and what was refused once.
for line in "GM Mara (mara) · can’t be hurt" "GM Mara (mara) · goes to “Fort Rostock, inside”" "GM Mara (mara) · brings Thorn to them" "GM Mara (mara) · says to everybody: The gate opens at dusk." \
    "GM Mara (mara) · goes unseen" "GM Mara (mara) · arrives unseen" "GM Mara (mara) · can be seen again" "GM Mara (mara) · sends Thorn to " "GM Mara (mara) · puts Thorn behind bars in the gaol for 30 minutes" "GM Mara (mara) · puts Thorn in solitary in the gaol for 30 minutes" "GM Mara (mara) · lets Thorn out of the gaol" "GM Mara (mara) · the sky is held at storm" "GM Mara (mara) · sends Thorn away for ten minutes" "Refused · Thorn (thorn) asked for what only a game master may do"; do
    if [ "$(grep -cF "$line" "$XDG_DATA_HOME/server.log")" != 1 ]; then echo "FAIL not in the log once: $line"; exit 1; fi
done
exit $status
