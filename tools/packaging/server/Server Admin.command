#!/bin/bash
# Double-click for an admin> prompt. Type invite for a friend's code.
cd "$(dirname "$0")"
exec "Thrice Owed.app/Contents/MacOS/Thrice Owed" --headless -- admin data="$PWD/world-data" "$@"
