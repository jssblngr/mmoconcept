## {title}

{notes}

[Everything that changed, version by version](https://github.com/jssblngr/mmoconcept/blob/main/docs/whats-new.md). This is a playtest: expect rough edges, and please say what confused you.

## If you play already

**Your game fetches this by itself** once your server has it, closes, and opens again. That has worked since 0.115.0. Now and then it can't, and then it says so and opens this page for you. On an iPhone or iPad it comes through TestFlight, on Android through Google Play.

## To play for the first time

You need the download for your computer and an invitation code from the host. Nothing else has to be installed. [Start here](https://github.com/jssblngr/mmoconcept/blob/main/docs/beta-guide.md) is short, with pictures. How to play.txt in the download has the steps, or read the [player guide](https://github.com/jssblngr/mmoconcept/blob/main/docs/player-guide.md).

**Your computer will warn you the first time.** The Windows program isn't signed, and the Mac app isn't notarized by Apple. How to play.txt says how to open them.

## Downloads

| File | For |
| --- | --- |
| ThriceOwed-{version}-Windows.zip | Players on Windows (x64). Extract all of it, then open Thrice Owed.exe |
| ThriceOwed-{version}-Mac.zip | Players on a Mac (Apple Silicon and Intel). Open Thrice Owed.app |
| ThriceOwed-{version}-Linux-x86_64.zip | Players on Linux (x86-64). Run `./thrice-owed` |
| ThriceOwedServer-{version}-Linux-x86_64.zip | Most rented servers. The command below fetches it for you |
| ThriceOwedServer-{version}-Linux-arm64.zip | Rented ARM servers (Hetzner CAX, Oracle A1). The same |
| update.json, and ThriceOwed-{version}-Update.pck if there is one | For the game itself, which fetches them when it needs them |
| SHA256SUMS.txt | Checksums |

The game goes to the friends' world by itself. For another one, choose **Server** at the gate. These packages contain no world data or keys.

## To host

{together} The last release was {last}. The [host guide](https://github.com/jssblngr/mmoconcept/blob/main/docs/host-guide.md) has the steps for a rented Linux server.

**To update a Linux server that is there,** and give people five minutes:

```bash
sudo /opt/clearing/update.sh in 5
```

**To put one on a new computer:**

```bash
curl -fsSLO https://raw.githubusercontent.com/jssblngr/mmoconcept/main/tools/packaging/server/update.sh
```

```bash
sudo sh update.sh
```

Built by GitHub with Godot 4.7.2 from the tagged commit, after every test it runs had passed.
