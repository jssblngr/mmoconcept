#!/bin/bash
# Double-click to run The Clearing server on this Mac. Type stop and press
# Return, or press Ctrl+C, to save everyone and close. World data lives in
# world-data beside this file. Keep the Mac awake while friends play.
cd "$(dirname "$0")"
app="The Clearing.app/Contents/MacOS/The Clearing"
( trap '' INT; exec caffeinate -i "$app" --headless -- server data="$PWD/world-data" "$@" ) <&0 &
server=$!
trap 'echo; echo "Saving and closing…"; "$app" --headless -- admin data="$PWD/world-data" stop >/dev/null 2>&1' INT TERM HUP
while kill -0 "$server" 2>/dev/null; do
    wait "$server"
done
