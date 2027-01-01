#!/bin/sh
# Production-mode dedicated server on loopback with disposable storage,
# driven by an adversarial raw-protocol client (tests/online.gd). Covers
# transport, versions, invitations, sign-in, lockout, ownership, takeover,
# resume, malformed input, flooding, rate limits and restart.
#
# PACKAGE=/path/to/extracted/linux/server/folder runs the same checks
# against an exported server package instead of the editor binary.
set -eu
cd "$(dirname "$0")/../game"
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
data="$XDG_DATA_HOME/world"
mkdir -p "$data"
port=$((36000 + $$ % 10000))
cat >"$data/server.cfg" <<CFG
[server]
bind_address="127.0.0.1"
port=$port
registration="invite"
password_iterations=20000
auth_per_minute=40
CFG
# Open questions go to a pretend service that tests/online.gd runs.
cat >"$data/voices.cfg" <<CFG
[voices]
enabled=true
key="test-key"
url="http://127.0.0.1:$((port + 1))/v1/messages"
CFG
echo "Isolated results in $XDG_DATA_HOME"
start() {
    rm -f "$XDG_DATA_HOME/stop"
    if [ -n "${PACKAGE:-}" ]; then
        "$PACKAGE/clearing-server" --headless -- server "data=$data" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/$1.log" 2>&1 &
    else
        godot --headless -- server "data=$data" "stop=$XDG_DATA_HOME/stop" >"$XDG_DATA_HOME/$1.log" 2>&1 &
    fi
    server=$!
    for i in $(seq 1 40); do
        if grep -q listening "$XDG_DATA_HOME/$1.log"; then return; fi
        sleep 1
    done
    cat "$XDG_DATA_HOME/$1.log"
    exit 1
}
stop() {
    touch "$XDG_DATA_HOME/stop"
    wait "$server"
}
admin() {
    if [ -n "${PACKAGE:-}" ]; then
        "$PACKAGE/admin.sh" "data=$data" "$@" 2>/dev/null | grep -v "^Godot\|^World data\|^$"
    else
        godot --headless -- admin "data=$data" "$@" 2>/dev/null | grep -v "^Godot\|^World data\|^$"
    fi
}
trap 'touch "$XDG_DATA_HOME/stop"' EXIT
# Two stars that are out already, and one that isn't yet (new_stars.gd).
minute=$(( ($(date +%s) / 6000 - 56) * 1440 + $(date +%s) % 6000 * 1440 / 6000 ))
echo "{\"stars\":[[40000,12345,$((minute - 2))],[41000,2345,$((minute - 1))],[42000,345,$((minute + 900))]]}" >"$data/sky.json"
start first
admin invite 1 1 online-test | sed -n 's/^Invitation code: \([A-Z0-9-]*\).*/\1/p' >"$data/invite.txt"
admin invite 5 1 online-test | sed -n 's/^Invitation code: \([A-Z0-9-]*\).*/\1/p' >"$data/invite2.txt"
status=0
godot --headless -s tests/online.gd -- "port=$port" "data=$data" phase=first >"$XDG_DATA_HOME/client1.log" 2>&1 || status=1
admin status >"$XDG_DATA_HOME/status.txt"
stop
# And then with everybody allowed to go anywhere at once (world.gd teleports).
echo "teleport=true" >>"$data/server.cfg"
start second
# While it runs: made beside the world, and the admin tool waits for it.
admin backup >"$XDG_DATA_HOME/backup.txt"
if ! grep -q "Backup written" "$XDG_DATA_HOME/backup.txt" || ! grep -q "Backup .*-manual.zip in " "$XDG_DATA_HOME/second.log"; then echo "FAIL a backup while it runs"; status=1; fi
godot --headless -s tests/online.gd -- "port=$port" "data=$data" phase=second >"$XDG_DATA_HOME/client2.log" 2>&1 || status=1
stop
cat "$XDG_DATA_HOME"/first.log "$XDG_DATA_HOME"/status.txt "$XDG_DATA_HOME"/client1.log "$XDG_DATA_HOME"/second.log "$XDG_DATA_HOME"/client2.log
if grep -E 'SCRIPT ERROR|FAIL' "$XDG_DATA_HOME"/*.log; then exit 1; fi
if [ "$(ls "$data"/backups/*-stop.zip | wc -l)" -ne 2 ]; then echo "FAIL a backup when it closes"; exit 1; fi
if grep -q "embers in the grate\|birch bark letters" "$XDG_DATA_HOME"/*.log "$data"/accounts/*.json; then echo "FAIL plaintext password found"; exit 1; fi
exit $status
