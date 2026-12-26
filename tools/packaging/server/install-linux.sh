#!/bin/sh
# Setup or update on a Linux server (Ubuntu or Debian). Run from the
# extracted package as root:   sudo sh install-linux.sh
# Installs to /opt/clearing, creates a 'clearing' user with no login,
# installs a systemd service and starts it. It does not change the firewall.
# Running it again from a newer package updates the program and keeps
# world-data untouched (the server saves and backs up as it stops).
set -eu
dir=/opt/clearing
if [ "$(id -u)" != 0 ]; then echo "Run with sudo."; exit 1; fi
here="$(cd "$(dirname "$0")" && pwd)"
id clearing >/dev/null 2>&1 || useradd --system --home "$dir" --shell /usr/sbin/nologin clearing
if systemctl is-active --quiet clearing 2>/dev/null; then
    echo "Stopping the running server (it saves and backs up first)…"
    systemctl stop clearing
fi
mkdir -p "$dir/world-data"
for f in clearing-server start.sh stop.sh admin.sh README.txt NOTICES.txt; do
    [ -f "$here/$f" ] && cp "$here/$f" "$dir/"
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
echo "Back up $dir/world-data/backups somewhere else regularly (see the host guide)."
echo "Allow UDP port 32732 in the VPS firewall when you are ready to play."
