#!/bin/sh
# Puts the game on an iPhone or iPad that is plugged into this Mac (docs/ios.md).
#
#     sh tools/ios.sh             build it, install it, open it
#     sh tools/ios.sh project     only make the Xcode project, in dist/ios. Works on Linux too
#
# Needs Xcode with an Apple ID signed in (Xcode, Settings, Accounts), a free one will do;
# Godot 4.7.2 with its export templates; and Developer Mode on the phone (Settings, Privacy &
# Security). The team is found by itself. With more than one, say which: TEAM=ABCDE12345.
# Nothing of yours is written into the project: the team goes to Xcode and nowhere else.
set -eu
cd "$(dirname "$0")/.."
mode=${1:-phone}
case "$mode" in phone|project) ;; *) sed -n '2,11p' "$0"; exit 1 ;; esac

engine=${GODOT:-}
if [ -z "$engine" ]; then
    for candidate in "$(command -v godot || true)" /Applications/Godot*.app/Contents/MacOS/Godot "$HOME"/Applications/Godot*.app/Contents/MacOS/Godot; do
        if [ -x "$candidate" ] && "$candidate" --version | grep -q '^4\.7\.2\.'; then engine=$candidate; break; fi
    done
fi
if [ -z "$engine" ]; then
    echo "Place Godot 4.7.2 in Applications as Godot.app, then try again."
    exit 1
fi
case "$(uname)" in
    Darwin) templates="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable" ;;
    *) templates="$HOME/.local/share/godot/export_templates/4.7.2.stable" ;;
esac
if [ ! -f "$templates/ios.zip" ]; then
    echo "The iOS export template is missing. In Godot: Editor, Manage Export Templates, Download and Install."
    exit 1
fi

if [ "$mode" = phone ]; then
    # Before the long part, everything that would stop it at the end.
    if ! xcodebuild -version >/dev/null 2>&1; then
        echo "Xcode is needed, opened once, with: sudo xcode-select -s /Applications/Xcode.app"
        exit 1
    fi
    if [ -z "${TEAM:-}" ]; then
        # The team is the OU of the certificate Xcode made for this Apple ID.
        teams=$(security find-certificate -a -c "Apple Development" -p 2>/dev/null | awk '
            /BEGIN CERTIFICATE/ { pem = "" } { pem = pem $0 "\n" }
            /END CERTIFICATE/ { print pem | "openssl x509 -noout -subject -nameopt multiline"; close("openssl x509 -noout -subject -nameopt multiline") }' |
            sed -n 's/^ *organizationalUnitName *= *//p' | sort -u)
        case "$(printf '%s\n' "$teams" | grep -c .)" in
            1) TEAM=$teams ;;
            0) echo "No signing certificate yet. In Xcode: Settings, Accounts, add your Apple ID, then"
               echo "Manage Certificates, +, Apple Development. After that, run this again."
               exit 1 ;;
            *) echo "More than one team. Run it again with one of these, as TEAM=… sh tools/ios.sh"
               echo "$teams"
               exit 1 ;;
        esac
    fi
    found=$(mktemp /tmp/ios-devices.XXXXXX)
    xcrun devicectl list devices --json-output "$found" >/dev/null 2>&1 || true
    # Into a file, because the sh of a Mac cannot read this inside $( ).
    python3 -I - "$found" >"$found.id" <<'PY'
import json, sys
try:
    devices = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    devices = []
for d in devices:
    kind = d.get("hardwareProperties", {})
    if kind.get("platform") in ("iOS", "iPadOS") and kind.get("reality", "physical") == "physical" \
            and d.get("connectionProperties", {}).get("pairingState") == "paired" \
            and d.get("connectionProperties", {}).get("tunnelState") != "unavailable":
        print(d["identifier"])
        break
PY
    phone=${PHONE:-$(cat "$found.id")}
    rm -f "$found" "$found.id"
    if [ -z "$phone" ]; then
        echo "No iPhone or iPad found. Plug it in, unlock it, and tap Trust. Developer Mode has to be on"
        echo "(Settings, Privacy & Security, Developer Mode). See: xcrun devicectl list devices"
        exit 1
    fi
fi

mkdir -p dist/ios
if [ ! -f game/.godot/global_script_class_cache.cfg ]; then
    echo "Importing, once. This takes some minutes…"
    "$engine" --headless --path game --import >dist/ios/import.log 2>&1
fi
echo "Packing the game…"
rm -rf dist/ios/ThriceOwed dist/ios/ThriceOwed.xcodeproj dist/ios/ThriceOwed.xcframework dist/ios/ThriceOwed.pck
"$engine" --headless --path game --export-release iOS "$PWD/dist/ios/ThriceOwed.xcodeproj" >dist/ios/export.log 2>&1 || true
if [ ! -d dist/ios/ThriceOwed.xcodeproj ] || [ ! -f dist/ios/ThriceOwed.pck ]; then
    grep -E "ERROR|error" dist/ios/export.log | head -20
    echo "It could not be packed. All of it is in dist/ios/export.log."
    exit 1
fi
if [ "$mode" = project ]; then
    echo "The Xcode project is dist/ios/ThriceOwed.xcodeproj. In Xcode, choose your team under Signing."
    exit 0
fi

echo "Building it with Xcode…"
if ! xcodebuild -project dist/ios/ThriceOwed.xcodeproj -scheme ThriceOwed -configuration Release \
        -destination "generic/platform=iOS" -derivedDataPath dist/ios/build -allowProvisioningUpdates \
        DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic PROVISIONING_PROFILE_SPECIFIER= \
        >dist/ios/xcodebuild.log 2>&1; then
    grep -E "error:|requires|No profiles" dist/ios/xcodebuild.log | sort -u | head -20
    echo "Xcode could not build it. All of it is in dist/ios/xcodebuild.log."
    exit 1
fi
app=$(find dist/ios/build/Build/Products/Release-iphoneos -maxdepth 1 -name '*.app' | head -1)
echo "Putting it on the phone…"
xcrun devicectl device install app --device "$phone" "$app"
if ! xcrun devicectl device process launch --device "$phone" org.mmoconcept.kettlewick; then
    echo "It is installed, but didn't open. The first time: on the phone, Settings, General,"
    echo "VPN & Device Management, your Apple ID, Trust. Then open Thrice Owed there."
fi
