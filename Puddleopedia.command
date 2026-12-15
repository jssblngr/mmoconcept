#!/bin/bash
set -eu
cd "$(dirname "$0")"
if ! command -v python3 >/dev/null; then
    echo "This reader needs Python 3.9 or newer from python.org."
    exit 1
fi
if [ "$#" -eq 0 ] && [ -t 0 ]; then
    echo "Type entries for encyclopedia articles, all for the full index, or press Return for 30 pages."
    echo "The full run may take hours. Completed pages are cached."
    read -r choice
    case "$choice" in
        entries|all) set -- "--$choice" ;;
    esac
fi
python3 tools/puddleopedia.py "$@"
