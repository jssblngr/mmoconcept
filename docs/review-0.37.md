# Review at POC 0.36.3 / 0.37

**Creator response, 17 December.** Decision 1 is settled: our own world, inspired by Clan Lord, with a frog people in place of the Thoom. Decision 2 is settled: no character work for now. The 12k triangle budget in point 5 is retired, because the creator reports a stable 60 FPS on the M1 Air with the heavier bodies. The roadmap was condensed. See [decisions](decisions.md#follow-up-same-day).

Requested by the creator on 17 December, with the original project prompt supplied for comparison. The [roadmap](roadmap.md) was rewritten from this review.

**How to read this.** **Verified** means I read it in the code, the docs or a committed image in this checkout. **Opinion** is my judgement. **Proposal** is a recommendation that still needs your decision or a test. Godot isn't installed in this review environment, so nothing was run or rendered and no gameplay changed. Puddleopedia and the Wayback Machine aren't reachable from here, so lore statements about Clan Lord are unverified.

## Verdict

The foundations are stronger than the original prompt asked for. The game on top of them is about fifteen minutes long. The prompt asked for a client that could one day talk to a server. You have an authoritative server, accounts, encryption, persistence and a successful internet playtest with your brother. Movement, contact combat, contact healing and the training ledger all match the prompt closely and you've approved their feel.

The weak side is everything the prompt called most important: discovery, a world to get lost in, a wide spread of trainers and creatures. There are two creature types, five teachers and a map you can run across in under a minute. Most recent effort went into character models, which you've now paused. I agree with pausing them.

The next stretch should go into the world and what lives in it, in that order of dependency: first make the world something you can build without an engineer, then build the new west of the island, then fill it.

## Against the original prompt

| Original ask | State | Note |
| --- | --- | --- |
| Click-toggle follow-the-mouse movement, centred character | **Done, approved** | Inertia, coasting and braking. Runs at 6.5 m/s. |
| Bump to attack, Balance spent per swing | **Done, approved** | |
| 2.5D fixed view, 30–60 FPS, modern look | **Done** | 60+ FPS on the M1 Air. Lighting pass still awaits your Mac review. |
| Health, Balance, Spirit | **Done** | |
| Fighter and Healer, permanent choice | **Done** | Traveller first, then a choice at Sella. |
| Bump healing with a moonstone, Spirit and Health cost, self-heal | **Done, approved** | Raising covers light falls only. |
| Training ledger: meet a trainer, switch anywhere, return for materials, progress hidden | **Done in 0.36.3**, awaiting your review | The closest match to the prompt in the whole build. |
| Sharing with up to five, anyone who tags earns | **Done** | A share diverts 10% of the sharer's gains. |
| Server-side character storage against cheating | **Done** | Ahead of the MVP ask. |
| Visible equipment, fashion | **Partly** | Shirts, pants, boots, mantles, hood, circlet on six bodies. No weapons or armour that differ. |
| Seamless world, creatures with a chase limit | **Partly** | Seamless, but small. Bristlebacks leash at 11 m. |
| No level cap | **Not in practice** | See "A hidden level cap" below. |
| Slaughter rate tied to what you trained | **Partly** | Gains fade per species by practice, not by which skills you trained. |
| Departing costs experience | **Missing** | Departure is free. `Services.depart` returns you with 25 Health and everything kept. |
| Untraining | **Missing** | |
| Huge variety of trainers, hidden trainers | **Barely started** | Five teachers, all in or beside Kettlewick. |
| All Clan Lord races | **Partly** | Human, elf, dwarf, halfling modelled. Thoom, Ghorak Zo and Fen'Neko exist as concept sheets only. Race is cosmetic. |
| World drawn from Puddleby Island | **Missing** | The map is a test area with its own layout. |
| Modern interface, character and inventory screens | **Partly** | Satchel, ledger, player list, chat. No character creator. |
| Advanced classes, sub-jobs, Mystic | **Missing**, deferred on purpose | |
| Professions (skinning, cooking, smithing…) | **Missing**, deferred on purpose | |
| Library for slow offline study | **Missing**, deferred on purpose | |

## What's good

- **Movement and contact combat feel right, and you've said so repeatedly.** This is the hardest thing to get back if lost. Keep protecting it.
- **The online foundation.** Clients are untrusted, the server decides everything, and it has worked over the real internet between a Mac and Windows. Most hobby MMOs never get here.
- **The test suites.** Seven headless suites plus the online ones mean large changes, such as replacing the map, can be made without breaking movement or combat silently.
- **The social design.** Fall news without coordinates, the S U S U distress signal, a player list that shows no location. These turn knowledge of the world into something players give each other, which is the heart of your prompt.
- **Hidden numbers.** The ledger shows lessons, never experience. That matches the prompt and should stay.
- **The design record.** Decisions, tuning and creator feedback are kept apart. That's why a review like this takes an hour rather than a week.

## What I think is not good

Roughly in order of how much each one holds the game back.

### 1. The world is still written as code (verified)

Every building, fence and region boundary is a line of GDScript with typed coordinates ([landscape.gd](../game/landscape.gd), [coast.gd](../game/coast.gd), [east.gd](../game/east.gd)). The 0.36 review said this was the main constraint, and you accepted the world workshop as the answer. It hasn't been started. Character work took its place.

This is now the blocker for the thing you most want. Rebuilding the world around Puddleby's layout in code would cost many sessions, and every change afterwards would cost another. Build the tool first.

### 2. There's very little to do (verified)

Two creatures: a rat that never fights back and a bristleback. One behaviour between them. Five teachers. The original scope asked for three enemy behaviours by M2. Nothing in the build yet resembles [The Tidal Gate](art/concepts/README.md): no place where one player's knowledge changes what a companion does.

### 3. A hidden level cap (verified)

Rats stop teaching at 180 practice and bristlebacks at 2,400 ([encounter.gd](../game/encounter.gd)). With only those two creatures, every character stops growing at the same point. "No level cap" is your second non-negotiable. It can only be true when there's always a harder creature somewhere further out. Progression and world size are the same problem.

### 4. Falling has no cost (verified)

Departure is free. Waiting for a healer is a courtesy, not a need. The whole rescue loop, including sharing, fall news and the healer's reason to exist, has no stakes until this changes. It was the main gap in the last review and it's a small change.

### 5. Three character pipelines at once (verified)

The six wardrobe bodies are 10.8–12k triangles and work with all clothing. The male elf trial is 24.9k triangles and about 45 MB of video memory. Human New is 29.7k. Both trials are two to three times the budget set for the M1 Air and neither works with the wardrobe. The licence terms for Krea, Tripo and AccuRIG output are still unrecorded, and the repository is public.

**Opinion.** You're right to stop. At play zoom the character is about 8% of screen height, and most of the extra detail can't be seen. Use the six wardrobe bodies for all development. Leave the two trials on F7 as references, don't extend them, and record the tool terms before anything more generated goes on main.

### 6. A literal Clan Lord prequel carries a risk (opinion)

I like the prequel idea a great deal as a design. A founding-era island, a palisaded camp on the west shore and a map that is mostly "lands unknown" fits discovery better than an established town does. It also explains honestly why the world starts small and grows. Your vision already lists exile as a possible theme.

The risk is ownership. Clan Lord's names, peoples and island belong to Delta Tao. Thoom, Ghorak Zo, Fen'Neko and Puddleby are their inventions. A game set in their world is a derivative work, and this repository is public. The concept sheets already use three of those names. Among friends this is unlikely to matter. If the game is ever shown or shared more widely, it could.

**Proposal.** Build a prequel in spirit rather than in name. Keep the geography's bones, which is what your original prompt called "eerily similar, almost like a fever dream": a town on the west coast with a west-facing dock, farms to the north, east and south, an east field split by a river with several crossings, deep forest beyond, marsh to the south-east and a mountain spine hiding the far side. Give every place and people our own name. Keep all names in data files so one edit renames them everywhere. If you later get Delta Tao's blessing, the real names are a find-and-replace away. This is your decision, and it's listed below.

### 7. Housekeeping is slipping (verified)

- Version numbers collide. 0.37 is the character work, the old roadmap's 0.37 was "Beyond Kettlewick", and the Training Ledger was numbered 0.36.3 after 0.37 shipped.
- The Training Ledger was built as local commits that had to be recovered from GitHub. Two assistants working in separate checkouts will lose work again unless everything goes through `main` promptly.
- [project-status.md](project-status.md) carries five "ready for your Mac review" sections. Several builds are stacked up unreviewed, so later work rests on feel that hasn't been confirmed.

### 8. Smaller things

- **No sound at all (verified).** Still your decision. A few CC0 ambience loops would do more for atmosphere than another character pass, at almost no cost.
- **100 players in one crowd is too slow (verified in the 0.36 numbers).** Not urgent. Twenty is fine today. Fix it before a private alpha, not before.
- **The slaughter rate isn't tied to training yet.** It should wait until there are enough creatures to make the difference felt.

## The world rebuild: what I'd push back on

**Don't build the island. Build the west.** Soul Hunter's painting shows a whole island. Drablak's diagram shows that just the western third is around two hundred areas. One person with an assistant can't fill that, and an empty world is worse than a small one.

**Proposal.** The first real region is the town and the walk east: town centre and its four quarters, dock, farms, the east field, the river with two or three crossings and the first band of forest. About 1.2 km on a side. At 6.5 m/s that's three minutes in a straight line from the town centre to the trees, and far longer with hedges, banks and creatures in the way. It's roughly sixteen times today's playable area. The marsh, the northern forests and the passes come after, one at a time, each bringing new creatures and a hidden teacher.

**Build it rough first.** Grey boxes and flat colour for the whole region, then walk it and time it on the Mac. Only then dress it. Distances and sightlines are cheap to change in a greybox and expensive after.

**The map format must be tiles from day one.** A seamless world this size can't be one scene. If the workshop saves the map as a grid of tiles, for example 64 m squares, the client can load only what's near and the server can load plain data with no visuals. Retrofitting that later would mean redoing the map.

**Try the stock Godot editor before building a custom panel.** The accepted plan describes a custom panel with an asset shelf and brushes. Custom editor tools are fragile and cost sessions to maintain. The smallest experiment is no panel at all: one tile as an ordinary Godot scene, props dragged in from the file browser, ground painted as an image, and an export step that writes the server's data file. Add panel features only where the plain editor proves too slow.

**The copyright position of the two reference maps.** `island.jpg` and `west.gif` in `docs/maps` are other people's work with no redistribution licence identified, sitting in a public repository. They're credited and kept out of the game, which is good. Consider moving them out of the public repository and linking to the originals instead. *Done on [24 December 2026](decisions.md#24-december--clan-lords-own-work-taken-out).*

## Decisions for you

1. **Prequel in spirit or in name?** Own names over Puddleby's bones (my recommendation), or the actual Clan Lord world and names.
2. **Characters frozen?** Six wardrobe bodies as the development standard, trials left as they are, no model work until the world and creatures have caught up.
3. **Departure cost.** Switch on an adjustable cost in the next milestone? I recommend yes: lose progress toward the lesson in training, never a finished lesson.
4. **First region.** The town and the walk east at about 1.2 km square, greyboxed first. Or a different slice.
5. **What happens to Kettlewick and Gullcross.** I recommend retiring the map once the new region plays, and moving the teachers, the well and the shops into the new town. Saves keep their possessions and training.
6. **Placeholder creatures.** May new creatures use simple shapes until the roster and behaviours are settled? I recommend yes. You previously chose modelled creatures later, not first.
7. **Sound.** A small CC0 ambience test, or keep it deferred.
8. **The reference maps.** Keep them in the public repository, or link out.

## Not done in this review

No code changed. No suites were run, because nothing they cover was touched and Godot isn't installed here. The Mac reviews listed in [project status](project-status.md) are still outstanding.
