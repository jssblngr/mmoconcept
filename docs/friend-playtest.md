# Playing with friends

Since 0.36, friends join over the internet with their own accounts. They need no Godot, VPN or networking knowledge, and names no longer reopen travelers.

- **Running the world:** the [host guide](host-guide.md) covers where to host, bringing the server online, invitations, backups, updates and importing your earlier travelers.
- **Sending a friend:** the Windows or Mac ZIP from `sh tools/package.sh --connect connect.cfg` and an invitation code, sent separately. The ZIP includes the [player guide](player-guide.md) as How to play.txt.
- **Rehearsing alone:** Kettlewick.command runs two windows against a private development server on your Mac.
- **What to try together:** the [walkthrough](project-status.md#mac-walkthrough).

The old private-network flow is retired: Tailscale, Host and Join with a private IPv4 address, and the hand-built "Windows friend" export. Your 0.32–0.35 friend and shared saves remain untouched under `~/Library/Application Support/Godot/app_userdata/The Clearing/`. Import the ones you want onto an account (host guide section 9).
