Thrice Owed: host guide
=======================

This guide is for running the shared world for a few invited friends. It assumes no server experience. Each step says what it does and how to undo it.

Update players and host together to 0.125.0. Everybody needs the 0.115.0 download or a later one, once; from then on players' games [update themselves](#how-players-follow). The server uses protocol 116 and should report tile check `0a83e933adc7`. Existing saves still work and are kept as archive 36 from now on, so **back up world-data first**: 0.113 and earlier cannot read a traveler saved by 0.114. Keep your world-data folder when updating.

The server is one program and one folder:

- The program is `clearing-server`, for Linux. (To try a server on your Mac, [Host Kettlewick.command](#2-try-it-on-your-mac-first) runs it from this folder. Since 0.115 there is no separate server download for Windows or Mac.)
- The world-data folder holds accounts, travelers, invitations, settings, the server identity and backups.

The game was called The Clearing before, and its packages up to 0.36.3 still are. World-data, `clearing-server` and the Linux service `clearing` keep their names, so an existing server updates as usual.

Copy world-data to another computer and the same world continues there. Everything else can be downloaded again.

## 1. Where to run it

The world only lives while the server runs. If you want your friend to keep playing after you close your laptop, the server must run on a computer that stays on.

| Option | Cost | Good for | Problems |
| --- | --- | --- | --- |
| Linux VPS (recommended) | About $12 a month for a few friends, [more for a crowd](#which-one-to-rent) | An always-on world, a fixed address, nothing opened on your home network | A small monthly bill. You type a few commands over SSH. |
| Oracle Cloud Always Free (ARM) | Free, but asks for a card at signup | The same as a VPS, at no cost | Free capacity is often unavailable in popular regions. Oracle may reclaim Always Free machines that look idle for a week, and a small game server looks idle. Upgrading to Pay As You Go keeps the free allowance and avoids reclaiming, but needs the card ([terms](https://docs.oracle.com/iaas/Content/FreeTier/resourceref.htm)). The free allowance was halved in June 2026. |
| Your MacBook Air at home | Free | An evening session while you play too | The world stops when the Mac sleeps or leaves home. Needs router port forwarding and fails behind carrier-grade NAT. Reveals your home address to players. |

My recommendation: develop and rehearse on your Mac with the two-window launcher. When you want a world that stays, rent a Linux VPS by the month. It is the only option here that is always on, has a stable address and keeps your home network closed. Cancel it any time. [Copies of the world](#7-backups) come to your Mac every night, so it can move home or to another provider later.

### Which one to rent

Checked on 1 and 2 January 2027 for the east of the United States. Prices change, so look before you buy. **How many people each holds is an estimate** from published benchmarks of one core and our own measurements below. Only the first has run this server.

| Plan | A month | People at once | |
| --- | ---: | ---: | --- |
| [Vultr High Performance AMD](https://www.vultr.com/pricing/), 1 core and 2 GB, New York | [$12](https://api.vultr.com/v2/plans) | about 25 | **Start here.** In stock, and paid by the hour. The core is shared. Turn off Automatic Backups when you order, for they cost $2.40 more and your Mac [keeps its own](#7-backups). |
| [OVH VPS-2](https://us.ovhcloud.com/vps/), Virginia | [$10](https://www.vpsbenchmarks.com/compare/ovhcloud_us) | about 40 | Protection against attacks and a daily backup are included, but it was sold out everywhere when we looked. It has no firewall on at first. |
| [Hostinger KVM 2](https://www.hostinger.com/vps-hosting), Boston | $24.49, or $8.79 if you pay two years ahead | 85–140 | Faster, but shared, so it varies |
| Vultr VX1 with 4 cores, New Jersey | [$58.40](https://api.vultr.com/v2/plans) and a small disk, about 8¢ an hour | 90–140 | Cores of your own. Rent it for an evening when you expect a hundred. [Protection against attacks costs $10 more](https://docs.vultr.com/support/platform/billing/how-much-does-ddos-protection-cost). |
| Hetzner CCX13, Virginia | [about $51](https://webhosting.today/2026/06/18/hetzners-price-increases-reached-209-the-30-headline-applied-to-a-different-tier/) | about 75 | Poor value since its price rose in June 2026 |

- **Avoid the very cheapest.** Hetzner's smallest plan, which this guide used to recommend, has a slow core that holds fewer than 30 by the same estimate. It is also in Europe.
- **Buy a name, such as play.example.com,** for some $10 a year, and give players that and not the number. When the world moves to a faster computer you point the name there, and nobody needs a new address.

### At home

Home hosting is worth knowing about, but it is fragile:

- **Port forwarding.** Your router must send UDP port 32732 to the computer running the server. That opens a port on your home network, so only do it once you are happy to.
- **Carrier-grade NAT.** Many internet and mobile providers share one public address between customers, and then forwarding cannot work. Compare the WAN or internet address on your router's status page with the address a site such as whatismyip shows. If they differ, or the router shows an address beginning 100.64–100.127, you are behind carrier-grade NAT.
- **Changing address.** Home addresses change from time to time. You can send friends the new one, or use a free dynamic-DNS name.
- **Tunnels.** A tunnel service such as playit.gg can get around carrier-grade NAT. It adds another company in the middle, and every player then appears to come from one address, which weakens the server's per-address limits. Treat it as a last resort.

### How big a computer

One processor core does the world, and its speed decides how many people fit. Beside it the server uses about a third of a core for every hundred people (network, encryption, pictures of who is about) and very little for saving. So take two cores for up to 100 people and four for more, and rather faster ones than more of them.

On a slow 2.1 GHz cloud core, 0.106.0 has 16.7 ms for each step of the world ([measurements](playtesting.md#a-hundred-people-in-0106)):

| People at once | A step | How it ran |
| ---: | ---: | --- |
| 6 | 2.2 ms | Full speed |
| 30 | 5.4 ms | Full speed |
| 100 in one crowd | 11.0 ms | Full speed |
| 100 spread about | 14.8 ms | 59.3 steps of 60 a second: as good as full speed, with little to spare |

With more people, in [0.79](playtesting.md#room-for-many-hundreds). The world has grown since and a step takes longer, so expect somewhat less now:

| People at once | How it ran |
| ---: | --- |
| 140 to 150 spread about, or 200 in one crowd | 56 to 59 steps of 60 a second: as good as full speed |
| 200 spread about | 47 of 60: everything a little slower |
| 300 spread about | 28 of 60: half speed |

It needs about 500 MB of memory with 100 people. Each player receives about 5 kB a second when people are spread about, and 15 to 25 kB in a crowd of 100 to 200.

`status` shows how hard it is working, over the last ten seconds:

    Load: 11.7 ms a tick, 95 in 100 under 19.0, worst 35.6 (16.7 is all there is) · 60.0 of 60 ticks a second
    Beside it: 22% of a core at the doors · 0 saves waiting

When the last number of the first line stays under 60, there are too many people for that computer. The world then runs slow for everybody, and the log says so. Lower `max_players` or move to a faster core. In the second line there is a number for each [port](#more-than-100-people). One that stays near 100% is as busy as it can be: use more ports. Saves waiting should be a handful.

## 2. Try it on your Mac first

From the repository, double-click Kettlewick.command. It starts a private development server and two windows, Mara and Thorn, who sign in automatically. Nothing is reachable from outside your Mac. Development accounts and travelers are kept apart from the real server's. Type 3 in its Terminal window to set down a practice amber by Mara and try the draw with both windows.

To try the real server on your Mac, double-click Host Kettlewick.command. The Terminal window that opens is the server console: type `invite`, `status` or `stop` there. It keeps its world in `~/Library/Application Support/Godot/app_userdata/The Clearing/server-world/`.

Then double-click Join Kettlewick.command and use the server address 127.0.0.1 with an invitation code from the console.

## 3. Make the downloads

On your Mac, with Godot 4.7.2 in Applications and its export templates installed (Godot → Editor → Manage Export Templates → Download):

```bash
sh tools/package.sh
```

That writes these files to `dist/0.125.0/`, which Git ignores:

| File | For |
| --- | --- |
| ThriceOwed-0.125.0-Windows.zip | Players on Windows (x86-64) |
| ThriceOwed-0.125.0-Mac.zip | Players on a Mac (Apple Silicon and Intel) |
| ThriceOwed-0.125.0-Linux-x86_64.zip | Players on Linux (x86-64) |
| ThriceOwedServer-0.125.0-Linux-x86_64.zip | Most VPS plans |
| ThriceOwedServer-0.125.0-Linux-arm64.zip | ARM VPS plans (Hetzner CAX, Oracle A1) |

Once your server is running, build the player downloads again with its connect.cfg (step 4). The game then knows the address and can recognise the real server from the very first launch:

```bash
sh tools/package.sh --only clients --connect ~/Desktop/connect.cfg
```

## 4. Bring a Linux VPS online

These steps are tested on Ubuntu 24.04 and 26.04, and assume that you can open Terminal on your Mac. Replace `ADDRESS` with the VPS's address. Some providers let you in as `ubuntu`, such as OVH, and others as `root`, such as Vultr. For those, write `root@ADDRESS` wherever this guide has `ubuntu@ADDRESS`. Leave the `sudo` in either way.

1. Create a plan with Ubuntu 26.04 or 24.04 ([which one](#which-one-to-rent)). Add your SSH key if the provider offers it. At Vultr you add it first, in your account under SSH Keys, and then choose it.
2. Sign in to it:

```bash
ssh ubuntu@ADDRESS
```

   Turn on its firewall before anything else. This lets only you in. Answer `y`:

```bash
sudo ufw allow OpenSSH && sudo ufw enable
```

3. Fetch the installer and run it:

```bash
curl -fsSLO https://raw.githubusercontent.com/jssblngr/mmoconcept/main/tools/packaging/server/update.sh
```

```bash
sudo sh update.sh
```

It downloads the newest [published version](https://github.com/jssblngr/mmoconcept/releases), about 800 MB, checks it and puts it in /opt/clearing. It creates a user `clearing` nobody can sign in as, and starts the server as a service that comes back after crashes and reboots. It does not open any firewall port. The same program [updates the server](#10-update-to-a-new-version) later.

4. Tell the server its public address, so its connect.cfg is ready to bundle:

```bash
sudo systemctl stop clearing
```

```bash
sudo nano /opt/clearing/world-data/server.cfg
```

Set `public_address="ADDRESS"`, or the name you bought. You can also change `name` and `motd`. Save with Ctrl+O and Enter, then leave with Ctrl+X.

```bash
sudo systemctl start clearing
```

5. When you are ready to let friends in, allow the game port:

```bash
sudo ufw allow 32732/udp
```

If your provider has a firewall of its own in its web console, add a rule for inbound UDP 32732 there too. This step makes the server reachable from the internet. Undo it with `sudo ufw delete allow 32732/udp`.

6. Bring connect.cfg back to your Mac. In a Mac Terminal:

```bash
ssh ubuntu@ADDRESS sudo cat /opt/clearing/world-data/connect.cfg > ~/Desktop/connect.cfg
```

Then build the player downloads as in step 3.

7. Have the world [copied to your Mac every night](#7-backups).

To put in a package you built yourself, copy its ZIP to the server, unzip it there and run `sudo sh install-linux.sh` in its folder.

## 5. Invite a friend

On the VPS:

```bash
sudo -u clearing /opt/clearing/admin.sh invite 1 7 for-my-friend
```

This prints a code that works once for seven days. Send the download and the code separately, for example the ZIP through a file-sharing link and the code in a text message. Send them [Start here](beta-guide.md) as well: it is short, with pictures, and has what matters in a first evening. The whole [player guide](player-guide.md) is in the ZIP as How to play.txt.

## 6. Everyday commands

On a VPS, `admin.sh` works whether the server is running or stopped:

```bash
sudo -u clearing /opt/clearing/admin.sh status
```

| Command | Does |
| --- | --- |
| `status` | Who is online, and how hard the server is working |
| `invite [uses] [days] [note]` | Make an invitation code |
| `invites` / `revoke CODE` | List or cancel unused codes |
| `accounts` | Accounts and their travelers |
| `recover ACCOUNT` | One-time code your friend enters under Forgot password (24 hours) |
| `disable ACCOUNT` / `enable ACCOUNT` | Pause an account and sign it out. `enable` also lets somebody back in whom a game master has sent away. |
| `kick NAME` | Sign a traveler out. They can return at once. |
| `jail NAME [TIME] [reason]` | Put a traveler behind bars in the gaol at Fort Rostock. [More below](#sending-somebody-to-the-gaol). |
| `solitary NAME [TIME] [reason]` | The same, but alone in a shut cell |
| `free NAME` / `jailed` | Let them out again, or see who is in, for how long and why |
| `say MESSAGE` | A notice to everyone online |
| `weather` | The month, the sky, how cold it is and how much snow lies. It only tells; nothing changes the weather of a real world. |
| `sail NAME` | Puts a traveler back aboard ship, in port, to choose again who they are, and to be born to those people (0.91). Signs them out first. They keep everything and are not paid twice. |
| `gm` | Who is a game master |
| `gm ACCOUNT` / `gm ACCOUNT off` | Makes an account a game master, or ends it, at once ([below](#game-masters)) |
| `cloak NAME` | Gives a traveler the game master's figure, or takes it off again: a coat like the evening sky, and a light in each hand (0.111). Everybody near sees it get dark and the ground open when they sign in or out, go somewhere at once, or are given it. Only a look: it gives no powers. A game master can do it themselves. |
| `practice [NAME]` | Sets down a practice amber by a traveler (the first online if you name nobody), so that whoever is near can try [the draw](decisions.md#0491--the-draw). It crumbles once it is drawn, so nobody gains anything. A new one replaces the last. |
| `backup` | Save everyone and write a backup now |
| `legacy` / `import FILE ACCOUNT [Name]` | Bring an older traveler across (section 9) |
| `restore FILE` | Replace the world from a backup (server stopped) |
| `stop` | Save everyone, back up and close |

In the window of a server you started yourself, with Host Kettlewick.command for example, type the same commands directly.

| Task | Linux VPS | Host Kettlewick.command on a Mac |
| --- | --- | --- |
| Start | `sudo systemctl start clearing` | double-click it |
| Stop safely | `sudo systemctl stop clearing` | type `stop`, or press Ctrl+C in its window |
| Logs | `journalctl -u clearing -f` | its window |

Stopping safely saves every traveler and writes a backup. If the server crashes instead, it will have saved within the last quarter second of play or a little more.

If the computer loses power, a Linux server loses about the last five seconds, and in our tests it never lost a traveler. It asks the disk every few seconds to finish writing. On a Mac it asks too, but a Mac may say yes too early.

**Players come back by themselves.** When the server stops, their game waits for three minutes. If it is up again by then, they are back where they stood without a password. After a crash it takes about half a minute before the server can start again.

### Game masters

A game master can help from inside the game, without your server's window. Make one only of somebody you would trust with the whole evening. It can be you.

**Give them a second account for it,** with an invitation of its own, and leave the one they play with as it is. Every traveler on a game master's account has the powers. An account can be signed in once at a time, so with two they can also have both open at once.

1. Look up the account with `accounts`. It is the account, not the traveler.
2. Type `gm ACCOUNT`. If they are in the game, they are told at once. Otherwise it is there when they sign in.
3. In the game they press **Shift+F12** (on a Mac laptop perhaps fn+Shift+F12).
4. `gm ACCOUNT off` ends it, at once as well. `gm` alone says who is one.

**What they can do:** go anywhere, go to somebody or bring them, send somebody or everybody near to a place on the list, put somebody back on their feet, get somebody unstuck, send somebody away for ten minutes, [keep somebody in the gaol](#sending-somebody-to-the-gaol) for up to a day, say something to everybody, and change the hour and the sky for everybody. And nothing can hurt them, if they turn that on. [Every button](dev-panel.md#the-game-masters-list)

**They can also go unseen,** and watch and listen without anybody knowing. The [player guide](player-guide.md#if-something-goes-wrong) tells players that this can happen. The log has when it begins and ends, and `who` in your window shows them as `unseen`.

**What they can't do:** give anybody anything, or touch accounts, invitations, passwords or backups. They can't stop the server or make another game master. That is all still done here.

**The server's log has everything they do,** on lines marked `GM`. To see only those on a Linux server:

```bash
journalctl -u clearing | grep "GM "
```

**Ask them for a password they use nowhere else.** Whoever has it has all of the above.

### Sending somebody to the gaol

For a friend, or a friend of a friend, who spoils it for the others. Since 0.112 Fort Rostock has a gaol, and there are two ways to be kept in it:

- **Behind bars:** they can go about in the four open cells and the passage, and talk with whoever else is there. If they go out at the gate they are put back.
- **In solitary:** alone in a cell that nobody can walk into or out of.

**A game master** has it on their panel, under the name they have chosen: **Behind bars** or **In solitary**, then 30 minutes, 2 hours or a day, and **Let them out**. Only for somebody who is in the game, and not for another game master. Whom you have put there they can neither move nor let out.

**You** can do it in the server's window or with the admin tool, for anybody and for longer:

- `jail Mara` puts Mara behind bars for half an hour, and `solitary Mara` alone in a cell. `jail Mara 45`, `jail Mara 2h` or `jail Mara 3d` is for 45 minutes, two hours or three days, and the same goes for `solitary`. 30 days is the most.
- **Whatever you write after that is shown to them,** so say what it is for: `jail Mara 2h shouting at people`.
- `free Mara` lets them out at once, whoever put them there. `jailed` lists who is in, and which game master did it.

**What it means for them**

- **It holds for every traveler on the account,** and goes on while they are signed out or the server is stopped. If they aren't there, they go in when they next sign in.
- **They can talk,** but only people in the gaol hear them. They lose nothing, and come out where they were before.
- To send the same person down again for longer, just do it again. The new time takes the place of the old.
- **To keep somebody out altogether** there is `disable ACCOUNT`.

## 7. Backups

The server backs up world-data by itself:

- when it starts
- when it stops cleanly
- every 6 hours

Each backup is a ZIP in `world-data/backups/`, named after when it was made, in UTC. It checks that each new backup reads back whole before it deletes any old one.

**What it keeps:**

- the newest 30
- the last one of each day, for the newest seven days that have one
- the same once more for those made at a start, whose names end in `-start`. They are counted apart from the others, so they can't take their place

That is never more than 44. So a server that falls over and starts again all night, or even for weeks, still has good ones from before. If the world turns out to be damaged after that, restore one from before it began.

Backups are made while the world goes on, and nobody notices one. Each holds the world as it was at one moment. The one made at a start comes before anybody can join: it takes a third of a second with 1,000 accounts and two seconds with 5,000.

### Copies on your Mac, every night

A backup on the same machine does not protect you if that machine is lost. So let your Mac fetch them:

1. Double-click **Back Up Kettlewick.command** in the repository.
2. Type how you sign in to the server, for example `ubuntu@ADDRESS`. It signs in once, as you, so that from then on this Mac may fetch backups there.

It copies all of them to `KettlewickBackups` in your home folder at once, and again every night at 3:40. A Mac that sleeps then does it when it wakes. Double-click it again whenever you want one now: it says how many there are and from when the newest is.

- **Nothing is ever deleted there,** not even what the server has thrown away. They are small: 19 KB each with twelve new travelers.
- **Each copy is checked** against what the server says it holds. One that didn't arrive whole is fetched again.
- **If it fails for three days,** your Mac says so.
- **The server gets no way into your Mac,** and the key your Mac uses can only fetch backups. It can't change or delete one, or run anything. To take it away, on the server: `sudo /opt/clearing/copies.sh forget`
- **To stop it:** `sh tools/backup.sh stop`. What you have stays.
- **On another Linux computer** use `sh tools/backup.sh`, which says what to add to crontab.

The server has to be newer than 0.106 for this.

Keep backups private. They contain password hashes and the server's private identity key. Passwords themselves are never stored.

Try [a restore](#8-restore-a-backup) once, before you need it.

## 8. Restore a backup

1. Stop the server: `sudo systemctl stop clearing`
2. Restore, using the backup's full path:

```bash
sudo -u clearing /opt/clearing/admin.sh restore /opt/clearing/world-data/backups/world-20261216-090000-auto.zip
```

3. Start the server: `sudo systemctl start clearing`

**From a copy on your Mac,** for example because the server is lost and you have put a new one up as in step 4, carry it over first. In a Mac Terminal:

```bash
scp ~/KettlewickBackups/world-20261216-090000-auto.zip ubuntu@ADDRESS:
```

Then on the server, before the three steps above:

```bash
sudo install -o clearing -m 600 world-20261216-090000-auto.zip /opt/clearing/world-data/backups/
```

The server's identity is in the backup as well, so players' games still trust it at its new place. Everybody signs in once more after a restore.

The data being replaced is moved into `world-data/replaced-DATE/`, never deleted. If you restored the wrong file, restore again or move those folders back.

## 9. Bring your earlier travelers across

Older playtests saved travelers on your Mac, in `~/Library/Application Support/Godot/app_userdata/The Clearing/`:

| Saved under | Was |
| --- | --- |
| `shared-v1/Name.json` | 0.32–0.35 shared play |
| `friends-v1/Name.json` | Friend trials |
| `clearing-v1.json` | Your solo F5 traveler |

The server never claims these by name. You choose which account receives each one. The original file is copied and never changed.

1. Create the account first: sign in through the game with your invitation.
2. On your Mac, copy the file to the server:

```bash
scp ~/Library/Application\ Support/Godot/app_userdata/The\ Clearing/shared-v1/Mara.json ubuntu@ADDRESS:/tmp/
```

3. On the server, import it onto the account:

```bash
sudo -u clearing /opt/clearing/admin.sh import /tmp/Mara.json youraccount
```

Add a name at the end to give the traveler a new name, which the solo traveler needs. Possessions, clothing, training and discoveries come across intact.

When the server runs from source on your Mac, `legacy` lists these files with ready-to-paste paths. Put a path in double quotes if it contains spaces.

## 10. Update to a new version

On a Linux server:

```bash
sudo /opt/clearing/update.sh
```

It fetches the newest published version, checks the download and tries it out while the old one still runs. Whoever is playing is told and has a minute. Then the server closes, saves, backs up and comes back with the new version, usually within a minute.

- **To give people longer than a minute:** `sudo /opt/clearing/update.sh in 15`. Everybody in the world is told at once that the server closes in 15 minutes, and again when 5 minutes and when 1 are left. For longer times they also hear it at 60, 30 and 15. The download comes first, so the time begins when it says so.
- **To call it off while it waits:** Ctrl+C, or `sudo /opt/clearing/update.sh cancel` from anywhere. They are told that the server stays open. If your connection breaks, it goes on waiting.
- **If nobody is in the world, it doesn't wait.** `now` in place of `in 15` doesn't wait for anybody.
- **If the new version doesn't come up, or has fewer accounts or travelers than there were,** the old one and its world are put back by themselves. It says so.
- **If your connection breaks while it changes,** it goes on by itself. What it did is in `/opt/clearing/update.log`.
- **To go back later:** `sudo /opt/clearing/update.sh undo`. That puts back the version before **and the world as it was then,** because older versions can't always read newer travelers. What was played since is set aside in `world-data/replaced-DATE`. It can go back one version. `undo in 15` gives people time here too.
- **A server of 0.106 or older** hasn't got `update.sh` yet. Fetch and run it once as in [step 4](#4-bring-a-linux-vps-online): it sees that there is a server and updates it.
- **It needs about 3 GB free** and keeps the version before, another 1.3 GB.

**Only to published versions.** Players' games [follow by themselves](#how-players-follow), but only to what is published. Try daily changes on your own server at home. F5 from a newer `main` can't join the live one.

### How players follow

Since 0.115 a player's game updates itself. At its start it asks the server which version it runs. When that is newer, it fetches what has changed from the releases page, closes, and opens again by itself. From 0.113.0 to 0.114.0 that would have been 0.8 MB in place of 800. Nobody has to do anything, and it happens before they type a password.

- **Everybody with a download from before 0.115 needs a new one, once.** The older games don't know how.
- **It follows the server, not the newest release.** So publish first and then update the server, in whatever order your evening allows. Players stay on the old version until the server changes.
- **After `update.sh undo`** their games offer a button to go back with it.
- **When only the last number differs,** nobody is turned away. 0.123.0 and 0.123.1 can play together, and a game fetches the newer one when it can.
- **A phone or tablet fetches nothing by itself.** Apple brings it through TestFlight, Google through Google Play. The gate says so and has a button that opens it. So wait until both have the new version before you update the server.
- **Sometimes it takes a whole new download.** That is so after a new Godot, or when `project.godot`, `start.gd` or `start.tscn` has changed. The gate says so and opens the download page for them. The build says so as well, in `update.json` on the release.
- **If a new version won't start,** the one they installed comes back by itself at the fourth try, and says so.
- **It comes only from this game's own releases page,** over an encrypted connection, and is checked before it is used. A server can only say a version number. It can't send anybody a program.
- **Downloads you build yourself** with a connect.cfg update in the same way, as long as their version was published. Versions that were never published can't be followed.

Ready-made downloads of each published version are on the [GitHub releases page](https://github.com/jssblngr/mmoconcept/releases). From the first release after 0.125 they go to the friends' world by themselves, at the address called `HOME` in [profile.gd](../game/client/profile.gd). For any other world players type your address at the gate, under **Server**. If the friends' server moves, change `HOME` and make a release, and until they have it players type the new one. Players and server must run the same version. Only its last number may differ.

To publish a version there, press the button: **Actions, Release, Run workflow** on GitHub. [Making a release](releasing.md) says what to choose and what comes next. It builds every download with `tools/package.sh`, makes [the small update](#how-players-follow) from the last release to this one, and sends the same version to TestFlight and Google Play. Publish every version you put on the server, for that is what the updates hang on. Bundled-address downloads (step 4) still come from your own `sh tools/package.sh --connect …`.

The 0.125.0 build uses protocol 116, so the server and every player must update together. Saves are as before, still archive 36. The land has changed in one place, beside the road from the pier to Pebblewick, and the tile check with it: it is `0a83e933adc7` now. Nothing needs setting up. There is a [school](project-status.md#0125--a-school-by-the-pier--2-january) there, and eight more residents: Comfrey, Bolt, Dot, Fitch, Ilse, Osbert, Hew and Mina.

The 0.124.0 build uses protocol 115, so the server and every player must update together. Saves and land are as in 0.123.0. Nothing needs setting up. Ten farmers and hunters live round Pebblewick now, and fall only while a Healer is there who can help.

The 0.123.0 build uses protocol 114, so the server and every player must update together. Saves and land are as in 0.122.0. Nothing needs setting up. All hair looks new, and there are [more hairstyles and crowns](art/looks/hair/README.md#five-more-for-each-people) to choose from. An older version gives whoever chose one of those the hair their face came with.

The 0.122.0 build uses protocol 113, so the server and every player must update together. Saves and land are as in 0.121.0, and older versions pass over what is new in them. Nothing needs setting up.

The 0.121.0 build uses protocol 112, so the server and every player must update together. Saves and land are as in 0.120.0. Nothing needs setting up. Fish are [hooked with the pointer](crafting/fishing.md) now, and pull eight ways. Tell your players that **E** no longer hooks one.

The 0.120.0 build uses protocol 111, so the server and every player must update together. Saves and land are as in 0.119.0. Nothing needs setting up. There are eight faces to choose from for every people where there were five. Travelers keep the face they have. Going back to 0.119, anybody who took one of the new ones gets the first face of their people instead, and it stays so once they are saved there.

The 0.119.0 build uses protocol 110, so the server and every player must update together. Saves gain one small number that older versions pass over, and the land is as in 0.118.0. Nothing needs setting up.

The 0.118.0 build uses protocol 109, so the server and every player must update together. Saves and land are as in 0.117.0. Nothing needs setting up. Players can [show how they feel](emotes.md) now, on T. `/me` is speech, so the gaol keeps it in as well, and no game master who is unseen is given away by either.

The 0.117.0 build uses protocol 108, so the server and every player must update together. Saves and land are as in 0.116.1. Nothing needs setting up. What changes is how steering holds to whoever one presses on, which the server and the players' games have to work out alike.

The 0.116.1 build uses protocol 107, so the server and every player must update together. Land and saves are as in 0.116.0. Fish fetch half of what they did, and nothing needs setting up.

The 0.116.0 build uses protocol 106, so the server and every player must update together. Saves and land are as in 0.114. Nothing needs setting up. During [a closed beta](#a-closed-beta) everybody has the amulet now, and whoever has none gets it the next time they sign in.

The 0.115.1 build uses protocol 106, so the server and every player must update together. Land and saves are as in 0.115.0. Prices change, mantles leave the shops, and nothing needs setting up.

The 0.115.0 build uses protocol 105, and saves and land are as in 0.114. Host and players still need the same version. From here on players' games fetch it themselves. Nothing needs setting up. There is no separate server download for Windows or Mac any more: on a Mac use Host Kettlewick.command. A world from either can be [moved](#11-move-the-world-to-another-computer) to Linux as it is.

The 0.114.0 build uses protocol 105, so the server and every player must update together. Travelers are saved in a new form (36), so **make a backup first:** an older version can’t read them. Land is as in 0.113. Nothing needs setting up, unless you want to run [a closed beta](#a-closed-beta).

The 0.113.0 build uses protocol 104, so the server and every player must update together. Travelers are saved in a new form (35), so **make a backup first:** an older version can’t read them. Borrowed rods and bows turn into things in the satchel, or in the sea chest when it is full. Land is as in 0.112, and nothing needs setting up.

The 0.112.0 build uses protocol 103, so the server and every player must update together. The land has changed in one place, at Fort Rostock, and the tile check with it: it is `d86ef9b6f557` now. Saves are as in 0.111. Who is in the gaol is kept in a new file, `gaol.json` in world-data. It appears the first time you send somebody there, and is in the backups. Nothing needs setting up.

The 0.111.0 build uses protocol 102, so the server and every player must update together. Saves, settings and land are as in 0.110. Whoever had the hooded figure from `cloak` has the new one. Nothing needs setting up.

The 0.110.0 build uses protocol 101, so the server and every player must update together. Saves and land are as in 0.109. Nobody is a game master until you make somebody one ([section 6](#game-masters)). Nothing needs setting up.

The 0.109.0 build uses protocol 100, so the server and every player must update together. Saves and land are as in 0.107, and nothing needs setting up.

The 0.107.0 build uses protocol 98, so the server and every player must update together. Saves and land are as in 0.106, and nothing needs setting up.

The 0.106.0 build uses protocol 97, so the server and every player must update together. Saves and land are as in 0.105. There is one new setting, `teleport`, and it is off. To turn it on, add `teleport=true` to the lines under `[server]` in server.cfg ([section 12](#12-settings-servercfg)). Nothing else needs setting up.

The 0.105.0 build uses protocol 96, so the server and every player must update together. The land has changed in one small place, and the tile check with it. Saves are as in 0.104. Who lies fallow, and what has yet to settle for whom, is kept in `lucid.json` in world-data with the rest about lucids. Stop the server with `stop`, as always: whoever is in the Fallow at that moment counts as asleep there from then on. Nothing needs setting up.

The 0.104.0 build uses protocol 95, so the server and every player must update together. A friend's lucid stays a few minutes after the friend has signed in. Travelers, land and world-data are as in 0.103, and nothing needs setting up.

The 0.103.0 build uses protocol 94, so the server and every player must update together. What changed is for solo play. Travelers and land are as in 0.102, and nothing needs setting up.

The 0.103.0 build uses protocol 94 and traveler archive 35, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Once 0.103 has saved a traveler, older versions can't open them. The land is as in 0.100. Nothing needs setting up, unless you want to run [a closed beta](#a-closed-beta).

The 0.102.0 build uses protocol 93, so the server and every player must update together. Travelers and land are as in 0.100. Friends who are signed out can walk along in their sleep now. World-data gets one more small file for it, `lucid.json`: who has travelled with whom, and what sleepers have learned. Backups include it. Without it nobody loses more than that. Nothing needs setting up.

The 0.100.0 build uses protocol 91 and much new land north of Cedarhearth, so the server and every player must update together. Saves are archive 34 as before, but 0.99 and earlier cannot read a traveler who carries something from up there, so **back up world-data first** (type `backup` or copy the folder). Travelers wake where they were. Nothing needs setting up.

The 0.97.0 build uses protocol 88, traveler archive 34 and slightly new land past Fort Rostock, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Once 0.97 has saved a traveler, older versions can't open them. Nothing needs setting up.

The 0.96.0 build uses protocol 87 and traveler archive 33, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Once 0.96 has saved a traveler, older versions can't open them. The land is as in 0.94. Nothing needs setting up.

The 0.95.0 build uses protocol 86 and traveler archive 32, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Travelers can owe something now, for two minutes at most. Once 0.95 has saved a traveler, older versions can't open them. The land is as in 0.94. Nothing needs setting up.

The 0.94.0 build uses protocol 85 and a new land, so the server and every player must update together. Saves are archive 31 as in 0.93. The land is new only east of Fort Rostock, so travelers wake where they were. Nothing needs setting up.

The 0.93.0 build uses protocol 84 and traveler archive 31, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Torches burn down now, and every traveler gets two more the first time they return. Once 0.93 has saved a traveler, older versions can't open them. The land is as before. Nothing needs setting up.

The 0.92.0 build uses protocol 83, so the server and every player must update together. The land is as in 0.91. Saves keep their form, archive 30, but 0.91 and earlier cannot read a traveler who carries bait or a lure, so back up world-data first. Nothing needs setting up.

The 0.91.0 build uses protocol 82, so the server and every player must update together. Saves are archive 30 and the land is as in 0.89 and 0.90. Nothing needs setting up. **Back up world-data first all the same** (type `backup` or copy the folder), because travelers can change for good now: whoever comes ashore new is born to their people, and whoever is there already may ask Tarn, once, to sail again. Nobody changes who doesn't ask. `sail NAME` does the same without his warning, so tell them first that they will come ashore stronger in some things and weaker in others.

The 0.90.0 build uses protocol 81, so the server and every player must update together. Saves and land are as in 0.89. Nothing needs setting up.

The 0.89.0 build uses protocol 80, so the server and every player must update together. The land has a few new dens and the tile check has changed with it. Saves are as in 0.88. Nothing needs setting up.

The 0.88.0 build uses protocol 79, so the server and every player must update together. Saves and land are as in 0.86 and 0.87. The Linux server package has a new folder, `native`. Copy it along with the program, or let `install-linux.sh` do it. Nothing needs setting up.

The 0.87.0 build uses protocol 78, so the server and every player must update together. Saves and land are as in 0.86. The server writes one new file in world-data, `sessions.json`: who may come back in without a password, for twelve hours. It holds no passwords and nothing anybody could sign in with, and it isn't in backups. Deleting it while the server is stopped makes everybody sign in again. Nothing needs setting up.

The 0.86.0 build uses protocol 77 and traveler archive 30, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as in 0.85. The download is about 120 MB larger, and the first import in Godot takes some minutes longer. Travelers who were here before keep their people’s painted outfit until they change something they wear. Nothing needs setting up.

The 0.85.0 build uses protocol 76, so the server and every player must update together. The land has changed in one small place, and the tile check with it. Saves are as in 0.84. Nothing needs setting up.

The 0.84.1 build uses protocol 75, so the server and every player must update together. Saves are as in 0.84.0. Fish sell for less, and nothing needs setting up.

The 0.84.0 build uses protocol 74 and traveler archive 27, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as it was. Nothing needs setting up.

The 0.83.0 build uses protocol 73 and traveler archive 26, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as it was. Nothing needs setting up.

The 0.82.0 build uses protocol 72 and traveler archive 25, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as it was. In a shared world nothing else changes yet: what a people is born with is for playing alone until it has been tried. Nothing needs setting up.

The 0.80.0 build uses protocol 70 and traveler archive 24, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as it was. Nothing needs setting up.

The 0.81.0 build uses protocol 71 and traveler archive 24, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by this one. The land is as it was. Nothing needs setting up.

The 0.79.0 build uses protocol 69 and still traveler archive 23, so the server and every player must update together. The land and the saves are as they were. Up to 100 `max_players` nothing needs setting up. If yours is higher, the server now uses [more than one port](#more-than-100-people), and you have to open them.

The 0.77.0 build uses protocol 67 and still traveler archive 23, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): 0.76 refuses a traveler who carries one of the four new things creatures leave behind. The land is as it was, with nearly twice as many creatures on it. In our tests the server needed about 130 MB more memory for them, and about 5% more of its processor with sixty people on. Nothing needs setting up.

The 0.76.1 build still uses protocol 66 and traveler archive 23, and the server and every player must update together, because their versions have to match. The land and the saves are as they were. Nothing needs setting up.

The 0.76.0 build uses protocol 66 and traveler archive 23, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by 0.76. The land is as it was. Since 0.75 the server writes one new small file in world-data, `named.json`, the first time it has something to put there, and keeps it in every backup. It holds no names of travelers. **It gives away a secret, so don’t read it if you play in your own world.** Nothing needs setting up.

The 0.74.0 build uses protocol 64 and still traveler archive 21, and the server and every player must update together. The land and the saves are as they were. Nothing needs setting up.

The 0.73.0 build uses protocol 63 and traveler archive 21, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by 0.73, so that nobody loses what is in their sea chest. The chest is part of each traveler’s own file, so your backups already hold it. The land has changed in one spot, inside the Copper Kettle. Nothing needs setting up.

The 0.72.2 build still uses protocol 62 and traveler archive 20, and the server and every player must update together, because their versions have to match. The land and the saves are as they were. Nothing needs setting up.

The 0.72.1 build still uses protocol 62 and traveler archive 20, and the server and every player must update together, because their versions have to match. The land and the saves are as they were. Nothing needs setting up.

The 0.72.0 build uses protocol 62 and the same traveler archive 20 and world tiles as 0.71.0, so the server and every player must update together. Nothing in world-data changes.

The 0.71.0 build uses protocol 61 and traveler archive 20, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by 0.71. The land has changed at the Earth’s shrines and in a few places further out. Everybody comes up in Pebblewick after going to ground until they have touched another shrine. Nothing needs setting up.

The 0.70.0 build uses protocol 60 and traveler archive 19, so the server and every player must update together. Saves are as they were. The server writes one new file in world-data, `coach.json`, and keeps it in every backup: where and since when Barrow, who takes the goods to Fort Rostock, has been lying on the road. If a Healer can’t be found and you want him up again, stop the server, delete that file and start it. Nothing needs setting up.

The 0.69.1 build still uses protocol 59 and traveler archive 19, and the server and every player must update together, because their versions have to match. The land and the saves are as they were. Nothing needs setting up.

The 0.69.0 build uses protocol 59 and traveler archive 19, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by 0.69. The land is as it was. Nothing needs setting up.

The 0.68.1 build still uses protocol 58 and traveler archive 18, and the server and every player must update together, because the shore at Moonpool has changed. Saves are as they were. Nothing needs setting up.

The 0.68.0 build uses protocol 58 and traveler archive 18, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): every earlier version refuses a traveler saved by 0.68. Healers keep everything they have learned. Their ranks in Spirit and Flow become Kindling the first time they sign in, for exactly what they cost. Some may notice that their Spirit bar holds less and fills faster: that is meant. Nothing needs setting up.

The 0.67.1 build still uses protocol 57 and traveler archive 17, and the server and every player must update together, because their versions have to match. The land and the saves are as they were. Nothing needs setting up.

The 0.67.0 build still uses protocol 57 and traveler archive 17, and the server and every player must update together, because the land has changed along the road to Fort Rostock and two residents are new. Saves are as they were. Nothing needs setting up.

The 0.66.0 build still uses protocol 57 and traveler archive 17, and the server and every player must update together. It adds a loading screen on each player’s computer. The server looks its files over at every start, as before. The world, the saves and the server’s work are as they were. Nothing needs setting up.

The 0.64.0 build uses protocol 57 and traveler archive 17, so the server and every player must update together; a player on 0.63.0 is refused with a message asking for the new version. Saves open as before. The server now keeps a note of the land each traveler has walked, in squares of 32 m, with their save and at most 9 KB for each. Nothing needs setting up.

The 0.63.0 build still uses protocol 56 and traveler archive 17, and the server and every player must update together. Players’ computers make new land ready on another processor core and slow down in the background. The world, the saves and the server’s work are as they were in 0.62. Coming from 0.61 or earlier, back up world-data first, as below. Nothing needs setting up.

The 0.62.0 build uses protocol 56 and traveler archive 17, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): 0.61 and earlier refuse a traveler saved by 0.62. Healers keep everything. A Healer’s trial no longer needs three players at once. Whoever was half way through the old one should ask Sella. Nothing needs setting up.

The 0.61.0 build still uses protocol 55 and traveler archive 16, and the server and every player must update together. It adds graphics settings on each player’s own computer. The world, the saves and the server’s work are as they were. Nothing needs setting up.

The 0.60.2 build still uses protocol 55 and traveler archive 16, and the server and every player must update together. Nobody has a painted face any more: a traveler who had one gets the same person made anew, and keeps their colours. Use `sail NAME` for anyone who would like to choose. Nothing needs setting up.

The 0.60.1 build uses protocol 55, so the server and every player must update together. The world and the saves are as they were, at archive 16. Nothing needs setting up.

The 0.60.0 build uses protocol 54 and traveler archive 16, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): 0.59 and earlier refuse a traveler saved by 0.60. New travelers choose their colours at the ship's barber. Travelers you already have look as they did. Use `sail NAME` for anyone who would like to choose. Nothing needs setting up.

The 0.59.2 build uses protocol 53, so the server and every player must update together. Saves stay at archive 15. The server now knows where there is a roof, so torches stay lit and no snow lies there. New travelers come ashore at the world’s own hour. Some summer storms bring thunder, and `weather` in the server window says when one does. Nothing needs setting up.

The 0.59.1 build uses protocol 52, so the server and every player must update together. The server no longer stops a traveler who picks something up, speaks to somebody or changes places. The world and the saves are as they were, at archive 15. Nothing needs setting up.

The 0.59.0 build uses protocol 51, so the server and every player must update together. Saves stay at archive 15. It adds seasons and weather, which the server decides for everyone. On its first start it writes `weather.json` in world-data and keeps it in every backup. It holds the number that all the weather follows from, so don’t share it: whoever has it could work out every storm to come. If it is lost, the world simply gets other weather. Nothing needs setting up. `weather` in the server window tells you the season, the sky and how much snow lies.

The 0.58.1 build uses protocol 50, so the server and every player must update together. Woods near the farms have changed shape, and trees block the way. Saves stay at archive 15. Nothing needs setting up, and a traveler left where a tree now stands wakes a step beside it.

The 0.58.0 build uses protocol 49 and traveler archive 15, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): 0.57 and earlier refuse a traveler saved by 0.58. New travelers now begin aboard a ship and appear in the world when they step ashore. Travelers you already have stay where they are and keep everything, but look like the nearest of the fourteen painted people. Use `sail NAME` for anyone who would like to choose. Players can no longer change their people with F7.

The 0.57.0 build uses protocol 48, so the server and every player must update together. It adds a practice bow, lent in the Fighter's Yard in Pebblewick, and some creatures notice travelers from further off. Saves stay at archive 14. Nothing needs setting up.

The 0.56.0 build uses protocol 47 and traveler archive 14, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder): 0.55 and earlier refuse a traveler saved by 0.56. It joins the Open Frontier to everything since 0.48. The world is four times larger, with about 5,150 creatures; only those near somebody are awake, so the server still needs only a few percent of one core for four travelers. Travelers keep their places, and anyone left standing in what is now water steps to the nearest shore. The toll at Chum's bridge is in `game/data/gates.json`; change it on the server and in the downloads together.

The 0.55.0 build uses protocol 46, so the server and every player must update together. It adds the world map and new signposts. Saves stay at archive 13. A traveler taken back to 0.54 keeps everything but the maps they bought or earned.

The 0.54.0 build used protocol 45. It brings the Redjaw Hive to the version with fishing, felling and the forge (0.50 to 0.53). Saves stay at archive 13, but 0.53 does not know the hive's goods, so back up world-data before updating in case you want to go back.

The 0.49.1 build, never on `main`, used protocol 23. The Queen's amber is now drawn for among those who fought her. `practice` in the server window sets down one to try it with. A refused sign-in now stays connected for up to two seconds, so that a slow computer still reads why. A draw that is still open when the server stops is lost, like anything else lying on the ground.

The 0.49.0 build, never on `main`, used protocol 22. It adds the Redjaw Hive under the North Farms, with about 310 more creatures. Saves stay at archive 13, but 0.48 does not know the new goods, so back up world-data before updating in case you want to go back. The Queen is always in her chamber after a restart.

The 0.48.0 build uses protocol 21 and traveler archive 13, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Travelers keep every rank and possession, but each rank now gives less, so tell your players that they will feel weaker at first and that the forest is harder. Rolling back needs the backup, because 0.47 refuses archive 13.

A second 0.48.0, the Open Frontier, was never on `main`. It also used protocol 21, but archive 12, and is part of 0.56.0. Its saves load in 0.56.0.

The 0.47.0 build uses protocol 20, so the server and every player must update together. Saves stay at archive 12. Each account file gains a friends list and a traveler with a larger pack remembers it. Travelers who carry more than the new satchel holds keep everything. Rolling back to 0.46 works, but forgets larger packs.

The 0.46.0 build uses protocol 19 and traveler archive 12, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). Every traveler is given a torch the first time they return. A day now lasts 100 minutes instead of 50, and the moon has phases. Both follow the computer's clock, so there is nothing to set. Rolling back needs the backup, because 0.45 refuses archive 12.

The 0.38.0 build uses protocol 5 and traveler archive 8, so the server and every player must update together. It adds the hidden cost of departing; older travelers load owing nothing. Back up the world before upgrading. Rolling back requires the matching pre-upgrade backup, because 0.36.3 refuses archive 8.

The 0.41.0 build uses protocol 11 and the same traveler archive 10, so the server and every player must update together; a player on 0.40.1 is refused with a message asking for the new download. The land now has hills and valleys and slopes change walking pace, which the server and every client must agree on. Nothing in world-data changes shape and travellers keep their places (they stand on the new ground), but take a backup anyway.

The 0.40.1 build uses protocol 10 and the same traveler archive 10 as 0.40.0, so the server and every player must update together; a player on 0.40.0 is refused with a message asking for the new download. It fixes the concealed ways and the lagoon causeway, which stopped travellers a few metres from the shore on a real server and in solo play. Movement rules run on both the server and every client, which is why both must match. Nothing in world-data changes shape, but take a backup anyway.

The 0.40.0 build uses protocol 9 and traveler archive 10, so the server and every player must update together; a player on 0.39.0 is refused with a message asking for the new download. **Back up world-data first** (type `backup` or copy the folder). It adds hidden teachers, concealed ways, deeper falls, untraining and a shared discovery at the lagoon. Saved travellers are read as they are and written in the new shape the next time they are saved (nothing is lost). Rolling back requires the matching pre-upgrade backup, because 0.39.0 refuses archive 10. Players' clients are no longer sent their exact training numbers, so a modified client cannot read them. Teachers, their words and their conditions live in `game/data/teachers.json` and `residents.json` on the server and in every download.

The 0.39.0 build uses protocol 8 and the same traveler archive 9 as 0.38.2, so the server and every player must update together; a player on 0.38.2 is refused with a message asking for the new download. **Back up world-data first** (type `backup` or copy the folder). It brings 91 creatures of eight kinds to the west and replaces each creature's fixed teaching limit with a hidden comparison against each traveller's training. Saved travellers keep everything; nothing in their records changes shape, so 0.38.2 should still read the same world-data after a rollback (not tested), but take the backup anyway. Creatures far from every player sleep, so an empty server uses less processor time than 0.38.2 did. Creature numbers live in `game/data/creatures.json` on the server and in every download; to change them, see the paragraph on data files below.

The 0.38.2 build uses protocol 7 and traveler archive 9, so the server and every player must update together. **Back up world-data first** (type `backup` or copy the folder). It replaces the old map with the west region around the town of Tallowquay. Every traveller saved before this version stood on the old map: when they next play they wake at the new town's font with all their possessions, coins, lessons, debt, profession and clothes. The server builds no scenery at all now and starts with less memory. Rolling back requires the matching pre-upgrade backup, because 0.38.1 refuses archive 9. Creatures are addressed by stable ids, so a player on an older build is refused by version before anything else.

The 0.38.1 build uses protocol 6 and the same traveler archive 8 as 0.38.0. It adds the world workshop's tiles. A player whose tiles differ from the server's, although the version matches (for example a build made from an edited checkout), is refused with "This game's world tiles differ from the server's" and asked for the matching download. The server's first lines show `World tiles N · tile check …`; downloads built from the same files always match it. Players can't reach the tiles online yet.

Since 0.38.0 residents, teachers, items, creatures and names come from the text files in `game/data` ([how to edit them](data-files.md)). The packaged server and clients carry their own copy, built in when you run `sh tools/package.sh`. To change them on a live world, edit the files on the Mac, package again and update the server and players together. A server with a broken data file prints what is wrong and doesn't start; the previous version keeps running until you replace it.

The Training Ledger build (0.36.3) uses protocol 4 and traveler archive 7. The server migrates older travelers when they play.

1. Pull the new main and package as in step 3.
2. Copy the new Linux package to the VPS, unzip it and run `sh install-linux.sh` again from its folder. The installer stops the server, which saves and backs up first. It replaces the program and starts it again, and world-data stays untouched.
3. Send friends the new client ZIP. (Since 0.115 their games [do this themselves](#how-players-follow).)

If an update misbehaves, reinstall the previous package the same way. If needed, restore the backup made when the server stopped.

## 11. Move the world to another computer

1. Stop the server.
2. Copy the whole `world-data` folder to the new place, beside the new server program. You can leave out `world-data/engine`.
3. Start the server there.

The identity folder travels with the world, so players' games still recognise it. If the address changed, set the new `public_address` and send new downloads. Alternatively, friends can type the new address under Server at the gate. The format is the same everywhere, also in a world from the old Windows server.

## 12. Settings (server.cfg)

Stop the server before editing world-data/server.cfg.

| Setting | Default | Meaning |
| --- | --- | --- |
| name | Kettlewick | Shown at the gate |
| public_address | (empty) | The hostname or IP friends use, written into connect.cfg |
| bind_address | * | Network interface. 127.0.0.1 keeps it on this computer. |
| port | 32732 | UDP port |
| registration | invite | invite, open (anyone who can reach the server) or closed |
| max_players | 24 | Travelers in the world at once, up to 1,000. Watch `status` as you raise it, and keep `max_connections` well above it. |
| teleport | false | `true` lets everybody who is signed in go anywhere at once: Shift+F12, then **Go to a place…**. Meant for playtests. The list names hidden places too, and it is a way out of any fight, though not once somebody has fallen. Each use is written in the server’s log. Nothing else of the development panel is there. |
| max_connections | 48 | Including people at the gate |
| doors | 0 | How many UDP ports the server uses, from `port` on. 0 lets it choose: one for every hundred of `max_players`. See [below](#more-than-100-people). |
| characters_per_account | 4 | |
| idle_minutes | 60 | Save and sign out travelers left idle |
| backup_hours | 6 | Automatic backup interval |
| backup_keep | 30 | How many of the newest backups to keep. Up to 14 older ones [stay as well](#7-backups). |
| auth_per_minute | 8 | Sign-in attempts per address each minute |
| password_iterations | 600000 | Password hashing strength |
| beta_bonus | 1 | For [a closed beta](#a-closed-beta): how many times over everything teaches whoever wears the Moonstone amulet, up to 100. 1 is off. |
| motd | (empty) | A short line at the gate |

### A closed beta

Testers are given a Moonstone amulet, and with it on they learn many times as fast. Ranks are only lent: you take them back whenever you like. **Tell your testers both before they begin.** The game tells them only that the amulet works while the test lasts.

**To begin**
1. Stop the server.
2. Open `world-data/server.cfg` and put `beta_bonus=25` under `[server]`. A file from before 0.114 has no such line, so add it.
3. Start the server. It says "Closed beta · the moonstone amulet teaches 25 times as much".

New travelers have the amulet round their neck from the start. Everybody from before finds it there the next time they come in, whether Fighter, Healer or Traveller. If something else hangs there, it is in their satchel. (In 0.114 and 0.115 a Traveller had none.) With 25, about 500 ranks take 9 to 11 hours of play and 1,000 take 27 to 37 ([measured with bots](review-0.99-beta.md#how-long-it-takes)). Is it too slow or too fast? Change the number the same way. Nobody needs a new version.

**To take the ranks back**, as often as you like
1. Stop the server.
2. In the admin tool: `reset-ranks everyone`. It writes a backup first and says where.
3. Start the server.

`reset-ranks NAME` does it for one traveler, also while the server runs.

| They lose | They keep |
| --- | --- |
| Every rank, lessons begun, experience saved or owed, what they learned as somebody's lucid, and what has yet to settle in the Fallow | Name, looks, people, and being a Fighter or a Healer |
| Their sets of lessons | Belongings, glints, sea chest, maps, what they know of the land |
| Borrowing from the Sun or the Moon, until they have the ranks for it again | What they have done for people, and their skill at crafts |
| | The Moonstone amulet |

Somebody who wants to begin as a newcomer makes a new traveler. To see everybody start from nothing, amulet and all, keep the server's folder and begin with a new one.

**To end it**
1. Stop the server.
2. `reset-ranks everyone`.
3. Put `beta_bonus=1` in `server.cfg`.
4. Start the server. Testers still have the amulet. It is plain stone now, says "A keepsake" and does nothing, and nobody new gets one.

### More than 100 people

Up to `max_players=100` nothing changes: one port. Above that the server opens another UDP port for each further hundred, right after the first. With `max_players=300` those are 32732, 32733 and 32734.

1. Open all of them wherever you opened the first: the provider's firewall, `ufw allow 32732:32734/udp`, or your router.
2. Restart the server. Its window names each port it listens on.

Players still type or are sent the first one only. The server shows them on to the port with the fewest people before they sign in. If they can't reach that one, they stay at the first, which then has more to do.

Raise `max_players` in steps, with `status` open while people play. Nobody has seen a real crowd of players yet. The numbers above come from programs that walk, hunt and heal.

When many sign in within the same minute, for example after an update, some are asked to try again in a moment. Checking a password is slow on purpose. The server checks as many at once as it has cores beyond two.

### Very big battles

With about a hundred people in one fight against as many creatures, a server on its scripts alone falls into slow motion. A small extra library makes such fights run about twice as fast. On an ordinary evening it makes no difference, so don't worry if yours goes without.

- **On an Intel or AMD Linux server** it is already in the package, in the folder `native`. It needs Ubuntu 22.04, Debian 12 or newer. ARM servers go without for now.
- **From the source, on a Mac or Linux:** install Rust from [rustup.rs](https://rustup.rs), then run this once, and again after each update. The first time takes a few minutes.

```bash
sh tools/native.sh
```

When the server starts, its window says "The native part is here, for big battles." If the library is missing the server says nothing, and if it is damaged or doesn't fit, the server says so and runs without it. To leave it out on purpose, add `native=off` after `server` in the start command.

It has only been tried on Linux. On a Mac it ought to work the same, but nobody has built it there yet.

## Open questions (optional)

You can let travelers ask residents anything in their own words. An AI model answers in that resident's voice. This is off by default and the game is complete without it.

The first time 0.43 starts it leaves an example, `voices.cfg`, in world-data. To turn it on:

1. Create an API key with Anthropic. Set a monthly spending limit there first.
2. Stop the server. In `world-data/voices.cfg` set `enabled=true` and paste the key after `key=`.
3. Start the server. It prints "Open questions on" with the model and the daily limit. If something is wrong it says what, and the feature stays off.

To undo it, set `enabled=false`. For solo play the same file is in the game's own data folder.

**What it costs.** You pay for each answer. Estimates from the size of the messages, not measured bills:

| `model` | Rough cost of 1,000 answers |
| --- | --- |
| `claude-opus-5-6` (the default) | up to about $10 |
| `claude-sonnet-5-6` | about half that |
| `claude-haiku-5-5` | about 25 cents |

`per_day` (200) caps answers for the whole world and `per_traveller_per_hour` (20) caps each person. The daily count starts again when the server restarts.

**What is sent.** The question, that resident's own lines from the game files, the hour and the last few exchanges of that conversation. Travelers' names are replaced with "a traveller". Account names, addresses and speech between players are never sent. Tell your friends that typed questions leave your server. The box also says "answered by AI". The default model requires the provider to keep requests for 30 days.

**Keep the key private.** It stays in `voices.cfg` on the server. Players never receive it, and it is not in logs or backups. Keep a copy yourself.

**When it fails.** The resident shrugs and play goes on. A refused key turns the feature off until you restart.

A model on your own computer can be used free of charge if it accepts the same message format. Set `url` to its `http://127.0.0.1` address. This has not been tried with a real one.

## 13. Security: what is covered and what is not

Covered:

- **Encrypted traffic.** All traffic is encrypted with DTLS, using the server's own certificate. Downloads built with connect.cfg recognise the real server from the first launch. A game that has seen a server refuses it if its identity later changes.
- **Passwords.** They are hashed with PBKDF2-SHA256 and never written down or logged. You cannot read them.
- **Access.** New accounts need your invitation codes. Each account can be signed in at only one place, and only its owner can enter its travelers.
- **Untrusted players.** The server decides all movement, combat, healing, possessions and experience, and treats every player message as untrusted. Malformed and oversized messages are refused. Sign-in attempts and message floods are rate-limited.
- **Administration.** It only works on the server machine. No player can reach it.

Not covered yet:

- **First contact without connect.cfg.** A download built without connect.cfg trusts the first server it reaches, like SSH does. The ones on the releases page are like that: they know the friends' address and not its certificate, so the first visit is the one to make from a network you trust. Downloads built with connect.cfg have no such gap.
- **Updates rest on the GitHub account.** Players' games trust what is on this repository's releases page. Whoever could publish there could send them a program, so keep two-factor sign-in on for it.
- **Unsigned downloads.** The games are not signed by Microsoft or Apple, so friends see a warning once. Signing costs money: about $99 a year for Apple's developer program, which also covers notarization. Microsoft-trusted signing for individuals starts around $10 a month where available. Neither is needed for a private playtest.
- **Flooding.** A determined attacker can flood any small server's connection. A VPS provider absorbs more of this than a home connection.
- **Recovery is manual.** There is no email. Use `recover` when a friend forgets a password.

## 14. When something goes wrong

| You see | Try |
| --- | --- |
| Another server (process N) is using … | A server is already running on this world. Stop it, or wait 20 seconds if it crashed. |
| Cannot listen on UDP … | Something else is using the port. Change `port` or stop the other program. |
| Development mode only listens on this computer | `dev` is for testing only. Start without it. |
| Unreadable account file … | Restore the newest backup (section 8). |
| BACKUP FAILED | The disk is probably full. Free space. Older backups were kept. |
| The server is running but too busy to answer | Nothing was done. Try the command again in a moment. If it says so every time, look at the log: the world may have stopped. |
| Friends cannot connect | Check that the server is running (`systemctl status clearing`). Check the firewall rule for UDP 32732 and the address in their download. Above 100 `max_players` there are [more ports](#more-than-100-people). |
| A friend sees "identity has changed" | Did you rebuild world-data without its identity folder? Restore identity/ from a backup, or send new downloads. |
