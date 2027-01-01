#!/bin/sh
# Copies of the server's backups on this computer, fetched every night.
#   sh tools/backup.sh                     fetch now. The first time it asks for the server.
#   sh tools/backup.sh server LOGIN@HOST   which server, with the login you use for it
#   sh tools/backup.sh nightly             by itself every night from now on (Mac)
#   sh tools/backup.sh stop                not by itself any more
#
# The server never gets a way into this computer, and the key made here can only fetch
# backups there (tools/packaging/server/copies.sh). Copies are never deleted from here,
# so whatever happens to the server or its backups, these stay.
# They hold password hashes and the server's private key: keep the folder to yourself.
set -eu
umask 077

case "$(uname -s)" in
    Darwin) home="$HOME/Library/Application Support/Kettlewick Backups" ;;
    *) home="${XDG_CONFIG_HOME:-$HOME/.config}/kettlewick-backups" ;;
esac
into="${KETTLEWICK_BACKUPS:-$HOME/KettlewickBackups}"
label=kettlewick.backups
plist="$HOME/Library/LaunchAgents/$label.plist"
stale=3                     # days without a new copy before a failed night is worth a word

reach() {
    ssh -i "$home/key" -o IdentitiesOnly=yes -o IdentityAgent=none -o BatchMode=yes -o ConnectTimeout=15 \
        -o StrictHostKeyChecking=yes "clearing@$(cat "$home/address")" "$@" </dev/null
}

sum() { shasum -a 256 "$1" | cut -d' ' -f1; }

# world-20270101-034000-auto.zip was made at 03:40, UTC
made() { echo "$1" | sed 's/^world-\(....\)\(..\)\(..\)-\(..\)\(..\).*/\1-\2-\3 \4:\5 UTC/'; }

fetch() {
    mkdir -p "$into"
    there=$(reach list) || { echo "Couldn't reach the server at $(cat "$home/address")."; return 1; }
    new=0
    bad=0
    # Names come from another computer, so only what looks like a backup is let near a path.
    for entry in $(printf '%s\n' "$there" | sed -En 's/^([0-9a-f]{64})  (world-[0-9]{8}-[0-9]{6}(-[a-z]+)?\.zip)$/\1:\2/p'); do
        right=${entry%%:*}
        file=${entry#*:}
        [ -f "$into/$file" ] && [ "$(sum "$into/$file")" = "$right" ] && continue
        part="$into/.$file.$$"
        # As old as the backup is, and not as the copy: night looks at how old they are.
        when=$(echo "$file" | sed 's/^world-\(........\)-\(....\)\(..\).*/\1\2.\3/')
        if reach get "$file" >"$part" && [ "$(sum "$part")" = "$right" ] && TZ=UTC touch -t "$when" "$part" && mv -f "$part" "$into/$file"; then
            new=$((new + 1))
        else
            rm -f "$part"
            echo "$file didn't arrive whole."
            bad=$((bad + 1))
        fi
    done
    newest=$(ls "$into" | grep '^world-.*\.zip$' | sort | tail -n 1)
    if [ -z "$newest" ]; then
        echo "The server has no backups yet. It makes one when it closes and every six hours."
        return 1
    fi
    echo "$new new. $(ls "$into" | grep -c '^world-.*\.zip$') in $into, the newest from $(made "$newest")."
    [ "$bad" = 0 ]
}

night() {
    # A Mac that has just woken up may not be online yet.
    for again in 1 2 3 4 5; do
        if fetch; then return 0; fi
        [ "$again" = 5 ] || sleep "${KETTLEWICK_WAIT:-60}"
    done
    if [ -z "$(find "$into" -name 'world-*.zip' -mtime "-$stale" 2>/dev/null | head -n 1)" ]; then
        text="No new copy of the world for $stale days. Double-click Back Up Kettlewick to see why."
        echo "$text"
        if command -v osascript >/dev/null; then osascript -e "display notification \"$text\" with title \"Kettlewick\"" || true; fi
    fi
    return 1
}

server() {
    login=$1
    if ! printf '%s\n' "$login" | grep -Exq '[A-Za-z0-9_][A-Za-z0-9_.-]*@[A-Za-z0-9][A-Za-z0-9.:-]*'; then
        echo "That should look like ubuntu@203.0.113.5"
        return 1
    fi
    mkdir -p "$home"
    if [ ! -f "$home/key" ]; then
        ssh-keygen -q -t ed25519 -N "" -C "backups-$(hostname | tr -cd 'A-Za-z0-9-' | cut -c1-40)" -f "$home/key"
    fi
    echo "Signing in to $login once, to let this computer fetch backups there."
    # shellcheck disable=SC2029
    ssh -t "$login" "if [ \$(id -u) = 0 ]; then s=; else s=sudo; fi; \$s /opt/clearing/copies.sh allow '$(cat "$home/key.pub")'" || {
        echo "That didn't work. Can you sign in with: ssh $login"
        echo "If you can, the server is older than 0.107. Update it there: sudo /opt/clearing/update.sh"
        return 1
    }
    echo "${login#*@}" >"$home/address"
}

nightly() {
    if [ "$(uname -s)" != Darwin ]; then
        echo "On this computer, add a line to crontab -e yourself:"
        echo "  40 3 * * * sh \"$home/backup.sh\" night"
        cp "$0" "$home/backup.sh"
        return 0
    fi
    # A copy of its own: what runs by itself may not look into Documents, where the
    # repository usually is, and it goes on working if that moves.
    cp "$0" "$home/backup.sh"
    mkdir -p "$(dirname "$plist")"
    cat >"$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$label</string>
    <key>ProgramArguments</key>
    <array><string>/bin/sh</string><string>$home/backup.sh</string><string>night</string></array>
    <key>StartCalendarInterval</key>
    <dict><key>Hour</key><integer>3</integer><key>Minute</key><integer>40</integer></dict>
    <key>RunAtLoad</key><true/>
    <key>StandardOutPath</key><string>$home/log.txt</string>
    <key>StandardErrorPath</key><string>$home/log.txt</string>
</dict>
</plist>
PLIST
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$plist"
    echo "Every night at 3:40 from now on. A Mac asleep then does it when it wakes, and one that was off when you sign in."
    echo "To stop that: sh tools/backup.sh stop"
}

case "${1:-}" in
    "")
        first=no
        if [ ! -f "$home/address" ]; then
            [ -t 0 ] || { echo "Say which server first: sh tools/backup.sh server LOGIN@HOST"; exit 1; }
            first=yes
            echo "How do you sign in to your server? It looks like ubuntu@203.0.113.5"
            printf '> '
            read -r login
            server "$login"
        fi
        fetch
        if [ "$first" = yes ]; then nightly; fi ;;
    server) server "${2:-}"; fetch ;;
    nightly)
        [ -f "$home/address" ] || { echo "Say which server first: sh tools/backup.sh server LOGIN@HOST"; exit 1; }
        nightly ;;
    night)
        # Only the last night is kept.
        [ ! -f "$home/log.txt" ] || : >"$home/log.txt"
        date
        night ;;
    stop)
        launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
        rm -f "$plist"
        echo "It no longer runs by itself. Your copies stay in $into." ;;
    *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
