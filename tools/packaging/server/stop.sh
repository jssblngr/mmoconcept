#!/bin/sh
# Save everyone, back up and close a running server, then wait for it.
cd "$(dirname "$0")"
# Keep Godot's own cache and logs with the world data, not in a home folder.
export XDG_DATA_HOME="$PWD/world-data/engine"
./clearing-server --headless -- admin stop 2>/dev/null | grep -v '^Godot\|^World data\|^$'
for i in $(seq 1 60); do
    [ -f world-data/server.lock ] || exit 0
    sleep 1
done
echo "The server did not close within a minute. Check its terminal window, or on Linux: journalctl -u clearing"
exit 1
