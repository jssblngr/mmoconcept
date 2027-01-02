#!/bin/sh
# Puts the game on an Android phone or tablet: one that is plugged in, or everybody's through
# Google Play (docs/android.md).
#
#     sh tools/android.sh              build it, install it, open it
#     sh tools/android.sh bundle       build what Google Play wants, unsigned, and send it nowhere
#     sh tools/android.sh key          make the key that signs it. Once only
#     sh tools/android.sh sign [RUN]   sign what "bundle" made, or what a run of the release
#                                      button made on GitHub: the number in its address
#     sh tools/android.sh send         send what "sign" made to Google Play's internal testing
#
# Needs Godot 4.7.2 with its export templates, Java 17 or newer, and Android's own tools in
# ANDROID_HOME: platforms;android-36, build-tools;36.1.0, platform-tools. Signing needs Java only.
#
# The key stays outside the project, in KEYS or beside it in thrice-owed-signing. It is an upload
# key: Google keeps the one that phones look at, and can replace this one if it is lost. "send"
# needs PLAY_ACCOUNT_FILE, a service account's key from Google (docs/releasing.md).
set -eu
cd "$(dirname "$0")/.."
mode=${1:-phone}
case "$mode" in phone|bundle|key|sign|send) ;; *) sed -n '2,19p' "$0"; exit 1 ;; esac
package=org.mmoconcept.kettlewick
out=dist/android
keys=${KEYS:-$(cd .. && pwd)/thrice-owed-signing}

if [ "$mode" = key ]; then
    if [ -e "$keys" ]; then echo "$keys is there already. Nothing was changed."; exit 1; fi
    (umask 077
    mkdir "$keys"
    openssl rand -hex 24 >"$keys/password.txt"
    keytool -genkeypair -keystore "$keys/upload.jks" -storetype PKCS12 -storepass:file "$keys/password.txt" \
        -alias upload -keyalg RSA -keysize 4096 -validity 10950 -dname "CN=Thrice Owed" 2>/dev/null
    echo "The key that signs Thrice Owed for Google Play, and its password. Keep a private copy of this folder." >"$keys/README.txt")
    echo "Made: $keys. Keep a private copy of that folder somewhere safe, and never in the project."
    exit 0
fi

if [ "$mode" = sign ]; then
    from=$out/ThriceOwed-unsigned.aab
    if [ -n "${2:-}" ]; then
        mkdir -p "$out"
        rm -f "$from"
        gh run download "$2" --repo jssblngr/mmoconcept --name android --dir "$out"
    fi
    if [ ! -s "$from" ]; then echo "There is no $from. Make it first: sh tools/android.sh bundle"; exit 1; fi
    if [ ! -s "$keys/upload.jks" ]; then echo "There is no key in $keys. Make it once: sh tools/android.sh key"; exit 1; fi
    mkdir -p "$out"
    rm -f "$out/ThriceOwed.aab"
    echo "Signing. This takes a minute or two…"
    jarsigner -keystore "$keys/upload.jks" -storepass:file "$keys/password.txt" -signedjar "$out/ThriceOwed.aab" "$from" upload >"$out/sign.log"
    if ! jarsigner -verify "$out/ThriceOwed.aab" | grep -q "^jar verified"; then
        rm -f "$out/ThriceOwed.aab"
        echo "The signature doesn't check out. See $out/sign.log."
        exit 1
    fi
    echo "Signed: $out/ThriceOwed.aab"
    exit 0
fi

if [ "$mode" = send ]; then
    exec python3 -I tools/packaging/play.py "$package" "$out/ThriceOwed.aab" "${PLAY_ACCOUNT_FILE:-}"
fi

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
    Darwin) templates="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
        JAVA_HOME=${JAVA_HOME:-$(/usr/libexec/java_home -v 17+ 2>/dev/null || true)} ;;
    *) templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
        JAVA_HOME=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac || echo /nowhere/bin/x)")")")} ;;
esac
if [ ! -f "$templates/android_source.zip" ]; then
    echo "The Android export template is missing. In Godot: Editor, Manage Export Templates, Download and Install."
    exit 1
fi
if [ ! -x "$JAVA_HOME/bin/javac" ]; then echo "Java 17 or newer is needed, with JAVA_HOME saying where it is."; exit 1; fi
sdk=${ANDROID_HOME:-}
if [ ! -d "$sdk/platforms/android-36" ] || [ ! -d "$sdk/build-tools/36.1.0" ]; then
    echo "Android's tools are needed, with ANDROID_HOME saying where they are:"
    echo "sdkmanager \"platform-tools\" \"platforms;android-36\" \"build-tools;36.1.0\""
    exit 1
fi
export JAVA_HOME ANDROID_HOME
if [ "$mode" = phone ]; then
    adb=$sdk/platform-tools/adb
    if [ "$("$adb" devices | grep -c '	device$')" -lt 1 ]; then
        echo "No Android phone found. Plug it in, unlock it, and allow USB debugging (Settings,"
        echo "Developer options; those appear after seven taps on the build number, in About phone)."
        exit 1
    fi
fi

mkdir -p "$out"
if [ ! -f game/.godot/global_script_class_cache.cfg ]; then
    echo "Importing, once. This takes some minutes…"
    "$engine" --headless --path game --import >"$out/import.log" 2>&1
fi
# Google wants another number for every build it is sent, and a higher one. So: the minute.
# It goes into the preset for as long as this takes, because Godot reads it nowhere else.
code=$(( ($(date +%s) - 1767225600) / 60 ))
preset=game/export_presets.cfg
was=$(mktemp "${TMPDIR:-/tmp}/presets.XXXXXX")
cp "$preset" "$was"
trap 'cat "$was" >"$preset"; rm -f "$was"' EXIT
trap 'exit 1' INT TERM
sed "s|^version/code=.*|version/code=$code|" "$was" >"$preset"
if [ "$mode" = phone ]; then
    made=$out/ThriceOwed.apk
    sed "s|^version/code=.*|version/code=$code|; s|^gradle_build/export_format=1|gradle_build/export_format=0|; s|^package/signed=false|package/signed=true|" "$was" >"$preset"
    # Only your own phone will see this key. It is nobody's secret.
    if [ ! -f "$out/debug.keystore" ]; then
        keytool -genkeypair -keystore "$out/debug.keystore" -storepass android -keypass android -alias androiddebugkey \
            -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US" 2>/dev/null
    fi
    export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$PWD/$out/debug.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
else
    made=$out/ThriceOwed-unsigned.aab
fi
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
echo "Building $version ($code) for Android…"
rm -rf "$made" game/android/build game/android/.build_version
"$engine" --headless --path game --install-android-build-template --export-release Android "$PWD/$made" >"$out/export.log" 2>&1 || true
if [ ! -s "$made" ]; then
    grep -E "ERROR|error:|What went wrong|Could not" "$out/export.log" | sort -u | head -20
    echo "It could not be built. All of it is in $out/export.log."
    exit 1
fi
# What has been laid out to build it is as large as the game once more.
rm -rf game/android/build game/android/.build_version
if [ "$mode" = bundle ]; then
    echo "Built: $made, $version ($code). It is not signed, and has gone nowhere."
    exit 0
fi
echo "Putting it on the phone…"
"$adb" install -r "$made"
"$adb" shell monkey -p "$package" -c android.intent.category.LAUNCHER 1 >/dev/null
echo "It is there, and open: Thrice Owed $version ($code)."
