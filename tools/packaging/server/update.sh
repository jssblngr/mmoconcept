#!/bin/sh
# Put the newest published version on a Linux server, or take it off again.
#   sudo /opt/clearing/update.sh              the newest release on GitHub
#   sudo /opt/clearing/update.sh 0.107.0      that one
#   sudo /opt/clearing/update.sh in 15        in fifteen minutes. Whoever is playing is told now,
#                                             and again when 5 minutes and when 1 are left
#   sudo /opt/clearing/update.sh now          without the minute's notice they have otherwise
#   sudo /opt/clearing/update.sh cancel       not after all, while it still waits. Or Ctrl+C
#   sudo /opt/clearing/update.sh undo         the version before, and the world as it was then.
#                                             With in 15 as well
# On a computer without a server it installs one:  sudo sh update.sh
#
# The download is checked and tried out while the old version still runs. Only then does the
# server close, save and back up. If the new version doesn't come up, or has fewer accounts
# or travelers than the old one had, the old one and its world are put back by themselves.
# Everything is a function, so that sh has read all of it before this file is replaced.
set -eu
umask 022

dir=/opt/clearing
before=$dir/before          # the version this one took the place of, and its world.zip
new=$dir/new                # the download, until it is in
log=$dir/update.log
unit=/etc/systemd/system/clearing.service
releases=${CLEARING_RELEASES:-https://github.com/jssblngr/mmoconcept/releases}
waiting=$dir/.waiting        # there while it waits. Whoever takes it away has called it off
notice=${CLEARING_NOTICE:-1}         # minutes
minute=${CLEARING_MINUTE:-60}        # seconds in one. Only a test makes them shorter
program="clearing-server start.sh stop.sh admin.sh update.sh copies.sh README.txt NOTICES.txt CREDITS.txt VERSION.txt native"

say() { echo "$*"; }
give_up() { echo "$*" >&2; exit 1; }

# The admin tool, without what Godot says about itself. It takes the world for its own when no
# server has it, so never ask while one is starting: that one would then refuse to.
ask() {
    runuser -u clearing -- "$dir/admin.sh" "$@" 2>/dev/null | grep -v '^Godot\|^World data\|^$' || true
}

installed() {
    if [ -f "$dir/VERSION.txt" ]; then
        cut -d' ' -f1 "$dir/VERSION.txt"
    elif [ -f "$dir/clearing-server" ]; then
        # Put there by an installer up to 0.106, which kept no note of it.
        found=$(journalctl -u clearing -o cat 2>/dev/null | sed -n 's/.* listening .* · \([0-9][0-9.]*\) · .*/\1/p' | tail -n 1)
        echo "${found:-unknown}"
    fi
}

# "12 accounts · 15 travelers · 2 invitations" as "12 15"
counted() { ask status | sed -n 's/^\([0-9]*\) accounts · \([0-9]*\) travelers .*/\1 \2/p'; }

older() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)" = "$1" ]; }

# ---------------------------------------------------------------- while the old one still runs

fetch() {
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64|arm64) arch=arm64 ;;
        *) give_up "There is no server for this kind of computer ($(uname -m))." ;;
    esac
    name="ThriceOwedServer-$version-Linux-$arch.zip"
    url="$releases/download/v$version"
    rm -rf "$new"
    mkdir -p "$new"
    curl -fsSL --retry 3 -o "$new/SHA256SUMS.txt" "$url/SHA256SUMS.txt" || give_up "There is no release $version, or GitHub can't be reached. Nothing has changed."
    # Unpacked and then copied into place, it needs over three times the download.
    # GitHub won't say how large it is, but it does when asked for the first byte.
    size=$(curl -fsSL -r 0-0 -D - -o /dev/null "$url/$name" | tr -d '\r' | sed -n 's#^[Cc]ontent-[Rr]ange: bytes 0-0/##p' | tail -n 1)
    size=${size:-1000000000}
    need=$((size / 1024 * 7 / 2))
    free=$(df -Pk "$dir" | awk 'NR==2 {print $4}')
    [ "$free" -gt "$need" ] || give_up "Not enough room: this needs $((need / 1024)) MB free and there are $((free / 1024)). Nothing has changed."
    say "Downloading $version ($((size / 1048576)) MB)."
    if [ -t 2 ]; then bar=--progress-bar; else bar=-sS; fi
    curl -fL --retry 3 $bar -o "$new/$name" "$url/$name" || give_up "The download failed. Nothing has changed."
    (cd "$new" && grep "  $name\$" SHA256SUMS.txt | sha256sum -c - >/dev/null 2>&1) || give_up "The download is damaged. Nothing has changed. Try again."
    unzip -q "$new/$name" -d "$new/unpacked" || give_up "The download can't be unpacked. Nothing has changed."
    rm "$new/$name"
    package=$(find "$new/unpacked" -mindepth 1 -maxdepth 1 -type d | head -n 1)
    [ -f "$package/clearing-server" ] && [ -f "$package/install-linux.sh" ] || give_up "That isn't a server package. Nothing has changed."
    mv "$package" "$new/package"
    # Does it run here at all? In a folder of its own, far from the world.
    mkdir "$new/trial"
    (cd "$new/package" && XDG_DATA_HOME="$new/trial/engine" ./clearing-server --headless -- admin "data=$new/trial" status 2>&1) | grep -q "Server not running" \
        || give_up "$version doesn't run on this computer. Nothing has changed."
    rm -rf "$new/trial" "$new/unpacked"
}

minutes() { if [ "$1" = 1 ]; then echo "1 minute"; else echo "$1 minutes"; fi; }

# warn_players WHY: what is said to them after "The server closes in 5 minutes". The game
# shows 160 letters. They are told at once, and when 60, 30, 15, 5 and 1 minutes are left.
warn_players() {
    [ "$notice" -gt 0 ] || return 0
    people=$(ask status | sed -n 's/.* · \([0-9]*\) in the world$/\1/p')
    if [ "${people:-0}" = 0 ]; then
        [ "$notice" = 1 ] || say "Nobody is in the world, so it doesn't wait."
        return 0
    fi
    say "$people in the world. They are told, and have $(minutes "$notice"). To call it off: Ctrl+C here, or sudo $dir/update.sh cancel"
    : >"$waiting"
    until=$(($(date +%s) + notice * minute))
    for left in "$notice" 60 30 15 5 1 0; do
        if [ "$left" -gt "$notice" ] || { [ "$left" = "$notice" ] && [ -n "${begun:-}" ]; }; then continue; fi
        while [ -f "$waiting" ] && [ "$(date +%s)" -lt $((until - left * minute)) ]; do sleep 1; done
        [ -f "$waiting" ] || break
        [ "$left" != 0 ] || break
        [ -z "${begun:-}" ] || say "$(minutes "$left") left."
        begun=yes
        ask say "The server closes in $(minutes "$left") $1" >/dev/null
    done
    # Whoever comes first has it: this, or somebody who calls it off.
    if ! rm "$waiting" 2>/dev/null; then
        ask say "The server stays open after all." >/dev/null
        rm -rf "$new"
        give_up "Called off, and they are told. Nothing has changed."
    fi
}

# ---------------------------------------------------------------- the change itself

# One that crashed leaves its lock behind, which counts for twenty seconds more. Until then
# the admin tool would wait for an answer from it, and no other server would start.
close_server() {
    systemctl stop clearing || true
    for i in $(seq 1 25); do
        [ -f "$dir/world-data/server.lock" ] || break
        sleep 1
    done
    # systemd goes on counting from crashes long past, and well looks at that.
    systemctl reset-failed clearing 2>/dev/null || true
}

# Up, still up a little later, and answering. What it says goes to the journal.
well() {
    waited=0
    until journalctl -u clearing -o cat --since "@$1" 2>/dev/null | grep -q "Kettlewick listening"; do
        # Anything but one start means that it fell over.
        [ "$(systemctl show -p NRestarts --value clearing)" = 0 ] && ! systemctl is-failed --quiet clearing || return 1
        waited=$((waited + 1))
        [ "$waited" -lt 180 ] || return 1
        sleep 1
    done
    sleep 8
    [ "$(systemctl show -p NRestarts --value clearing)" = 0 ] && systemctl is-active --quiet clearing
}

no_fewer() {
    # shellcheck disable=SC2086
    set -- ${1:-0 0} $2
    [ "$3" -ge "$1" ] && [ "$4" -ge "$2" ]
}

# The version in before/ and the world as it was when that one closed.
put_back() {
    close_server
    for part in $program; do
        if [ -e "$before/program/$part" ]; then
            rm -rf "${dir:?}/$part"
            cp -al "$before/program/$part" "$dir/$part"
        elif [ "$part" = native ] || [ "$part" = VERSION.txt ]; then
            rm -rf "${dir:?}/$part"
        fi
    done
    cp "$before/clearing.service" "$unit"
    systemctl daemon-reload
    if [ -f "$before/world.zip" ]; then
        told=$(ask restore "$before/world.zip")
        say "$told"
        case "$told" in Restored*) ;; *) say "The world was not put back. It is as the newer version left it, and $before/world.zip is as it was." ;; esac
    fi
    began=$(date +%s)
    systemctl start clearing
    well "$began"
}

change() {
    had=$(installed)
    if [ -n "$had" ]; then
        say "Closing $had. It saves everybody first."
        close_server
        if ! ask status | grep -q "Server not running"; then
            systemctl start clearing
            give_up "The server didn't close, so nothing has changed. Look at: journalctl -u clearing"
        fi
        counts=$(counted)
        made=$(ask backup | sed -n 's/^Backup written: //p')
        if [ -z "$made" ] || [ ! -f "$made" ]; then
            systemctl start clearing
            give_up "No backup could be made, so nothing has changed. Is the disk full?"
        fi
        # Beside the server's own backups, of which the older ones are thrown away in time.
        rm -rf "$before"
        mkdir -p "$before/program"
        # An empty world has nothing to put back.
        case "$counts" in 0\ *|*\ 0|"") ;; *) cp "$made" "$before/world.zip"; chown clearing "$before/world.zip"; chmod 600 "$before/world.zip" ;; esac
        cp "$unit" "$before/clearing.service"
        for part in $program; do
            [ -e "$dir/$part" ] && cp -al "$dir/$part" "$before/program/$part"
        done
        echo "$had" >"$before/version"
        # Only now, so that whenever the power goes there is a whole version in before/.
        for part in $program; do
            case "$part" in update.sh) ;; *) rm -rf "${dir:?}/$part" ;; esac
        done
        say "Backed up. Putting $version in."
    fi
    began=$(date +%s)
    fine=yes
    sh "$new/package/install-linux.sh" >"$new/install.log" 2>&1 || fine=no
    # Installers up to 0.106 leave these out.
    for part in VERSION.txt CREDITS.txt; do cp "$new/package/$part" "$dir/$part" 2>/dev/null || true; done
    if [ ! -f "$new/package/update.sh" ] && [ "$(readlink -f "$0")" != "$dir/update.sh" ]; then
        rm -f "$dir/update.sh"
        cp "$0" "$dir/update.sh"
        chmod 755 "$dir/update.sh"
    fi
    now=""
    if [ "$fine" = yes ] && well "$began"; then now=$(counted); fi
    if [ -n "$now" ]; then
        if [ -z "$had" ] || no_fewer "$counts" "$now"; then
            rm -rf "$new"
            [ -z "$had" ] || say "$(ask status | head -n 2)"
            say "$version is running."
            return 0
        fi
        say "$version has fewer accounts or travelers than there were: $now, and $counts before."
    else
        say "$version did not come up. The last it said:"
        tail -n 5 "$new/install.log" | sed 's/^/    /'
        journalctl -u clearing -o cat --since "@$began" -n 15 2>/dev/null | sed 's/^/    /' || true
    fi
    if [ -z "$had" ]; then
        give_up "Nothing was here before, so nothing is put back. Look at: journalctl -u clearing"
    fi
    say "Putting $had back."
    if put_back; then
        rm -rf "$new"
        give_up "$had is running again, with the world as it was. Nothing is lost. Players have to sign in once more."
    fi
    give_up "$had doesn't come up either. Look at: journalctl -u clearing. The world as it was is $before/world.zip"
}

undo() {
    had=$(cat "$before/version")
    say "Going back to $had."
    # Put back from before/, which is still whole if this is cut short.
    if put_back; then
        rm -rf "$before"
        say "$had is running, with the world as it was then. What was played since is set aside in $dir/world-data/replaced-…"
        return 0
    fi
    give_up "$had doesn't come up. Look at: journalctl -u clearing"
}

# In a session of its own: once the server is closed this has to be seen through, even if the
# connection to this computer breaks. What it says goes to a file, and is read from there.
# Ctrl+C calls it off while it waits for the players, and does nothing afterwards.
see_through() {
    : >"$log"
    rm -f "$waiting"
    trap 'rm -f "$waiting"' INT
    CLEARING_NOTICE=$notice setsid sh "$0" "$@" >"$log" 2>&1 </dev/null &
    job=$!
    seen=0
    while :; do
        tail -n "+$((seen + 1))" -f --pid="$job" "$log" || true
        kill -0 "$job" 2>/dev/null || break
        seen=$(wc -l <"$log")
    done
    wait "$job"
}

call_off() {
    if (flock -n 9) 9>"$dir/.updating"; then give_up "No update is going on."; fi
    rm "$waiting" 2>/dev/null || give_up "It isn't waiting for anybody just now. It is still downloading, or past that and has to be seen through. Afterwards: update.sh undo. See $log"
    say "Called off. Whoever is playing is told."
}

main() {
    [ "$(id -u)" = 0 ] || give_up "Run with sudo."
    case "${1:-}" in
        --change)
            version=$2
            had=$(installed)
            # Games from before 0.115 can't do that yet.
            how="Your traveler is saved, and your game fetches the new version by itself."
            case "$had" in [0-9]*) if older "$had" 0.115.0; then how="Your traveler is saved. You will need the new download."; fi ;; esac
            [ -z "$had" ] || warn_players "for a new version. $how"
            change
            return ;;
        --undo)
            warn_players "and goes back a version, to the world as it was on $(date -r "$before/version" '+%-d %B at %H:%M'). Your traveler does too."
            undo
            return ;;
        cancel) call_off; return ;;
    esac
    version=""
    what=update
    sure=""
    while [ $# -gt 0 ]; do
        word=$1
        shift
        case "$word" in
            now) notice=0 ;;
            in)
                notice=${1:-}
                case "$notice" in ""|0*|*[!0-9]*|?????*) give_up "Say how many minutes, such as: update.sh in 15" ;; esac
                shift ;;
            undo) what=undo ;;
            yes) sure=yes ;;
            [0-9]*) version=$word ;;
            *) give_up "I know: update.sh [VERSION] [in MINUTES, or now], update.sh undo, and update.sh cancel" ;;
        esac
    done
    command -v systemctl >/dev/null || give_up "This needs a Linux server with systemd, such as Ubuntu or Debian."
    mkdir -p "$dir"
    exec 9>"$dir/.updating"
    flock -n 9 || give_up "An update is going on already. See $log"

    if [ "$what" = undo ]; then
        [ -f "$before/version" ] || give_up "There is no version before this one to go back to."
        say "This puts back $(cat "$before/version") and the world as it was on $(date -r "$before/version" '+%-d %B at %H:%M')."
        say "Whatever was played since then is set aside, not deleted. Players' games offer to go back with it."
        if [ "$sure" != yes ]; then
            [ -t 0 ] || give_up "Say: update.sh undo yes"
            printf 'Type yes to go back: '
            read -r sure
            [ "$sure" = yes ] || give_up "Nothing has changed."
        fi
        see_through --undo
        return
    fi

    missing=""
    for tool in curl unzip; do command -v "$tool" >/dev/null || missing="$missing $tool"; done
    if [ -n "$missing" ]; then
        command -v apt-get >/dev/null || give_up "Install these first:$missing"
        # shellcheck disable=SC2086
        { apt-get update -q && apt-get install -y -q $missing; } >/dev/null 2>&1 || give_up "Couldn't install:$missing"
    fi
    if [ -z "$version" ]; then
        # GitHub answers with the address of the newest, which ends in its name.
        version=$(curl -fsSLI --retry 3 -o /dev/null -w '%{url_effective}' "$releases/latest" | sed -n 's#.*/tag/v##p')
        [ -n "$version" ] || give_up "Can't find the newest release. Is GitHub reachable?"
    fi
    echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || give_up "$version is not a version. They look like 0.107.0"
    had=$(installed)
    if [ "$had" = "$version" ]; then
        say "$version is here already. Nothing to do."
        return
    fi
    if [ -n "$had" ] && [ "$had" != unknown ] && older "$version" "$had"; then
        give_up "$version is older than $had, and may not be able to read its travelers. To go back: update.sh undo"
    fi
    [ -z "$had" ] || say "This server has $had."
    fetch
    see_through --change "$version"
    if [ -z "$had" ]; then
        say "Make your first invitation code with:"
        say "  sudo -u clearing $dir/admin.sh invite"
        say "Players reach it on UDP port 32732 once the firewall lets them."
    else
        say "Players' games fetch $version by themselves, if they are 0.115 or newer. To go back: sudo $dir/update.sh undo"
    fi
}

main "$@"
exit
