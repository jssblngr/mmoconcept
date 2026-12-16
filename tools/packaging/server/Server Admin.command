#!/bin/bash
# Double-click for an admin> prompt. Type invite for a friend's code.
cd "$(dirname "$0")"
exec "The Clearing.app/Contents/MacOS/The Clearing" --headless -- admin data="$PWD/world-data" "$@"
