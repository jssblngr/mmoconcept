# Making a release

For the creator. Nothing here happens by itself: a release is made when you press the button, and not before.

**Made on 2 January, and rehearsed once the same day,** with everything green in 40 minutes: all tests, all downloads, the update from 0.115.0, and the iPhone's built by Xcode 26.6 on GitHub's Mac. A second rehearsal the same day built Android's as well. **The first iPhone build went to Apple the same day,** 0.125.0 (20270102.1065), from the creator's Mac. **The first Android build is in Google Play's internal testing** since that day too, 0.125.0 (528092), put there by hand. **Not tried yet:** the keys on GitHub, and publishing.

## The button

1. **Read [next.md](releases/next.md).** It is what players will read: a title and what is new for them. Change it as you like, on `main`.
2. On GitHub: **Actions, Release, Run workflow.** Leave the branch at `main`.
3. Choose **next** (everybody updates together) or **fix** (a small one for the version that is out), and whether the iPhone and Android get it too.
4. Wait, about 40 minutes. If all of it is green, it is out.

It raises the version, runs every test, builds the downloads for Windows, Mac and Linux and the servers, makes the small update that players' games fetch, sends the same version to TestFlight and Google Play, and publishes. Nothing is published before all the tests have passed and every download is built.

**Then, in this order:**

1. **Wait until TestFlight and Google Play have it,** usually some minutes after it was sent. Apple writes to you.
2. **Update the server:** `sudo /opt/clearing/update.sh in 15` ([host guide](host-guide.md#10-update-to-a-new-version)).
3. Everybody else follows by themselves. Windows, Mac and Linux fetch the update as the game opens. On a phone it says so, with a button that opens TestFlight or Google Play.

**Don't wait long with the server.** TestFlight and Google Play may update phones by themselves, and a phone that is ahead of the server has to wait for it. After a **fix** that doesn't matter, because both can play together.

### Rehearse it first

The same button, with **Only a rehearsal** ticked. It does everything but publish: nothing on `main`, nothing at Apple or Google, nothing on the releases page. The iPhone's is built by Xcode on GitHub's Mac, unsigned.

### If something goes wrong

- **Before it is out:** put it right on `main` and press the button again. It keeps the number.
- **Only the iPhone's part is red:** everybody else has theirs. **Re-run failed jobs** tries that one again. Or send it from your Mac, below.
- **Only Android's part is red:** the same. Or sign and send it from your Mac, [below](#google-play-once).
- **It is out, and something is wrong with it:** put it right and release a **fix**. To go back at once: `sudo /opt/clearing/update.sh undo` on the server, and the games on computers offer to go back with it. Phones can't. On an iPhone it takes the older build in TestFlight, under Previous Builds. Google Play never goes back: there it takes a new release.

## The iPhone, once

TestFlight needs three things from you. Until then the button leaves the phone out with a warning, and everything else works.

1. **The game's page.** [Apple's interface for programs can't make it](https://developer.apple.com/documentation/appstoreconnectapi/apps), so it takes a browser that is signed in as you. Claude can fill it in for you in a session **on your Mac**, in the desktop app, with its browser. A session in the cloud can't.
   1. [Register the app ID](https://developer.apple.com/account/resources/identifiers/add/bundleId), because the build from the cable didn't: App IDs, App. Description `Thrice Owed`, Bundle ID **Explicit**, `org.mmoconcept.kettlewick`. Tick no capabilities.
   2. [App Store Connect](https://appstoreconnect.apple.com/apps), **+**, New App: iOS. Name `Thrice Owed`, or `Thrice Owed: Kettlewick` if somebody has that. Language English (U.S.). The bundle ID from before. SKU `thrice-owed`, which nobody sees. Full Access.
2. **Somebody to send it to.** On that page: TestFlight, Internal Testing, **+**, with yourself in it, and automatic distribution on. Up to 100 people of your own team need no review. Friends outside it come in by External Testing, where Apple looks at the first build before they get it.
3. **A way to sign in.** One of these:

**From your Mac,** the simplest to begin with. Xcode is signed in there already:

```bash
sh tools/ios.sh testflight
```

Type it in Terminal on the Mac itself. Claude can build and sign from a session in the cloud, as on 2 January, but not send: the keychain doesn't give Xcode's account to anybody from afar.

**From GitHub,** so that the button does it. In App Store Connect: Users and Access, Integrations, App Store Connect API, **+**. It needs the role **Admin**: with a lower one Xcode may send but not sign, as [others have found](https://developer.apple.com/forums/thread/698117). Such a key reaches every app on the account, and Apple has no way to keep it to one. The key can be downloaded once. Then on GitHub: Settings, Environments, New environment, `release`. Under Deployment branches choose **Selected branches** and add `main`, so that nothing else can use the key. Add to it:

| Secret | What |
| --- | --- |
| `APPLE_KEY` | Everything in the `.p8` file, first and last line too |
| `APPLE_KEY_ID` | The ten letters beside the key |
| `APPLE_ISSUER_ID` | The long one above the list |
| `APPLE_TEAM` | Your team's ten letters, from Apple's Membership page |

Never put the key anywhere else: not in the repository, not in a chat. Whoever has it can send Apple a build in your name.

### What Apple is told about encryption

**Every build says that its encryption needs no papers** (`ITSAppUsesNonExemptEncryption` = no). The creator left the answer to this recommendation on 2 January 2027. It was worked out from what Apple and the American export office publish, and not by a lawyer.

- **What the game does:** it talks to the server over DTLS, a public standard, with the mbedTLS inside Godot. Nothing of its own making, and it encrypts nothing else.
- **What Apple asks of that:** [for a standard method that isn't the one in iOS](https://developer.apple.com/help/app-store-connect/reference/export-compliance-documentation-for-encryption) only a French declaration, and only if the app is in the App Store in France. TestFlight isn't that.
- **The yearly report to the American export office** isn't needed, as we read it. [They control](https://www.bis.gov/media/documents/encryption-faqs.pdf) (question 15) things made for security, for communication or for computing and storage. This is a game.

**It stops being true,** and has to be looked at again, when the game goes on sale in the App Store in France, or gets encryption of its own. So at the App Store leave France out, or file their declaration first. `EXEMPT=no` before the command leaves the answer out of a build.

**Good to know**
- **A build sent by hand between two releases has the number of the last one.** If the protocol has moved since, server and phone are both called the same and can't play together, and the phone can't say where to get the right one. So let the button send them.
- A build in TestFlight works for 90 days. So friends on phones need a release at least that often.
- Apple takes only what a recent Xcode has built: 26 or newer today, 27 from April 2027. GitHub's Mac has 26, so by then `macos-26` in [release.yml](../.github/workflows/release.yml) has to be a newer one.

## Google Play, once

As with Apple, the button leaves Android out with a warning until this is done, and everything else works. It builds the app in any case, unsigned, and keeps it for a week.

1. **The game's page.** [Play Console](https://play.google.com/console), **Create app**: name `Thrice Owed`, English (United States), Game, package name `org.mmoconcept.kettlewick`, which can never be changed. **Free or paid** is the creator's to say: what has once been free can't be sold later. Claude can fill it in from a session on your Mac, as it did Apple's. The two declarations at the end are yours.
2. **The key that signs it,** once, on your Mac. It lands beside the project and not in it. Keep a private copy of that folder. Google keeps the key that phones look at, and can replace this one if it is lost.

```bash
sh tools/android.sh key
```

3. **The first build, by hand.** Google's interface for programs knows no app before it. Take the number from the address of a run of the button, a rehearsal will do:

```bash
sh tools/android.sh sign 53313415822
```

   Then in Play Console: Test and release, Testing, **Internal testing**, Create new release, and give it `dist/android/ThriceOwed.aab`.
4. **Somebody to send it to.** On the same page: Testers, a list with your own Google address, and the link for joining. The first time it can take some hours to work.

**So that the button does it from then on:**

1. [Google Cloud](https://console.cloud.google.com): a project, in it the **Google Play Android Developer API** enabled, and a **service account** with a key in JSON.
2. Play Console, **Users and permissions,** Invite: the service account's address, for this app alone, with **Release apps to testing tracks** and nothing more.
3. GitHub, the environment `release` from [above](#the-iphone-once), which only `main` may use:

| Secret | What |
| --- | --- |
| `PLAY_KEY` | `upload.jks` as text: `base64 -i ../thrice-owed-signing/upload.jks \| pbcopy` |
| `PLAY_PASSWORD` | What is in `password.txt` beside it |
| `PLAY_ACCOUNT` | Everything in the service account's JSON file |

Never put them anywhere else: not in the repository, not in a chat.

**Good to know**
- **Until the app's forms in Play Console are filled in,** as now, Google takes only drafts from a program. So set the variable `PLAY_STATUS` to `draft` in the same environment, and press Publish there yourself.
- **Size is no hindrance.** Google allows 1.5 GB in one part of an app, and ours is a little over one.
- **Every build has a higher number than the last,** the minute it was made, because Google insists.

## What the numbers mean

**The number belongs to the release, and the button raises it.** Decided by the creator on 2 January 2027. Before that every change that reached `main` took a number of its own, and host and players had to match it exactly. There were twelve in one day, and only the first of them was ever published.

| | When | Who has to update |
| --- | --- | --- |
| **0.125.0** | A release: whatever has gathered on `main` | Everybody, together |
| **0.125.1** | A fix for what is out, without new rules or new land | Nobody has to. Old and new play together |
| **1.0.0** | The day it opens to strangers | |

- **What is made in between takes no number.** In What's new it stands under "After 0.124 · its name", as some already do.
- **`PROTOCOL` still goes up** whenever both ends have to agree on something new. Nobody sees it, and it is what keeps an F5 from a newer `main` out of the live world.
- **A fix is refused** by the button if the protocol or the land has changed.

If a number has been raised by hand all the same, as 0.124.0 was, the release takes that one.

## How it is made

[release.yml](../.github/workflows/release.yml) is the button. [release.py](../tools/release.py) chooses the number and writes the notes from [form.md](releases/form.md) and next.md; `python3 tools/release.py next --look` says what it would do. [package.sh](../tools/package.sh) makes the downloads, [update.py](../tools/packaging/update.py) the small update, [ios.sh](../tools/ios.sh) the iPhone's, [android.sh](../tools/android.sh) Android's, which [play.py](../tools/packaging/play.py) sends. `sh tools/releasing.sh` tests the numbering, and the sending against a pretend Google. More in the [architecture](technical-architecture.md#after-0124--releases).
