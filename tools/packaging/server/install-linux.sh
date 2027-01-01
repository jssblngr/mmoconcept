#!/bin/sh
# Setup or update on a Linux server (Ubuntu or Debian). Run from the
# extracted package as root:   sudo sh install-linux.sh
# update.sh does this for you: it fetches the package, and goes back if it fails.
# Installs to /opt/clearing, creates a 'clearing' user with no login,
# installs a systemd service and starts it. It does not change the firewall.
# Running it again from a newer package updates the program and keeps
# world-data untouched (the server saves and backs up as it stops).
set -eu
umask 022
dir=/opt/clearing
if [ "$(id -u)" != 0 ]; then echo "Run with sudo."; exit 1; fi
here="$(cd "$(dirname "$0")" && pwd)"
id clearing >/dev/null 2>&1 || useradd --system --home "$dir" --shell /usr/sbin/nologin clearing
if systemctl is-active --quiet clearing 2>/dev/null; then
    echo "Stopping the running server (it saves and backs up first)…"
    systemctl stop clearing
fi
mkdir -p "$dir/world-data"
chmod 755 "$dir"
# Each takes the old one's place in one step: update.sh may be what is running this.
for f in clearing-server start.sh stop.sh admin.sh update.sh copies.sh README.txt NOTICES.txt CREDITS.txt VERSION.txt; do
    if [ -f "$here/$f" ]; then
        cp "$here/$f" "$dir/$f.part"
        mv -f "$dir/$f.part" "$dir/$f"
    fi
done
# For very big battles. Never one from another version.
rm -rf "$dir/native"
[ -d "$here/native" ] && cp -r "$here/native" "$dir/native"
chmod 755 "$dir/clearing-server" "$dir"/*.sh
chown -R clearing:clearing "$dir/world-data"
sed "s#@DIR@#$dir#g" "$here/clearing.service" >/etc/systemd/system/clearing.service
systemctl daemon-reload
systemctl enable clearing
systemctl restart clearing
sleep 3
systemctl --no-pager status clearing | head -5
echo
echo "Installed. Make your first invitation code with:"
echo "  sudo -u clearing $dir/admin.sh invite"
echo "Keep copies of the backups on another computer: step 7 of README.txt."
echo "Later versions: sudo $dir/update.sh"
echo "Allow UDP port 32732 in the VPS firewall when you are ready to play."
