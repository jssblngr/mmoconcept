# mmoconcept
The Clearing is a playable movement and combat study for an untitled cooperative fantasy MMORPG. POC 0.36 puts the continuous road from Kettlewick to Gullcross, the eastern farms and the first edge of Thornwood online. Friends join one persistent world over the internet with their own accounts. F5 still plays solo.

**Design reference** · [The Tidal Gate and all 14 character sheets](docs/art/concepts/README.md). A Thoom scholar solves a tidal puzzle while a Ghorak Zo fighter opens the gate. This is the kind of cooperation we want to build.

To run a world for friends, see the [host guide](docs/host-guide.md). To join one, see the [player guide](docs/player-guide.md). The [walkthrough](docs/project-status.md) has the first online playtest route.

## Play together on one Mac

1. Pull main and open game/project.godot once in standard Godot 4.7.2. Wait for import. Keep Godot.app in Applications.
2. In Finder double-click [Kettlewick.command](Kettlewick.command) at the top of the checkout. Keep Terminal open. A private development server starts and Mara and Thorn sign in by themselves.
3. Click to steer. Enter speaks nearby. **O** lists who is online. **⌘-click** another traveler to select them, then **S** shares and **U** unshares experience. A sharer hears when their companion falls and, after a while together, roughly where. **P** swaps places with an adjacent traveler and F6 returns to your traveler list.
4. Close the game windows when done. In Terminal type **q** and press Return to save and stop the server. Type **1** or **2** and press Return to reopen a closed window during play.

[Full playtest route](docs/project-status.md) · [Shared hunt preview](docs/art/shared.mp4) · [How the online world works](docs/multiplayer.md)

![Moonstone care in the East Fields](docs/art/expedition/field.jpg)

## The First Expedition

Take the paving south past Bram to the tide clock. Meet Tarn and look for a companion. Ask Vey in Kettlewick about the carriers before going east. Bring a description of the crossing you use. A Healer looking for you will need it.

New Travellers wake aboard a ship from the mainland and choose who they are on the way over ([0.58](docs/project-status.md)). They own a flax shirt, slate pants and hide boots. Tarn sells alternatives. Healers receive white linen, Fighters keep their clothes. Mantles come later. Old characters keep everything they owned. Wear a mantle to raise or lower its hood in the satchel.

## Training Ledger · 0.36.3

Collect training materials from Bram west of the well. Press **L** to train or switch between three sets. Return to the teacher when you finish the set. See the [teacher list](docs/player-guide.md#training).

## Choose a path

Steer into a rat east of the blue well, then talk to Sella beside the ring. Prior hunting experience counts. You may stay a Traveller and study with Bram. **Fighter or Healer is permanent once confirmed.** Fighters sustain contact longer. Healers spend Spirit and a little Health by steering into a wounded companion with a moonstone equipped. Release steering to stop. The small red bar above a name disappears at full Health. Keep enough Spirit for a light rescue, marked by the notch. Deep falls still need E to return. Toggle **Mend self** with the mouse or **5**. You can mend yourself while helping a companion. The two Spirit costs add together and the Health drain doubles while both run.

Solo Healers can ask to practise on Sella’s hand. Click past her and keep steering toward her until she flexes her hand. See the [Mac walkthrough](docs/project-status.md) for a shared hunt and rescue.

## Keep one local copy on your Mac

1. Sign into GitHub Desktop. Choose **File → Clone Repository → URL** and enter `https://github.com/jssblngr/mmoconcept.git`. Choose a new local folder such as `~/Developer/mmoconcept` outside iCloud Drive. Keep any edited ZIP copy separate until you have transferred your changes.
2. Confirm **Current Branch** is `main`. In Godot Project Manager, import `game/project.godot` from that clone once. Check the path if another copy is listed.
3. For each update, stop play with **F8**, save and close the project. In GitHub Desktop choose **Fetch origin**, then **Pull origin** if offered. Reopen the same Godot project, wait for the import bar to finish and press **F5**. If the game opens on a page saying Godot has not finished importing, quit Godot, open the project again and let the bar finish. The standalone app and old ZIP copies stay unchanged.

For local edits, create a branch in GitHub Desktop, commit your changes and push the branch. Share the branch name for review and integration. Keep `main` clean for playtesting. GitHub only receives changes you push. If Desktop reports conflicting changes, preserve them on a branch before pulling.

## Play solo · The First Settlement

![Kettlewick in Godot](docs/art/common.jpg)

Open **game/project.godot** in the standard [Godot 4.7.2 editor](https://godotengine.org/download/archive/4.7.2-stable/) and press F5. No plugins or export templates are needed to play from source. On a Mac, use Fn with function keys if needed.

[Walk into Kettlewick](docs/art/homecoming.mp4) · [See the fern mantle in motion](docs/art/fern.mp4) · [Explore the route](docs/project-status.md)

Click to steer without holding. Move the pointer farther out to run. Click again to coast or center the pointer while steering to brake. Walk west to meet the residents. Click a nearby person or the prompt to speak. Go east from the blue font to the lamps and spilled barley. Press toward a rat to swing automatically. Face the next one as it approaches. The notch marks the cost of one swing. Coasting can carry an attack through. Standing still leaves you open to bites.

Most creatures leave nothing. Bring occasional finds to town. Ask about work at the inn, learn from Bram and buy clothes from Vey. Rest by the blue font. Rats forage peacefully. Creatures return on a timer at changing locations even if you stay in the area. North of the arch a bristleback can spot you even on the central road. Keep running if you mean to cross. A second spider waits on the left before the bridge. Withdraw south to recover. Look for the western path beyond the bridge.

| Input | Action |
| --- | --- |
| V | Stop and cycle from the default 30° to 45°, north-up and back. F3 shows the angle. |
| Wheel, pinch or + / − | Zoom |
| Escape or the cog | Close a conversation or window and stop. With nothing left to close, open **System**: settings, every key, and quit |
| E or onscreen prompt | Speak, gather nearby drops, rest at the font or return wounded after falling |
| 5 or Mend self | Toggle continuous self-care with the moonstone equipped. Press 5 again to stop while keeping contact. |
| C, I, L, O or the lower-right buttons | Character, Satchel, Ledger and (shared play) Travelers. One page at a time. The world keeps moving. |
| 1 to 9 | Make that numbered choice in a conversation |
| R | Development shortcut to restart the encounter at full strength while keeping possessions and studies |
| Ctrl + Shift + R | Development only. Erase the local character and restart fresh |
| M | The map. Fog covers what you have no map of, and the gold arrowhead is you |
| B | Brief local bearings relative to the current camera, and the nearest signpost |
| F4 | Hide or restore the interface for screenshots. Time keeps moving. |
| F3 | Toggle performance and position readout |
| F11 | Toggle borderless fullscreen |

On a fresh checkout, open the project once or run `godot --headless --import` from the game directory to import the models. Then run `godot --headless -s tests/route.gd` and `godot --headless -s tests/combat.gd` for route and combat checks. See [playtesting](docs/playtesting.md) for the Linux replay. To build every client and server download with matching export templates installed, run `sh tools/package.sh` from the repository root. See [host guide](docs/host-guide.md#3-make-the-downloads). The builds are unsigned or ad-hoc signed and not notarized.

## Session handoff

Start with [project status](docs/project-status.md) and [collaboration guidelines](AGENTS.md). See the [roadmap](docs/roadmap.md), [decisions](docs/decisions.md), [architecture](docs/technical-architecture.md) and [playtests](docs/playtesting.md).

## Design notebook

- [Clan Lord manual inspiration · Del at the bridge and the creation story](docs/manual-inspiration.md)
- [Puddleopedia reader and design research](docs/puddleopedia.md)

- [Walking the Coast · POC 0.1 map and acceptance checklist](docs/coast.md)
- [Art direction and interface](docs/art.md)
- [Vision and character progression](docs/vision.md)
- [Movement, camera and contact combat](docs/movement.md)
- [Combat rhythm, Balance and recovery](docs/combat.md)
- [Milestones, hardware and technical decisions](docs/scope.md)

**Confirmed** records an agreed direction. **Proposed** marks a recommendation for review. **Experimental** identifies something a playtest must resolve. **Deferred** preserves ideas beyond the first playable slice. Update the relevant page when a decision changes and use Git history for earlier drafts.
