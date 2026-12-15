#!/bin/bash
set -eu
cd "$(dirname "$0")"
if ! command -v python3 >/dev/null; then
    echo "This reader needs Python 3.9 or newer from python.org."
    exit 1
fi
if [ "$#" -eq 0 ] && [ -t 0 ]; then
    echo "Press Return for 30 priority pages or type all for the full index."
    echo "The full run may take hours. Completed pages are cached."
    read -r choice
    if [ "$choice" = all ]; then set -- --all; fi
fi
python3 tools/puddleopedia.py "$@"
