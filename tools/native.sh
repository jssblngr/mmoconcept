#!/bin/sh
# Build the native part of a big battle for this computer (native/src/lib.rs):
#   sh tools/native.sh
# Only a server with a great many people in one fight is better for it, and it finds it
# by itself. Everything works without. It needs Rust from https://rustup.rs, and once the
# internet, for the one library it is written with. The first time takes some minutes.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
if ! command -v cargo >/dev/null; then
    [ -x "$HOME/.cargo/bin/cargo" ] && PATH="$HOME/.cargo/bin:$PATH"
fi
if ! command -v cargo >/dev/null; then
    echo "Rust is not on this computer. Get it from https://rustup.rs, or go without: only very big battles are slower."
    exit 1
fi
machine="$(uname -m)"
case "$machine" in aarch64) machine=arm64 ;; esac
case "$(uname -s)" in
    Linux) made=libmelee.so; name="libmelee-linux-$machine.so" ;;
    Darwin) made=libmelee.dylib; name=libmelee-macos.dylib ;;
    MINGW*|MSYS*|CYGWIN*) made=melee.dll; name="melee-windows-$machine.dll" ;;
    *) echo "No native part for $(uname -s)."; exit 1 ;;
esac
cd "$root/native"
cargo build --release --locked
mkdir -p built
# Beside the old one first, so that a server running with that one is left in peace.
cp "target/release/$made" "built/$name.new"
if command -v sha256sum >/dev/null; then sum="sha256sum"; else sum="shasum -a 256"; fi
(cd built && $sum "$name.new" | sed 's/ .*//') >"built/$name.sha256"
mv -f "built/$name.new" "built/$name"
cp melee.gdextension built/
echo "Built native/built/$name. A server started from now on uses it."
