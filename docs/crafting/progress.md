# Progress

*Kept by the planning session. Newest first. [The build spec](build.md) · [Back to the overview](README.md).*

| Package | State | Branch | On `main` |
| --- | --- | --- | --- |
| **M0** Hands | Built, reviewed | `claude/making-hands` | 0.50.0 |
| **M1** Fishing | Being built | `claude/making-fishing` | |
| **M2** Felling and splitting | Being built | `claude/making-felling` | |
| **M3** The forge | Being built | `claude/making-forge` | |
| **M4** Goods that remember | Built, reviewed, accepted. Held for M5 | `claude/making-goods` | Not yet, on purpose |
| **M5** and later | Wait for [the gate](build.md#the-gate) | | |

## Log

**23 December.** M4 brought up to date with 0.50.0 (`c049399c`), still held. Its builder found that a made thing a work handed to somebody with a full satchel would have been lost with the pile. It now comes back to them if nobody takes it. Before it merges at M5: run online, accounts, sharing and select again, test solo's side of a full satchel, and raise the protocol.

**23 December.** M0 merged as 0.50.0, protocol 40. Nothing new to see: `making.json` is empty until the first activity. Passed on the merged code: the seven core suites, life, content, lagoon, wire, night, satchel, its own suite, `shared.sh`, and `hands.sh` with a real server and two clients. A separate test had five people do random and nonsensical things at two works for 90,000 ticks without a fault. M1, M2 and M3 started, each in its own session.
**Already failing before any of this, and still:** the `relief`, `walls`, `west`, `expedition` and `delivery` suites, as both builders found on untouched code.

**23 December.** M4 accepted. A satchel can hold an axe that says who made it and how well. Passed: the seven core suites, life, shared, online, accounts, sharing, select, content, satchel, wire and its own. A separate test put three travellers through 12,000 random actions, and no made thing was lost or doubled. Held back from `main` because the hive branch can't open its saves and nothing uses it yet.
**Known gap:** a server that stops at exactly the wrong moment while a thing changes hands can leave two of it, never none. M7 closes it.

**23 December.** M0 and M4 started, each in its own session.

**23 December.** The build spec and [the game in each craft](play.md) are written. The seven core suites, `content`, `settlement`, `respawn`, `satchel` and `training` pass on the starting point (0.48.0).
