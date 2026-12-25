#!/bin/sh
# How many people one server holds: a real server process and real encrypted
# clients on loopback, with disposable storage (tests/throng.gd).
#   sh tools/throng.sh [many=100] [way=mixed|crowd|hunt] [seconds=20]
# PACKAGE=/path/to/extracted/linux/server/folder measures an exported server,
# which is what a host really runs and is quicker than the editor.
# The clients run on the same computer, so leave it alone meanwhile, and give
# it four cores or more. They say so when they were too slow themselves.
# A development server, so that they may all sign in at once.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
data="$XDG_DATA_HOME/world"
mkdir -p "$data"
port=$((37000 + $$ % 10000))
parts=2
many=100
for arg in "$@"; do
    case "$arg" in many=*) many=${arg#many=} ;; doors=*) doors=${arg#doors=} ;; parts=*) parts=${arg#parts=} ;; esac
done
cat >"$data/server.cfg" <<CFG
[server]
bind_address="127.0.0.1"
port=$port
max_players=$many
max_connections=$((many + 60))
doors=${doors:-0}
password_iterations=20000
auth_per_minute=1000
CFG
godot --headless -s tests/throng.gd -- prepare "data=$data" "$@" 2>&1 | grep -E "Prepared|ERROR"
if [ -n "${PACKAGE:-}" ]; then
    "$PACKAGE/clearing-server" --headless -- server dev "data=$data" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
else
    godot --headless -- server dev "data=$data" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/server.log" 2>&1 &
fi
server=$!
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
for i in $(seq 1 60); do
    if grep -q listening "$XDG_DATA_HOME/server.log"; then break; fi
    if [ "$i" = 60 ] || grep -q "SCRIPT ERROR" "$XDG_DATA_HOME/server.log"; then
        head -n 20 "$XDG_DATA_HOME/server.log"
        kill "$server"
        exit 1
    fi
    sleep 1
done
part=0
clients=""
while [ "$part" -lt "$parts" ]; do
    godot --headless -s tests/throng.gd -- play "data=$data" "port=$port" "$@" "part=$part" "parts=$parts" >"$XDG_DATA_HOME/part$part.log" 2>&1 &
    clients="$clients $!"
    part=$((part + 1))
done
# Ask the server itself towards the end, while they are all still about.
seconds=20
for arg in "$@"; do
    case "$arg" in seconds=*) seconds=${arg#seconds=} ;; esac
done
until [ "$(ls "$data" | grep -c '^in[0-9]')" -ge "$parts" ] || ! kill -0 $clients 2>/dev/null; do sleep 1; done
spent() { ps -o cputimes= -p "$server"; }
before=$(spent)
sleep "$seconds"
echo "Server used $(( ($(spent) - before) * 100 / seconds ))% of one core in all, network, encryption and saving included"
godot --headless -- admin "data=$data" status 2>/dev/null | grep -E "in the world|Load|Beside" || true
ps -o rss= -p "$server" | awk '{printf "Server memory %d MB\n",$1/1024}'
status=0
for c in $clients; do wait "$c" || status=1; done
touch "$XDG_DATA_HOME/stop"
wait "$server" || true
grep -hE "Share|Heard|themselves|ERROR" "$XDG_DATA_HOME"/part*.log | sort | uniq -c | sort -rn | sed "s/^ *1 //" | head -20 || true
if grep -hE "SCRIPT ERROR|FAIL" "$XDG_DATA_HOME"/*.log >"$XDG_DATA_HOME/wrong"; then sort "$XDG_DATA_HOME/wrong" | uniq -c | sort -rn | head -10; status=1; fi
echo "Logs in $XDG_DATA_HOME"
exit $status
