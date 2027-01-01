#!/bin/bash
# Double-click to copy the server's backups to this Mac. The first time it asks which
# server, and from then on it also does it by itself every night.
exec sh "$(dirname "$0")/tools/backup.sh"
