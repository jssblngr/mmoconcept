#!/bin/sh
# Server administration. With no words it opens an admin> prompt.
#   ./admin.sh invite            one invitation code for a friend
#   ./admin.sh status            who is online
#   ./admin.sh help              every command
# Works whether the server is running or stopped.
cd "$(dirname "$0")"
# Keep Godot's own cache and logs with the world data, not in a home folder.
export XDG_DATA_HOME="$PWD/world-data/engine"
exec ./clearing-server --headless -- admin "$@"
