#!/bin/sh
# Build every downloadable package into dist/ (ignored by Git).
#
#   sh tools/package.sh [--connect FILE] [--address HOST] [--only clients|servers]
#
# --connect   The connect.cfg your server wrote into its world-data folder.
#             Bundling it lets friends join without typing an address and
#             pins the server's identity from the first launch.
# --address   Replace the address inside that connect.cfg (hostname or IP).
#
# Needs Godot 4.7.2 (GODOT=/path/to/godot, or godot on PATH, or
# /Applications/Godot.app) with the official 4.7.2 export templates.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
connect=""
address=""
only=""
while [ $# -gt 0 ]; do
    case "$1" in
        --connect) connect="$2"; shift 2 ;;
        --address) address="$2"; shift 2 ;;
        --only) only="$2"; shift 2 ;;
        *) echo "Unknown option $1"; exit 1 ;;
    esac
done
engine="${GODOT:-}"
if [ -z "$engine" ]; then
    for candidate in "$(command -v godot || true)" /Applications/Godot.app/Contents/MacOS/Godot "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
        if [ -n "$candidate" ] && [ -x "$candidate" ]; then engine="$candidate"; break; fi
    done
fi
if [ -z "$engine" ] || ! "$engine" --version | grep -q '^4\.7\.2\.'; then
    echo "Godot 4.7.2 not found. Set GODOT=/path/to/godot."
    exit 1
fi
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$root/game/project.godot")
revision=$(git -C "$root" rev-parse --short HEAD 2>/dev/null || echo local)
if [ -n "$(git -C "$root" status --porcelain -- game 2>/dev/null)" ]; then
    revision="$revision-modified"
fi
dist="$root/dist/$version"
work="$dist/work"
rm -rf "$work"
mkdir -p "$work"
echo "Packaging Thrice Owed $version ($revision) into $dist"
cd "$root/game"
"$engine" --headless --import >"$work/import.log" 2>&1 || true
"$engine" --headless -s ../tools/packaging/notices.gd -- "$work/NOTICES.txt" >/dev/null 2>&1

export_preset() {
    echo "  exporting $1"
    if ! "$engine" --headless --export-release "$1" "$2" >"$work/export-$(echo "$1" | tr ' ' '-').log" 2>&1; then
        cat "$work/export-$(echo "$1" | tr ' ' '-').log"
        exit 1
    fi
}

bundle_connect() {
    if [ -z "$connect" ]; then return; fi
    if [ -n "$address" ]; then
        sed "s/^address=.*/address=\"$address\"/" "$connect" >"$1/connect.cfg"
    else
        cp "$connect" "$1/connect.cfg"
    fi
    if ! grep -q '^address="[^"]' "$1/connect.cfg"; then
        echo "connect.cfg has no address. Use --address or set public_address in server.cfg."
        exit 1
    fi
}

finish() {
    # $1 folder, $2 archive name
    cp "$work/NOTICES.txt" "$1/NOTICES.txt"
    # The icons are CC BY, so whoever gets a download has to be able to read whose they are.
    cp "$root/game/CREDITS.md" "$1/CREDITS.txt"
    echo "$version $revision" >"$1/VERSION.txt"
    (cd "$(dirname "$1")" && rm -f "$dist/$2.zip" && zip -qry "$dist/$2.zip" "$(basename "$1")")
    # Each is over a gigabyte unpacked, and all of them at once could fill the disk of the
    # computer GitHub lends. The Mac one stays: the Mac server is made from it.
    case "$2" in ThriceOwed-*-Mac) ;; *) rm -rf "$1" ;; esac
    echo "  wrote dist/$version/$2.zip"
}

if [ "$only" != servers ]; then
    # Windows client: one executable with the game data embedded.
    w="$work/Thrice Owed $version Windows"
    mkdir -p "$w"
    export_preset "Windows" "$w/Thrice Owed.exe"
    cp "$root/docs/player-guide.md" "$w/How to play.txt"
    bundle_connect "$w"
    finish "$w" "ThriceOwed-$version-Windows"

    # macOS client: universal app, ad-hoc signed, not notarized.
    m="$work/Thrice Owed $version Mac"
    mkdir -p "$m"
    export_preset "macOS" "$work/mac.zip"
    (cd "$m" && unzip -q "$work/mac.zip")
    rm "$work/mac.zip"
    cp "$root/docs/player-guide.md" "$m/How to play.txt"
    bundle_connect "$m"
    finish "$m" "ThriceOwed-$version-Mac"

    # Linux client (x86-64).
    x="$work/Thrice Owed $version Linux x86_64"
    mkdir -p "$x"
    export_preset "Linux client" "$x/thrice-owed"
    chmod 755 "$x/thrice-owed"
    cp "$root/docs/player-guide.md" "$x/How to play.txt"
    bundle_connect "$x"
    finish "$x" "ThriceOwed-$version-Linux-x86_64"
fi

if [ "$only" != clients ]; then
    s="$root/tools/packaging/server"
    # For very big battles (native/src/lib.rs). It can only be built on the kind of
    # computer it is for, so a server packaged anywhere else goes without.
    if [ "$(uname -s)" = Linux ] && sh "$root/tools/native.sh" >"$work/native.log" 2>&1; then
        echo "  built the native part for Linux $(uname -m)"
    else
        echo "  no native part: this is not Linux, or Rust is missing. Very big battles are slower."
    fi
    for arch in x86_64 arm64; do
        l="$work/Thrice Owed Server $version Linux $arch"
        mkdir -p "$l"
        if [ "$arch" = x86_64 ]; then preset="Linux server"; else preset="Linux server arm64"; fi
        export_preset "$preset" "$l/clearing-server"
        cp "$s/start.sh" "$s/stop.sh" "$s/admin.sh" "$s/install-linux.sh" "$s/update.sh" "$s/copies.sh" "$s/clearing.service" "$l/"
        cp "$root/docs/host-guide.md" "$l/README.txt"
        if [ -f "$root/native/built/libmelee-linux-$arch.so" ]; then
            mkdir -p "$l/native"
            cp "$root/native/built/libmelee-linux-$arch.so" "$root/native/built/libmelee-linux-$arch.so.sha256" "$root/native/melee.gdextension" "$root/native/NOTICES.txt" "$l/native/"
        fi
        chmod 755 "$l/clearing-server" "$l"/*.sh
        finish "$l" "ThriceOwedServer-$version-Linux-$arch"
    done
    v="$work/Thrice Owed Server $version Windows"
    mkdir -p "$v"
    export_preset "Windows server" "$v/Thrice Owed Server.exe"
    cp "$s/Start Server.bat" "$s/Admin.bat" "$s/Stop Server.bat" "$v/"
    cp "$root/docs/host-guide.md" "$v/README.txt"
    finish "$v" "ThriceOwedServer-$version-Windows"
    # A Mac host runs the client app in server mode beside two launchers.
    if [ -d "$work/Thrice Owed $version Mac/Thrice Owed.app" ]; then
        h="$work/Thrice Owed Server $version Mac"
        mkdir -p "$h"
        cp -R "$work/Thrice Owed $version Mac/Thrice Owed.app" "$h/"
        cp "$s/Start Server.command" "$s/Server Admin.command" "$h/"
        chmod 755 "$h"/*.command
        cp "$root/docs/host-guide.md" "$h/README.txt"
        finish "$h" "ThriceOwedServer-$version-Mac"
    fi
fi
rm -rf "$work"
echo "Done. Archives are in $dist. They are not tracked by Git."
