#!/bin/sh
# Run The Clearing server in this terminal. Type stop and press Return, or
# press Ctrl+C, to save everyone, back up and close. World data lives in
# world-data/ beside this script. Extra words are passed to the server,
# for example: ./start.sh port=32733
cd "$(dirname "$0")"
# Keep Godot's own cache and logs with the world data, not in a home folder.
export XDG_DATA_HOME="$PWD/world-data/engine"
# Godot would close at once on Ctrl+C without saving, so the server ignores
# it and this script asks it to stop properly instead.
( trap '' INT; exec ./clearing-server --headless -- server "$@" ) <&0 &
server=$!
trap 'echo; echo "Saving and closing…"; ./clearing-server --headless -- admin stop >/dev/null 2>&1' INT TERM HUP
while kill -0 "$server" 2>/dev/null; do
    wait "$server"
done
