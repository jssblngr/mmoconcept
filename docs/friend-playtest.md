# Playing with one trusted friend

Use the Mac you already play on. It can run one game window and the headless Godot server for a visit. Keep it awake, plugged in and online. A Windows machine makes sense later if it can stay on when you close the Mac.

**Keep this private.** Names are the entire sign-in system. Anyone who reaches the server can reopen an offline character by name. The game sends full world state. Use a trusted LAN or a private connection such as Tailscale with access restricted to your friend and the host's game port. Do not open a public port or forward UDP on your router.

## Prepare the client

**Mac host and Windows guest** — Use the same game revision. The host needs standard [Godot 4.7.2](https://godotengine.org/) and the checkout. Only the host needs to import game/project.godot. Send the Windows x64 ZIP privately. The guest can go directly to Start a visit below. The exported game opens the join screen automatically.

### Optional source kit

For a guest using the editor, both players need Godot 4.7.2. A matching checkout works. For a friend without repository access, run this from the clean checkout in Terminal after pulling main.

```sh
git archive --format=zip -o "$HOME/Desktop/Clearing-$(git rev-parse --short HEAD).zip" HEAD -- game Kettlewick.command "Join Kettlewick.command" docs/friend-playtest.md
```

Send that zip privately and have your friend extract it. It includes project source and artwork, with no Git history, personal saves, map references or engine. This is a source playtest kit. A signed standalone client is future work. Both players should open game/project.godot in the editor once and wait for import to finish. Close the editor. On Mac keep Godot.app in Applications.

## Start a visit

1. For remote play, connect both devices to your private network. With [Tailscale](https://tailscale.com/kb/), share just the host device with the trusted friend and restrict access to UDP 32732. Check the host firewall allows that traffic over the private interface. Copy the host's Tailscale IPv4 address. For a same-LAN test use the host’s private LAN IPv4 instead.
2. **Host** double-click Host Kettlewick.command. Paste the host address and press Return. Keep Terminal open. Choose a traveler. The first visit starts a fresh world under user://friends-v1/ on this Mac. Later visits on the same Mac reopen these characters. The ordinary Kettlewick.command still launches two windows on loopback and uses user://shared-v1/. F5 has its own solo save.
3. **Guest on Mac** double-click Join Kettlewick.command. Enter the same host address. If execute permissions were lost extracting the archive, run `chmod +x Kettlewick.command "Join Kettlewick.command"` from the extracted folder. Choose a different name. The guest can close the window and use Join again.
4. **Guest on Windows x64** use Extract All and launch Kettlewick.exe from the extracted folder. Keep Kettlewick.pck beside it. Enter the same host IPv4 address, choose a separate traveler name and select Enter the common. This unsigned playtest build needs no admin privileges. Verify the ZIP with your host if Windows shows a warning.
5. Confirm that both see the same outfits and hear each other with Enter. Go south and take opposite paths. Meet at the tide clock. Try continuous healing in the fields, then F6 and rejoin. Check the guest's position, clothing and Health.
6. Close both windows before the host types **q** and presses Return in Terminal. Let the server checkpoint and exit. Revoke temporary network access after the visit. Run only one friend server per user data directory.

If the gate times out, check both revisions, the private connection, host IP and UDP permissions. The launcher prints its log directory. Check world.log for the listening address and arrivals. After a dropped connection allow the old session to expire before reopening a name. The launchers accept private IPv4, the shared 100.64.0.0/10 range and loopback for local testing. This check alone cannot secure a network.

## Rebuilding the Windows client on Mac

Install the matching official Godot 4.7.2 export templates in the editor. From the repository root run the following in Terminal. Use a clean checkout at the same revision as the server. Keep generated files outside Git.

```sh
(
set -eu
out=$(mktemp -d)
engine=/Applications/Godot.app/Contents/MacOS/Godot
"$engine" --headless --path game --import
"$engine" --headless --path game --export-release 'Windows friend' "$out/Kettlewick.exe"
cp docs/windows-guest.txt "$out/Read me.txt"
for file in LICENSE.txt COPYRIGHT.txt; do
    curl -fsSL "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/$file" -o "$out/Godot-$file"
done
zip -j "$HOME/Desktop/Kettlewick-Windows-$(git rev-parse --short HEAD).zip" "$out"/*
)
```

Verify that the archive includes the executable, PCK, instructions and both Godot notices before sharing. The preset adds the friend_client feature, which opens the guest gate, ignores command-line overrides and leaves editor F5 and Mac hosting unchanged. To exercise that gate from the editor binary use `godot --path game -- client guest`. The guest accepts private LAN, Tailscale IPv4 and loopback addresses on the default UDP port.
