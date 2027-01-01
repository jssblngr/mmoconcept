#!/bin/sh
# Lets another computer fetch this server's backups every night, and do nothing else here.
# tools/backup.sh in the repository sets it up from there ("Back Up Kettlewick.command").
#   sudo /opt/clearing/copies.sh allow "ssh-ed25519 AAAA… name"    this key may fetch them
#   sudo /opt/clearing/copies.sh forget                            no key may any more
#   sudo /opt/clearing/copies.sh who                               which may
# Whoever holds such a key can only run "serve" below, as the user clearing, who has no
# password and no other way in. It hands backups out. It can't change or delete one.
set -eu

dir=/opt/clearing
keys=$dir/.ssh/authorized_keys
backups=$dir/world-data/backups

serve() {
    # What the other computer asked for. Only ever compared and never run.
    asked=${SSH_ORIGINAL_COMMAND:-}
    case "$asked" in
        list)
            cd "$backups"
            for file in world-*.zip; do
                [ -f "$file" ] && sha256sum "$file"
            done
            exit 0 ;;
        "get "*)
            file=${asked#get }
            if printf '%s\n' "$file" | grep -Exq 'world-[0-9]{8}-[0-9]{6}(-[a-z]+)?\.zip' && [ "$(printf '%s' "$file" | wc -l)" = 0 ] && [ -f "$backups/$file" ]; then
                exec cat "$backups/$file"
            fi ;;
    esac
    echo "This key only fetches backups." >&2
    exit 1
}

case "${1:-}" in serve) serve ;; esac
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
case "${1:-}" in
    allow)
        key=${2:-}
        # One public key on one line. Anything before the kind of key would be an option.
        if [ "$(printf '%s' "$key" | wc -l)" != 0 ] || ! printf '%s\n' "$key" | grep -Eq '^ssh-ed25519 [A-Za-z0-9+/=]+( [A-Za-z0-9@._-]+)?$'; then
            echo "That isn't a key of the kind ssh-ed25519."
            exit 1
        fi
        mkdir -p "$dir/.ssh"
        touch "$keys"
        # They belong to root, so the game server can't let anybody in.
        chown root:root "$dir/.ssh" "$keys"
        chmod 755 "$dir/.ssh"
        chmod 644 "$keys"
        if ! grep -qF "$(echo "$key" | cut -d' ' -f2)" "$keys"; then
            echo "restrict,command=\"$dir/copies.sh serve\" $key" >>"$keys"
        fi
        # SSH needs a shell to run even that one thing. No password will ever fit.
        usermod --shell /bin/sh --password '*' clearing
        echo "That computer may fetch backups now, and nothing else." ;;
    forget)
        rm -f "$keys"
        usermod --shell /usr/sbin/nologin clearing
        echo "Nobody may fetch backups any more." ;;
    who)
        if [ -s "$keys" ]; then sed 's/.* ssh-ed25519 [^ ]* *//' "$keys"; else echo "Nobody."; fi ;;
    *)
        sed -n '2,10s/^# \{0,1\}//p' "$0" ;;
esac
