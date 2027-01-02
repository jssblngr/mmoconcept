#!/bin/sh
# Puts the game on an iPhone or iPad: one that is plugged into this Mac, or everybody's
# through TestFlight (docs/ios.md).
#
#     sh tools/ios.sh             build it, install it, open it
#     sh tools/ios.sh testflight  build it and send it to Apple, for TestFlight
#     sh tools/ios.sh project     only make the Xcode project, in dist/ios. Works on Linux too
#     sh tools/ios.sh archive     build it as for TestFlight, unsigned, and send it nowhere
#
# Needs Xcode with an Apple ID signed in (Xcode, Settings, Accounts), a free one will do;
# Godot 4.7.2 with its export templates; and Developer Mode on the phone (Settings, Privacy &
# Security). The team is found by itself. With more than one, say which: TEAM=ABCDE12345.
# Nothing of yours is written into the project: the team goes to Xcode and nowhere else.
#
# testflight needs Apple's paid membership and the app's page in App Store Connect, once.
# It signs in as Xcode does, or with a key from App Store Connect in APPLE_KEY_FILE,
# APPLE_KEY_ID and APPLE_ISSUER_ID, which is how GitHub does it (.github/workflows/release.yml).
# Every build tells Apple that its encryption needs no papers: the creator's answer, with the
# reasons and when it stops being true in docs/releasing.md. EXEMPT=no leaves it out, and then
# they ask about that build.
# PACKED=yes takes what "project" made before, and then Godot isn't needed.
set -eu
cd "$(dirname "$0")/.."
mode=${1:-phone}
case "$mode" in phone|testflight|project|archive) ;; *) sed -n '2,22p' "$0"; exit 1 ;; esac
project=dist/ios/ThriceOwed.xcodeproj

if [ -z "${PACKED:-}" ]; then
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
elif [ ! -d "$project" ]; then
    echo "There is no $project. Make it first: sh tools/ios.sh project"
    exit 1
fi

# Before the long part, everything that would stop it at the end.
if [ "$mode" != project ]; then
    if ! xcodebuild -version >/dev/null 2>&1; then
        echo "Xcode is needed, opened once, with: sudo xcode-select -s /Applications/Xcode.app"
        exit 1
    fi
fi
if [ "$mode" = testflight ] && [ "$(xcodebuild -version | sed -n 's/^Xcode \([0-9]*\).*/\1/p')" -lt 26 ]; then
    echo "Apple takes only what Xcode 26 or newer has built. This is $(xcodebuild -version | head -1)."
    exit 1
fi
key=""
if [ "$mode" = testflight ] && [ -n "${APPLE_KEY_ID:-}${APPLE_ISSUER_ID:-}${APPLE_KEY_FILE:-}" ]; then
    if [ -z "${APPLE_KEY_ID:-}" ] || [ -z "${APPLE_ISSUER_ID:-}" ] || [ ! -s "${APPLE_KEY_FILE:-/nowhere}" ] || [ -z "${TEAM:-}" ]; then
        echo "With a key all four are needed: APPLE_KEY_FILE, APPLE_KEY_ID, APPLE_ISSUER_ID and TEAM."
        exit 1
    fi
    key=yes
fi
if [ "$mode" = phone ] || [ "$mode" = testflight ]; then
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
fi
if [ "$mode" = phone ]; then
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
if [ -z "${PACKED:-}" ]; then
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
fi
if [ "$mode" = project ]; then
    echo "The Xcode project is dist/ios/ThriceOwed.xcodeproj. In Xcode, choose your team under Signing."
    exit 0
fi

said() { grep -E "error:|requires|No profiles|ERROR ITMS" "$1" | sort -u | head -20; }

if [ "$mode" != phone ]; then
    version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
    # Apple wants another number for every build it is sent, and a higher one. So: when.
    build=$(date -u +%Y%m%d).$(( $(date -u +%H | sed 's/^0//') * 60 + $(date -u +%M | sed 's/^0//') ))
    # Apple's question about encryption, answered here and not left to what Godot would say.
    python3 -I - dist/ios/ThriceOwed/ThriceOwed-Info.plist "${EXEMPT:-yes}" <<'PY'
import plistlib, sys
path, exempt = sys.argv[1:]
about = plistlib.load(open(path, "rb"))
about.pop("ITSAppUsesNonExemptEncryption", None)
# Nor does it take an empty reason for using the camera well, and the game doesn't use it.
for key in [k for k, v in about.items() if k.endswith("UsageDescription") and not v]:
    del about[key]
if exempt == "yes":
    about["ITSAppUsesNonExemptEncryption"] = False
plistlib.dump(about, open(path, "wb"))
PY
    archive=dist/ios/ThriceOwed.xcarchive
    rm -rf "$archive"
    echo "Building $version ($build) with Xcode…"
    # Without an account on this computer nothing can be signed yet. Then that is done as it is sent.
    if [ "$mode" = archive ] || [ -n "$key" ]; then
        set -- CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=
    else
        set -- -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic PROVISIONING_PROFILE_SPECIFIER=
    fi
    if ! xcodebuild archive -project "$project" -scheme ThriceOwed -configuration Release \
            -destination "generic/platform=iOS" -derivedDataPath dist/ios/build -archivePath "$archive" \
            MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build" "$@" >dist/ios/xcodebuild.log 2>&1; then
        said dist/ios/xcodebuild.log
        echo "Xcode could not build it. All of it is in dist/ios/xcodebuild.log."
        exit 1
    fi
    made=$(/usr/libexec/PlistBuddy -c "Print :ApplicationProperties:CFBundleShortVersionString" -c "Print :ApplicationProperties:CFBundleVersion" "$archive/Info.plist" | tr '\n' ' ')
    if [ "$made" != "$version $build " ]; then
        echo "It calls itself $made, and not $version $build."
        exit 1
    fi
    if [ "$mode" = archive ]; then
        echo "Built: $archive, $version ($build). It is not signed, and has gone nowhere."
        exit 0
    fi
    cat >dist/ios/send.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>$TEAM</string>
<key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST
    echo "Sending it to Apple…"
    set -- -allowProvisioningUpdates
    if [ -n "$key" ]; then
        case "$APPLE_KEY_FILE" in /*) ;; *) APPLE_KEY_FILE=$PWD/$APPLE_KEY_FILE ;; esac
        set -- "$@" -authenticationKeyPath "$APPLE_KEY_FILE" -authenticationKeyID "$APPLE_KEY_ID" -authenticationKeyIssuerID "$APPLE_ISSUER_ID"
    fi
    if ! xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist dist/ios/send.plist \
            -exportPath dist/ios/sent "$@" >dist/ios/send.log 2>&1; then
        said dist/ios/send.log
        echo "It didn't get to Apple. All of it is in dist/ios/send.log."
        if grep -q "Failed to Use Accounts\|User interaction is not allowed" dist/ios/send.log; then
            echo "Xcode couldn't use your Apple account. Run this in Terminal on the Mac itself: the keychain gives"
            echo "the account to nobody from afar. If it says so there too, sign in again in Xcode, Settings, Accounts."
        else
            echo "The first time the game needs its own page in App Store Connect, for"
            echo "org.mmoconcept.kettlewick (docs/releasing.md)."
        fi
        exit 1
    fi
    echo "Sent: $version ($build). Apple looks it over, usually for some minutes, and then it is in TestFlight."
    [ "${EXEMPT:-yes}" = yes ] || echo "In App Store Connect, TestFlight, it asks about encryption first."
    exit 0
fi

echo "Building it with Xcode…"
if ! xcodebuild -project dist/ios/ThriceOwed.xcodeproj -scheme ThriceOwed -configuration Release \
        -destination "generic/platform=iOS" -derivedDataPath dist/ios/build -allowProvisioningUpdates \
        DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic PROVISIONING_PROFILE_SPECIFIER= \
        >dist/ios/xcodebuild.log 2>&1; then
    said dist/ios/xcodebuild.log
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
